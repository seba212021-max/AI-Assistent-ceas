// Rulează întrebările de evaluare prin aceeași punte ca pe ceas.
// Intrare: linii  id <TAB> sistem <TAB> utilizator  (\n scris ca \\n). Ieșire: JSON pe linii.
#include "motor.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <iostream>
#include <string>
#include <vector>

static std::string desface(const std::string &s) {
    std::string r;
    for (size_t i = 0; i < s.size(); i++) {
        if (s[i] == '\\' && i + 1 < s.size()) { i++; r += s[i] == 'n' ? '\n' : s[i] == 't' ? '\t' : s[i]; }
        else r += s[i];
    }
    return r;
}
static std::string json(const std::string &s) {
    std::string r = "\"";
    for (unsigned char c : s) {
        if (c == '"' || c == '\\') { r += '\\'; r += (char)c; }
        else if (c == '\n') r += "\\n";
        else if (c < 0x20) { char b[8]; snprintf(b, sizeof b, "\\u%04x", c); r += b; }
        else r += (char)c;
    }
    return r + "\"";
}
// memoria privată (nu cea mapată din fișier) și vârful total, în KB
static long din_status(const char *cheie) {
    std::ifstream f("/proc/self/status"); std::string l;
    while (std::getline(f, l)) if (l.rfind(cheie, 0) == 0) return atol(l.c_str() + strlen(cheie) + 1);
    return -1;
}

int main(int argc, char **argv) {
    if (argc < 3) { fprintf(stderr, "utilizare: evalueaza model.gguf intrebari.tsv [context] [fire] [max_tokeni]\n"); return 2; }
    motor_param p = motor_param_implicit();
    if (argc > 3) p.context = atoi(argv[3]);
    if (argc > 4) p.fire = atoi(argv[4]);
    const int maxim = argc > 5 ? atoi(argv[5]) : 120;
    if (const char *r = getenv("REPETITIE")) p.repetitie = (float)atof(r);
    char eroare[400] = {0};
    motor *m = motor_deschide(argv[1], p, eroare, sizeof eroare);
    if (!m) { fprintf(stderr, "%s\n", eroare); return 1; }
    printf("{\"model\":%s,\"greutati\":%llu,\"versiune\":%s,\"anon_dupa_incarcare_kb\":%ld}\n",
           json(motor_descriere(m)).c_str(), (unsigned long long)motor_marime(m), json(motor_versiune()).c_str(), din_status("RssAnon:"));
    std::ifstream f(argv[2]); std::string linie;
    while (std::getline(f, linie)) {
        const size_t a = linie.find('\t'), b = linie.find('\t', a + 1);
        if (a == std::string::npos || b == std::string::npos) continue;
        const std::string id = linie.substr(0, a), sistem = desface(linie.substr(a + 1, b - a - 1)), util = desface(linie.substr(b + 1));
        std::vector<char> buf(4 * (sistem.size() + util.size()) + 2048);
        if (motor_format(m, sistem.c_str(), util.c_str(), buf.data(), (int32_t)buf.size()) < 0) continue;
        std::string out; motor_stat s{};
        const int cod = motor_genereaza(m, buf.data(), maxim,
            [](const char *t, void *c) { *static_cast<std::string *>(c) += t; return true; }, nullptr, &out, &s);
        printf("{\"id\":%s,\"cod\":%d,\"raspuns\":%s,\"tp\":%d,\"tr\":%d,\"sp\":%.3f,\"sr\":%.3f,\"taiat\":%s,\"anon_kb\":%ld}\n",
               json(id).c_str(), cod, json(out).c_str(), s.tokeni_prompt, s.tokeni_raspuns, s.secunde_prompt, s.secunde_raspuns, s.taiat ? "true" : "false", din_status("RssAnon:"));
        fflush(stdout);
    }
    printf("{\"varf_total_kb\":%ld}\n", din_status("VmHWM:"));
    motor_inchide(m);
    return 0;
}
