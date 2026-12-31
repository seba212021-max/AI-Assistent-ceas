#include "motor.h"
#include "llama.h"
#include "ggml.h"

#include <algorithm>
#include <cstdio>
#include <cstring>
#include <memory>
#include <string>
#include <vector>
#if defined(__APPLE__)
#include <sys/sysctl.h>
#endif

struct motor {
    llama_model   *model = nullptr;
    llama_context *ctx = nullptr;
    llama_batch_ext *lot = nullptr;
    motor_param p{};
    motor_stop stop = nullptr;
    void *stop_context = nullptr;
    std::string descriere;
    std::string ultima_eroare;
};

static std::string g_eroare;

static void jurnal(ggml_log_level nivel, const char *text, void *) {
    if (nivel == GGML_LOG_LEVEL_ERROR) { g_eroare = text; fputs(text, stderr); }
}

motor_param motor_param_implicit(void) {
    motor_param p;
    p.context = 1024; p.bucata = 64; p.fire = 2;
    p.temperatura = 0.0f; p.repetitie = 1.05f; p.mmap = true; p.kv8 = true;
    return p;
}

#if defined(__APPLE__)
static bool are(const char *nume) {
    int v = 0; size_t n = sizeof v;
    return sysctlbyname(nume, &v, &n, nullptr, 0) == 0 && v != 0;
}
#endif

bool motor_procesor_potrivit(void) {
#if defined(__APPLE__) && defined(__aarch64__)
#if defined(__ARM_FEATURE_DOTPROD)
    if (!are("hw.optional.arm.FEAT_DotProd")) return false;
#endif
#if defined(__ARM_FEATURE_FP16_VECTOR_ARITHMETIC)
    if (!are("hw.optional.arm.FEAT_FP16")) return false;
#endif
#if defined(__ARM_FEATURE_MATMUL_INT8)
    if (!are("hw.optional.arm.FEAT_I8MM")) return false;
#endif
#endif
    return true;
}

const char *motor_versiune(void) {
    static const std::string text = std::string("llama.cpp ") + llama_version()
#if defined(__ARM_FEATURE_DOTPROD)
        + " dotprod"
#endif
#if defined(__ARM_FEATURE_MATMUL_INT8)
        + " i8mm"
#endif
        ;
    return text.c_str();
}

static bool cere_oprire(void *d) {
    auto *m = static_cast<motor *>(d);
    return m->stop && m->stop(m->stop_context);
}

motor *motor_deschide(const char *cale, motor_param p, char *eroare, size_t marime) {
    auto esec = [&](const char *ce) -> motor * {
        if (eroare && marime) snprintf(eroare, marime, "%s %s", ce, g_eroare.c_str());
        return nullptr;
    };
    g_eroare.clear();
    if (!motor_procesor_potrivit()) return esec("Procesorul nu are instrucțiunile necesare.");
    static const bool pornit = [] { llama_log_set(jurnal, nullptr); llama_backend_init(); return true; }();
    (void)pornit;

    auto mp = llama_model_default_params();
    mp.n_gpu_layers = 0;
    mp.load_mode = p.mmap ? LLAMA_LOAD_MODE_MMAP : LLAMA_LOAD_MODE_NONE;
    mp.use_extra_bufts = false;   // fără „repack”: ar copia greutățile în memorie proprie
    auto m = std::make_unique<motor>();
    m->p = p;
    m->model = llama_model_load_from_file(cale, mp);
    if (!m->model) return esec("Modelul nu s-a putut deschide.");

    auto cp = llama_context_default_params();
    cp.n_ctx = p.context;
    cp.n_batch = cp.n_ubatch = p.bucata;
    cp.n_seq_max = 1;
    if (p.kv8) { cp.type_k = cp.type_v = GGML_TYPE_Q8_0; cp.flash_attn_type = LLAMA_FLASH_ATTN_TYPE_ENABLED; }
    cp.n_outputs_max = 1;         // avem nevoie doar de ultimul token
    cp.n_threads = cp.n_threads_batch = p.fire;
    cp.offload_kqv = false;
    cp.op_offload = false;
    cp.no_perf = true;
    cp.abort_callback = cere_oprire;
    cp.abort_callback_data = m.get();
    m->ctx = llama_init_from_model(m->model, cp);
    if (m->ctx) m->lot = llama_batch_ext_init(m->ctx);
    if (!m->lot) { motor_inchide(m.release()); return esec("Nu e destulă memorie pentru model."); }

    char d[160] = {0};
    llama_model_desc(m->model, d, sizeof d);
    m->descriere = d;
    return m.release();
}

