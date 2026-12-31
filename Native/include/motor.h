// Punte C mică peste llama.cpp. Swift vede doar acest fișier, deci o versiune nouă de llama.cpp se schimbă într-un singur loc.
#ifndef ASISTENT_MOTOR_H
#define ASISTENT_MOTOR_H
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif

typedef struct motor motor;

typedef struct {
    int32_t context;      // tokeni, întrebare + pasaj + răspuns
    int32_t bucata;       // câți tokeni din prompt se procesează odată; mic = memorie puțină
    int32_t fire;         // fire de execuție (Series 10 are 2 nuclee)
    float   temperatura;  // 0 = mereu cel mai probabil token
    float   repetitie;    // penalizare pentru repetiții, 1 = fără
    bool    mmap;         // greutățile rămân în fișier; sistemul le poate scoate din memorie
    bool    kv8;          // memoria conversației pe 8 biți în loc de 16: aproape jumătate din spațiu
} motor_param;

typedef struct {
    int32_t tokeni_prompt, tokeni_raspuns;
    double  secunde_prompt, secunde_raspuns;
    bool    oprit;        // oprit de utilizator sau de sistem
    bool    taiat;        // s-a atins limita de tokeni
} motor_stat;

// Primește o bucată de text UTF-8 completă. Întoarce false ca să oprească generarea.
typedef bool (*motor_text)(const char *text, void *context);
// Întrebat des, și în timpul procesării promptului. Întoarce true ca să oprească imediat.
typedef bool (*motor_stop)(void *context);

motor_param motor_param_implicit(void);
motor *motor_deschide(const char *cale, motor_param p, char *eroare, size_t marime);
void   motor_inchide(motor *m);

// Aplică formatul de conversație al modelului (din fișierul GGUF). Întoarce lungimea sau -1.
int32_t motor_format(const motor *m, const char *sistem, const char *utilizator, char *iesire, int32_t marime);
int32_t motor_numara(const motor *m, const char *text);

// 0 = bine, 1 = promptul nu încape, 2 = eroare de calcul
int32_t motor_genereaza(motor *m, const char *prompt, int32_t max_tokeni, motor_text text, motor_stop stop, void *context, motor_stat *stat);

const char *motor_descriere(const motor *m);
uint64_t    motor_marime(const motor *m);   // octeți de greutăți
const char *motor_versiune(void);           // versiunea llama.cpp + instrucțiunile procesorului
bool        motor_procesor_potrivit(void);  // are procesorul instrucțiunile cu care a fost compilat?
#ifdef __cplusplus
}
#endif
#endif
