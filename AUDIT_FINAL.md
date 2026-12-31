# Audit final

Pornit pe 31.12.2026. Punct de plecare: aplicația **nu** e gata, iar fiecare cerință se dovedește din nou.

Stări folosite: **FUNCȚIONEAZĂ** (are dovadă), **PARȚIAL**, **LIPSEȘTE**, **SIMULAT**, **NETESTAT PE CEAS**.

Progresul pe faze este la sfârșit, la „De unde se continuă”.

## Faza 1: primele concluzii, scrise înainte de reparații

Versiunea verificată: codul `0dff904` și build-25.

### Ce este real

| Ce | Dovada |
| --- | --- |
| Aplicația se compilează și produce un IPA | build-25, 7.120.110 octeți; SHA-256 `886a47ff…d6bc6` recalculat după descărcare, identic |
| IPA-ul conține aplicația de ceas | `Payload/Asistent.app/Watch/AsistentWatch.app`; bundle `ro.asistent.ceas` și `ro.asistent.ceas.watchkitapp`; build 25; nicio extensie |
| llama.cpp este compilat pentru ceas și legat | binarul de ceas este arm64, `LC_BUILD_VERSION platform 4` (watchOS), SDK 26.5; conține 6.375 de șiruri `llama_` și funcțiile `motor_*`. Metal nu apare printre bibliotecile legate |
| Aplicația chiar apelează modelul | `App/Watch/Sistem/Model.swift`, funcția `formuleaza` → `MotorAI.genereaza` → `motor_genereaza` din `Native/src/motor.cpp` |
| Modelul există și este cel oficial | Bonsai 1.7B, 1 bit (`Q1_0`), 248.302.272 octeți, Apache 2.0; SHA-256 `3d7c6c90…f7e3`, identic cu cel afișat de Hugging Face. LFM2.5 350M (`Q4_K_M`), 229.312.224 octeți, licență LFM; `7e6f7264…aed4`, identic |
| Baza din aplicație se deschide și răspunde | 467 de lecții, 156 de articole din Constituție, 5.724 de fapte, 2.335 de întrebări de quiz |

### Ce este parțial

| Ce | Problema |
| --- | --- |
| Motorul de calcul | dă un **rezultat greșit** la `log2(x) + log2(x-2) = 3` (5,98 în loc de 4): citește `log2(x)` ca `log(2)·x`. Nu știe integrale, limite, derivate, determinanți sau probleme în cuvinte |
| Răspunsurile din lecții | pentru o problemă cu alte numere arată exemplul din lecție fără să spună că e doar un exemplu |
| Căutarea | refuză și întrebări la care textul există (Brâncuși la Târgu Jiu, pactul Ribbentrop-Molotov și Basarabia, numărul de comparații la căutarea binară) |
| Descărcarea | spațiul se verifică pentru fiecare pachet separat, nu pentru toate împreună; o descărcare pusă în pauză se pierde din coadă la verificarea automată; bucățile unei versiuni vechi rămân pe ceas |
| Erori ascunse | dacă baza personală nu se deschide, istoricul merge în memorie și se pierde fără niciun mesaj |
| Wikipedia | resturi de cod wiki în circa 0,3% din pasaje (eșantion de 71.404) |
| Conținutul | 467 de lecții; clasele V-VIII au 1-5 lecții pe materie și clasă; facultatea are 36 de lecții |
| Statisticile | apar doar ca procent în lista de quiz, fără ecran propriu |
| Modelul în română | răspunde corect doar parțial (vezi `Evaluare/model/RAPORT.md`), deci e oprit din start |

### Ce lipsește

| Ce | De ce |
| --- | --- |
| **Datele publicate**: modelul, Wikipedia, lista de pachete | `…/releases/download/date/manifest.json` răspunde 404. În Releases există doar aplicația și capturile. **Pe ceas nu se poate descărca nimic acum** |
| **Actualizarea la 5 zile** | workflow-ul `Date` nu a rulat niciodată. GitHub îl pornește doar de pe ramura `main`, care are numai README |
| Legislația, în afară de Constituție | portalul oficial nu permite citirea automată |
| Wikidata | neinclusă |
| Cele 375 de întrebări generate și setul secret | nescrise |
| `INSTALARE.md` | nescris |

### Ce este simulat

Doar în capturile de ecran: scenele `date-pachete` și `date-progres` folosesc o listă inventată (`Descarcari.demonstratie`). Se pornește numai cu argumentul `-ecran`, deci nu apare la folosirea normală.

Căutarea după `TODO`, `FIXME`, `placeholder`, `mock`, `stub`, `fake`, `lorem` și teste sărite nu a găsit nimic în codul propriu.

### Punctul de plecare la cele 125 de întrebări

Fără AI, cu lecțiile și Wikipedia (`build/audit/set12-fara.jsonl`): circa 4 din 10 au primit un răspuns bun. Punctajul exact este la Faza 4.