void motor_inchide(motor *m) {
    if (!m) return;
    if (m->lot) llama_batch_ext_free(m->lot);
    if (m->ctx) llama_free(m->ctx);
    if (m->model) llama_model_free(m->model);
    delete m;
}

const char *motor_descriere(const motor *m) { return m->descriere.c_str(); }
uint64_t motor_marime(const motor *m) { return llama_model_size(m->model); }

int32_t motor_format(const motor *m, const char *sistem, const char *utilizator, char *iesire, int32_t marime) {
    const char *sablon = llama_model_chat_template(m->model, nullptr);
    std::vector<llama_chat_message> mesaje;
    if (sistem && *sistem) mesaje.push_back({"system", sistem});
    mesaje.push_back({"user", utilizator});
    std::string s;
    std::vector<char> buf(2 * (strlen(utilizator) + (sistem ? strlen(sistem) : 0)) + 512);
    int32_t n = sablon ? llama_chat_apply_template(sablon, mesaje.data(), mesaje.size(), true, buf.data(), (int32_t)buf.size()) : -1;
    if (n > (int32_t)buf.size()) { buf.resize(n); n = llama_chat_apply_template(sablon, mesaje.data(), mesaje.size(), true, buf.data(), n); }
    if (n >= 0) {
        s.assign(buf.data(), n);
        // modelele care „gândesc” cu voce tare primesc gândul gol: pe ceas fiecare token contează
        // (unele GGUF-uri din familia Qwen3 au un șablon scurtat, care nu mai pomenește gândirea)
        char arh[64] = {0};
        llama_model_meta_val_str(m->model, "general.architecture", arh, sizeof arh);
        if (strstr(sablon, "enable_thinking") || strncmp(arh, "qwen3", 5) == 0) s += "<think>\n\n</think>\n\n";
    } else {
        // șablon necunoscut: ChatML, formatul cel mai răspândit
        if (sistem && *sistem) s += std::string("<|im_start|>system\n") + sistem + "<|im_end|>\n";
        s += std::string("<|im_start|>user\n") + utilizator + "<|im_end|>\n<|im_start|>assistant\n";
    }
    if ((int32_t)s.size() + 1 > marime) return -1;
    memcpy(iesire, s.c_str(), s.size() + 1);
    return (int32_t)s.size();
}

static std::vector<llama_token> tokeni(const motor *m, const char *text) {
    const auto *v = llama_model_get_vocab(m->model);
    const int32_t lung = (int32_t)strlen(text);
    std::vector<llama_token> t(lung + 8);
    // șablonul conține deja <bos> la unele modele; nu îl dublăm
    bool bos = llama_vocab_get_add_bos(v);
    if (bos) {
        const char *b = llama_vocab_get_text(v, llama_vocab_bos(v));
        if (b && *b && strncmp(text, b, strlen(b)) == 0) bos = false;
    }
    int32_t n = llama_tokenize(v, text, lung, t.data(), (int32_t)t.size(), bos, true);
    t.resize(std::max(n, 0));
    return t;
}

int32_t motor_numara(const motor *m, const char *text) { return (int32_t)tokeni(m, text).size(); }

// lungimea celui mai lung prefix care se termină la o margine de caracter UTF-8
static size_t intreg(const std::string &s) {
    size_t n = s.size(), i = n;
    while (i > 0 && n - i < 4) {
        unsigned char c = (unsigned char)s[--i];
        if (c < 0x80) return n;
        if (c >= 0xC0) return i + (c >= 0xF0 ? 4 : c >= 0xE0 ? 3 : 2) <= n ? n : i;
    }
    return n;
}

