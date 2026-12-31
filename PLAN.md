# Plan

Repo de referință: [`joc-dungeon`](https://github.com/seba212021-max/joc-dungeon). În cerere, locul linkului a rămas `[LINK]`; dintre repo-urile contului, doar acesta are metoda de build, IPA și instalare de pe Windows. De acolo vin: runner `macos-26`, Xcode 26.6, IPA **nesemnat** (gazdă iPhone + aplicația de ceas), publicare în Releases, `install.ps1`, semnare și instalare cu WatchBridge.

## Cum e construit

| Strat | Unde | Rol |
| --- | --- | --- |
| Interfața | `App/Watch` | SwiftUI, doar ceas. `App/iPhone` e gazda obligatorie, un singur ecran |
| Logica | `Packages/AsistentKit` | Căutare, calcule, pachete de date, repetiție spațiată. Se testează pe Linux, fără Mac |
| Modelul | `Native` | Punte C mică peste llama.cpp `v1.2.0`, doar CPU, `mmap`. Aceeași punte rulează și evaluarea |
| Conținutul | `Continut` | Lecții originale și surse, transformate de `asistent-tool` în pachete SQLite |
| Datele mari | GitHub Releases | Bucăți mici cu SHA-256, descărcate de ceas o singură dată |

Întrebare → calcul determinist, dacă e un calcul → normalizare → FTS5 → reordonare → prag de relevanță → pasaj + sursă → (opțional) formulare cu modelul. Sub prag: „Nu am informația asta” și subiecte apropiate.

## Etape

1. **Schelet**: build în Actions, IPA, llama.cpp, Diagnostic. Livrare: IPA de probă pentru testul de memorie.
2. **Căutare și răspunsuri cu surse** pe o materie completă. Compararea modelelor.
3. **Descărcări și actualizări**: reluare, SHA-256, instalare atomică, workflow la 5 zile.
4. **Interfața**: orbul, chat, răsfoire, quiz, flashcarduri, istoric, favorite.
5. **Conținut pe loturi**: IX-XII, apoi V-VIII, apoi facultate; legislație; Wikipedia.
6. **Optimizare** și experimentul vocal (făcut, nu a trecut: `Evaluare/voce/RAPORT.md`).

Întrebările dificile sunt în `tests/`, cu regulile și momentul rulării. Partea de după etapa 2 e făcută (`RAPORT_TESTE.md`); restul se rulează după etapa 5.

Starea reală a conținutului e în `COVERAGE.md`, iar ce se poate verifica doar pe ceas, în `TESTE_PE_CEAS.md`.

## Decizii

| Decizie | De ce |
| --- | --- |
| Minimum watchOS 26, numai `arm64` | Series 10 rulează aplicații `arm64` începând cu watchOS 26; llama.cpp e mai rapid pe 64 de biți |
| Două App ID-uri, nicio extensie | Gazda și aplicația de ceas; contul gratuit permite 10 la 7 zile |
| Fără „repack” în llama.cpp | Ar copia greutățile din fișierul mapat în memorie proprie și ar dubla consumul |
| SQLite inclus în proiect | Aceeași versiune și același FTS5 pe ceas, în teste și la construirea bazei |
| Cuvintele se reduc la rădăcină înainte de indexare | Același cod Swift indexează și caută, deci formele flexionate se potrivesc |