int32_t motor_genereaza(motor *m, const char *prompt, int32_t max_tokeni, motor_text text, motor_stop stop, void *context, motor_stat *stat) {
    motor_stat s{};
    auto gata = [&](int32_t cod) { m->stop = nullptr; if (stat) *stat = s; return cod; };
    m->stop = stop; m->stop_context = context;
    const auto *v = llama_model_get_vocab(m->model);
    const auto intrare = tokeni(m, prompt);
    s.tokeni_prompt = (int32_t)intrare.size();
    if (intrare.empty() || (int32_t)intrare.size() + 8 > (int32_t)llama_n_ctx(m->ctx)) return gata(1);
    max_tokeni = std::min(max_tokeni, (int32_t)llama_n_ctx(m->ctx) - (int32_t)intrare.size());

    llama_memory_clear(llama_get_memory(m->ctx), true);
    llama_pos poz = 0;
    // 0 = bine, altfel codul llama_process
    auto ruleaza = [&](const llama_token *t, int32_t n, bool ultimul) {
        llama_batch_ext_clear(m->lot);
        for (int32_t i = 0; i < n; i++) {
            int32_t k = llama_batch_ext_add_token(m->lot, 0, t[i]);
            if (k < 0) return -1;
            llama_batch_ext_set_pos(m->lot, k, &poz);
            llama_batch_ext_set_output_logits(m->lot, k, ultimul && i == n - 1);
            poz++;
        }
        return (int)llama_process(m->ctx, LLAMA_PROCESS_TYPE_DECODE, m->lot);
    };

    const int64_t t0 = llama_time_us();
    for (size_t i = 0; i < intrare.size(); i += m->p.bucata) {
        if (cere_oprire(m)) { s.oprit = true; return gata(0); }
        const int32_t n = (int32_t)std::min(intrare.size() - i, (size_t)m->p.bucata);
        const int r = ruleaza(intrare.data() + i, n, i + n == intrare.size());
        if (r == 2) { s.oprit = true; return gata(0); }
        if (r != 0) return gata(2);
    }
    const int64_t t1 = llama_time_us();
    s.secunde_prompt = (t1 - t0) / 1e6;

    auto *alege = llama_sampler_chain_init(llama_sampler_chain_default_params());
    llama_sampler_chain_add(alege, llama_sampler_init_top_k(20));
    if (m->p.repetitie != 1.0f)
        llama_sampler_chain_add(alege, llama_sampler_init_penalties(llama_vocab_n_tokens(v), 64, m->p.repetitie, 0.0f, 0.0f));
    if (m->p.temperatura > 0) {
        llama_sampler_chain_add(alege, llama_sampler_init_min_p(0.1f, 1));
        llama_sampler_chain_add(alege, llama_sampler_init_temp(m->p.temperatura));
        llama_sampler_chain_add(alege, llama_sampler_init_dist(7));
    } else {
        llama_sampler_chain_add(alege, llama_sampler_init_greedy());
    }

    std::string rest;
    int32_t cod = 0;
    s.taiat = true;
    while (s.tokeni_raspuns < max_tokeni) {
        const llama_token id = llama_sampler_sample(alege, m->ctx, -1);
        if (llama_vocab_is_eog(v, id)) { s.taiat = false; break; }
        s.tokeni_raspuns++;
        char buf[256];
        const int32_t n = llama_token_to_piece(v, id, buf, sizeof buf, 0, false);
        if (n > 0) rest.append(buf, n);
        const size_t k = intreg(rest);
        if (k > 0) {
            const std::string bucata = rest.substr(0, k);
            rest.erase(0, k);
            if (text && !text(bucata.c_str(), context)) { s.oprit = true; s.taiat = false; break; }
        }
        if (cere_oprire(m)) { s.oprit = true; s.taiat = false; break; }
        if (s.tokeni_raspuns == max_tokeni) break;
        const int r = ruleaza(&id, 1, true);
        if (r == 2) { s.oprit = true; s.taiat = false; break; }
        if (r != 0) { cod = 2; break; }
    }
    s.secunde_raspuns = (llama_time_us() - t1) / 1e6;
    llama_sampler_free(alege);
    return gata(cod);
}
