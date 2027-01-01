# Audit final

31.12.2026. Punctul de plecare: aplicația **nu** e gata, iar fiecare cerință se dovedește din nou.

Stări: **FUNCȚIONEAZĂ** (are dovadă), **PARȚIAL**, **LIPSEȘTE**, **SIMULAT**, **NETESTAT PE CEAS**. „CI” înseamnă [rularea 53064707361](https://github.com/seba212021-max/AI-Assistent-ceas/actions/runs/53064707361), pe codul `8aa6e83`. „Simulator” înseamnă Apple Watch Series 10 (46 mm), pe un Mac, deci vitezele nu sunt cele de pe ceas.

> **Verdict: NU E GATA.** Datele mari nu sunt publicate, deci descărcarea reală nu merge; pe întrebări nevăzute sunt corecte 55%, nu 85%; lipsesc codurile și peste jumătate din lecții; încă dă calcule greșite ca sigure; nimic nu a fost încercat pe ceas.

## Cerințele, una câte una

**30 din 59 funcționează.** 20 sunt parțiale, 4 lipsesc, 5 sunt netestate pe ceas, 0 simulate. Cele care folosesc pachetele mari au fost încercate doar cu un server de probă.

### Aplicația și instalarea

| Cerința | Starea | Dovada sau ce lipsește |
| --- | --- | --- |
| Repo public, build fără Mac | FUNCȚIONEAZĂ | CI: jobul `aplicatie`, clonare curată pe runner macOS 26; IPA construit de la zero |
| Doar pentru ceas, arm64 | FUNCȚIONEAZĂ | `file AsistentWatch`: „Mach-O 64-bit arm64”; `UIDeviceFamily = 4` în `Info.plist` |
| IPA mic, fără datele mari | FUNCȚIONEAZĂ | [build-46](https://github.com/seba212021-max/AI-Assistent-ceas/releases/tag/build-46): 8.836.617 octeți, SHA-256 `354eddd0…5292c`, aceeași ca în release; aplicația de ceas dezarhivată are 20.494.141 de octeți; baza lecțiilor din IPA este identică (SHA-256) cu cea testată |
| Bundle ID identic | FUNCȚIONEAZĂ | `ro.asistent.ceas` și `ro.asistent.ceas.watchkitapp` în build-25 și în build-46 |
| Fără entitlements plătite, cât mai puține extensii | FUNCȚIONEAZĂ | nicio extensie în IPA, doar aplicația de ceas și o mică aplicație-gazdă pentru iPhone, cerută de instalare; niciun fișier de entitlements în `App/` |
| Metoda de build și instalare din [LINK] | PARȚIAL | linkul nu a fost completat; am folosit metoda din `joc-dungeon` |
| IPA instalabil pe ceas | NETESTAT PE CEAS | metoda din [INSTALARE.md](INSTALARE.md) (WatchBridge) nu a fost încercată pe ceasul tău, iar autorul ei nu spune dacă merge cu Apple ID gratuit |
| Reînnoire la 7 zile cu un singur buton | NETESTAT PE CEAS | WatchBridge anunță reînnoire automată; neverificat |
| Datele rămân după instalarea peste versiunea veche | PARȚIAL | trece `testReinstalare` (`DateTests.swift:189`) și repornirea în simulator; reinstalarea adevărată este testul 4 de pe ceas |

### Răspunsuri

| Cerința | Starea | Dovada sau ce lipsește |
| --- | --- | --- |
| Întrebare → normalizare → căutare → pasaj → răspuns și sursă | FUNCȚIONEAZĂ | `Raspuns.swift`, `Cautare.swift`; toate seturile din [RAPORT_TESTE.md](RAPORT_TESTE.md) |
| „Nu am informația asta” și subiecte apropiate | PARȚIAL | zero invenții la 94-97; pe seturile de lucru refuză corect 46 din 61, iar la alte 12 spune „Nu am un răspuns sigur”. La 3 arată un text care nu răspunde (de exemplu câte luni are Mercur), nu un fapt inventat |
| Merge fără model | FUNCȚIONEAZĂ | așa pornește; toate testele de răspuns sunt făcute fără model |
| Motor determinist de calcul | PARȚIAL | `Calcul.swift`, `Analiza.swift`, `Probleme.swift`, `Liceu.swift`, `Exercitii.swift`, `Capcane.swift`, `Conditii.swift`; 544 de exerciții verificate în `testLoturile`; 191 din 192 la problemele din viața reală, pe seturi de lucru. Pe probleme nevăzute, la prima rulare: între 50% și 82% corecte la toate seturile; cele mai slabe sunt problemele din viața reală din setul secret, 7 din 20. Calcule greșite date ca sigure: 10-20% la cele trei treceri ale auditului separat, 15% la al doilea set secret, 3-5% la loturile autorului |
| Legi: text exact, sursă, data versiunii | PARȚIAL | Constituția: 156 de articole, republicarea din 2003, copie de pe Wikisource, necomparată cu Monitorul Oficial |
| Fără diacritice, greșeli de scriere, forme flexionate | PARȚIAL | 95 din 108 la formulările dificile (seturi de lucru) |
| Întrebări de continuare | PARȚIAL | 222 din 249 de replici (seturi de lucru) |
| „Explică mai simplu”, „Detalii”, „Vezi sursa” | FUNCȚIONEAZĂ | butoanele „Simpler”, „Details”, „View source”; `testRaspunsulSiButoaneleLui`, trecut în CI |
| Minimum 500 de întrebări de test | FUNCȚIONEAZĂ | 125 + 375 cerute, 568 scrise pentru reparații și 1.359 de căutare |
| Pasajul corect în primele 5, minimum 90% | FUNCȚIONEAZĂ | 1.125 din 1.187 (95%) cu Wikipedia, pe seturi de lucru; pe 120 de întrebări nevăzute 93% cu lecțiile și 91% cu Wikipedia, măsurate când existau 282, respectiv 304 lecții („găsit” include și „Nu am un răspuns sigur”) ([Evaluare/RAPORT.md](Evaluare/RAPORT.md)) |
| Minimum 85% corecte | PARȚIAL | seturile 1 și 2: 112 din 125 (90%), dar au fost folosite la reparații. Pe întrebări nevăzute **pragul nu e atins**: 50% la primul set secret, **55% la al doilea** |

### Modelul AI

| Cerința | Starea | Dovada sau ce lipsește |
| --- | --- | --- |
| llama.cpp pentru watchOS arm64, doar CPU, fără Metal, `mmap` | FUNCȚIONEAZĂ | `Native/CMakeLists.txt:14`, `Native/src/motor.cpp:89`; binarul din IPA conține codul `ggml-cpu` și nu are Metal; modelul generează în simulator |
| Alegere pe minimum 150 de întrebări, licențe | FUNCȚIONEAZĂ | 9 modele, 228 de întrebări: [Evaluare/model/RAPORT.md](Evaluare/model/RAPORT.md). Ales: Bonsai 1.7B `Q1_0`, 248.302.272 octeți, Apache 2.0 |
| Vârf sub 260 MB | NETESTAT PE CEAS | simulator: 153 MB memorie proprie, dar 591 MB cu fișierele mapate. Nu se știe care cifră contează la limita ceasului |
| Token cu token, buton de oprire | FUNCȚIONEAZĂ | simulator: text în 32 de trepte, 12,9 tokeni/s; oprire în 64 ms |
| Descărcare la avertisment de memorie sau supraîncălzire | PARȚIAL | memorie: descărcat în 38 ms, apoi răspunde din text (simulator). Supraîncălzirea nu se poate provoca în simulator |
| AI-ul ajută | PARȚIAL | nu crește numărul de răspunsuri corecte (114 din 146 cu și fără); oprit la instalare |
| Ecran Diagnostic | FUNCȚIONEAZĂ | `Personal.swift`, `struct Diagnostic`; `testSetariSiStergere` și captură |

### Datele

| Cerința | Starea | Dovada sau ce lipsește |
| --- | --- | --- |
| SQLite FTS5 comprimat, sub 20 GB | FUNCȚIONEAZĂ | `valideaza`: integritate „ok” la toate cele 4 baze; total 1,54 GB pe ceas |
| Clasele V-XII, toate materiile | PARȚIAL | 24% (236 din 960 de lecții necesare) la V-VIII și 42% (404 din 960) la IX-XII, estimat; vezi [COVERAGE.md](COVERAGE.md) |
| Evaluarea Națională și Bacalaureat | PARȚIAL | lecții despre structura probelor și Bac mode pe profil; fără variante oficiale rezolvate |
| Facultate, 10 domenii | PARȚIAL | 65 din 300 de lecții necesare (21%), la toate cele 10 domenii |
| Legislația: coduri, legea educației | LIPSEȘTE | doar Constituția, 156 din circa 6.300 de articole (2%). Portalul oficial interzice citirea automată |
| Wikipedia în română, integral | PARȚIAL | 541.653 de articole (toate cele cu text; 9.349 de pagini fără text sărite), construite și validate, dar **nepublicate** |
| Articole esențiale din Wikipedia în engleză | PARȚIAL | 999 de articole, construite, **nepublicate** |
| Wikidata | PARȚIAL | date la 302.612 articole, în pachetul Wikipedia, **nepublicat** |
| Minimum 5.000 de fapte cu sursă | FUNCȚIONEAZĂ | 5.724 în aplicație, fiecare cu linkul articolului |
| Lecții originale cu toate părțile | FUNCȚIONEAZĂ | `asistent-tool verifica`: 1.026 de lecții, 0 incomplete. Niciuna nu a fost verificată de un profesor |
| COVERAGE.md onest | FUNCȚIONEAZĂ | generat din lecții cu `scripts/coverage.py` |
| Calitatea textului din Wikipedia | PARȚIAL | sondaj de 100 de pasaje alese la întâmplare: 82 identice cu sursa, 18 citite de om, o greșeală clară, reparată; rata de eroare circa 1-2% |

### Descărcare și actualizări

| Cerința | Starea | Dovada sau ce lipsește |
| --- | --- | --- |
| **Datele în Releases** | **LIPSEȘTE** | `…/releases/download/date/manifest.json` răspunde 404. Nu pot publica eu; trebuie pornit workflow-ul `Date` |
| Descărcare cu progres, pauză, reluare, SHA-256, spațiu, alegere | PARȚIAL | merge cu un server de probă: `testDescarcareDinButoane` și descărcarea din simulator (SHA-256 corect), 13 din 13 scenarii în `tests/descarcare_reala.py`; instalarea întreagă de 1.522.761.225 de octeți, toate sumele SHA-256 corecte. De la GitHub nu s-a putut încerca |
| Internet pierdut la 10, 50, 99%, aplicație închisă, fișier corupt, spațiu puțin, versiune prea nouă | FUNCȚIONEAZĂ | `tests/descarcare_reala.py`: datele vechi rămân bune în fiecare caz |
| Exclus din backup, mod avion | PARȚIAL | `Descarcare.swift:156`; `testModAvion`, `testActualizareFaraInternet`. Modul avion adevărat este testul 3 de pe ceas |
| **Workflow la 5 zile** | **LIPSEȘTE** | scris (`date.yml`), dar **nu a rulat niciodată**: GitHub îl pornește doar de pe `main` |
| Verificare la 5 zile, buton manual, dată, noutăți | PARȚIAL | `testRegulaCinciZile`, `testActualizareFaraInternet`; lista de noutăți nu are încă date publicate |
| Instalare atomică | FUNCȚIONEAZĂ | `testActualizareStricataPastreazaVechea`, `testInchidereInTimpulLipirii` |
| Întrebările nu părăsesc ceasul | FUNCȚIONEAZĂ | singura excepție: dictarea, unde ceasul trimite vocea la Apple. Singurele adrese sunt lista de pachete (`Descarcari.swift:15`) și bucățile din ea; serverul de probă a primit doar antete obișnuite |

### Scris, voce, funcții, aspect

| Cerința | Starea | Dovada sau ce lipsește |
| --- | --- | --- |
| Tastatură, sugestii, Digital Crown | FUNCȚIONEAZĂ | `testScrisDeLaTastatura`, `testSugestiaDePeEcranulPrincipal`, `testRasfoireCuDigitalCrown` |
| Mesajul că dictarea cere internet | FUNCȚIONEAZĂ | „Romanian dictation needs internet”, `Personal.swift:184` |
| Citire cu voce ro-RO | NETESTAT PE CEAS | `Voce.swift`; butonul apare doar dacă ceasul are o voce română |
| Recunoaștere vocală offline | LIPSEȘTE, cum permitea cerința | a picat testele: [Evaluare/voce/RAPORT.md](Evaluare/voce/RAPORT.md) |
| Răsfoire materie > clasă > capitol > lecție | FUNCȚIONEAZĂ | `testRasfoireCuDigitalCrown` |
| Quiz, flashcarduri cu repetiție, statistici | FUNCȚIONEAZĂ | `testQuizPanaLaRezultat`, `testCarduri`, `testRepetitie`, `testScadenteSiStatistici` |
| Mod Bac, formule, cronologie, fapt al zilei | FUNCȚIONEAZĂ | `testFiecareDalaDeschideEcranulEi`, `testFaptNou` |
| Favorite, istoric, căutare în istoric, ștergere | FUNCȚIONEAZĂ | `testRaspunsulSiButoaneleLui`, `testSetariSiStergere` |
| Prima pornire | FUNCȚIONEAZĂ | `testPrimaPornire`, trecut în [rularea 53054672955](https://github.com/seba212021-max/AI-Assistent-ceas/actions/runs/53054672955) (codul `f1646fa`), pe drumul adevărat, nu pe o scenă de probă |
| Interfața în engleză, răspunsurile în română | FUNCȚIONEAZĂ | capturile din CI |
| Orb cu 6 stări, Reduce Motion, text mare | FUNCȚIONEAZĂ | `Orb.swift:3` și `:46`; capturi pentru fiecare stare și 7 ecrane cu text mare |
| 60 fps, vibrații, oprire cu ecranul stins | NETESTAT PE CEAS | testele 6 și 7 |

## Măsurători din simulator

Din [rularea 53024660622](https://github.com/seba212021-max/AI-Assistent-ceas/actions/runs/53024660622). La alte rulări, pe mașini diferite, viteza modelului a fost între 11 și 20 de tokeni pe secundă, iar pornirea între 0,54 și 0,86 s.

| Ce | Rezultat |
| --- | --- |
| Pornire, până la baza deschisă | 0,86 s |
| 50 de întrebări la rând | memorie de la 34 la 50 MB, stabilă după a 20-a; vârf 51 MB; cea mai lentă căutare 134 ms |
| Cu modelul Bonsai | vârf 153 MB memorie proprie; 12,9 tokeni/s; 15,4 s pentru un răspuns întreg |

Aceste măsurători sunt fără pachetul Wikipedia, care nu este publicat. Pe Linux, cu el, o căutare durează în medie 60-67 ms.

## Apelurile de rețea

| Ce | De ce |
| --- | --- |
| `github.com/…/releases/download/date/manifest.json` | lista pachetelor și a noutăților, la 5 zile sau la apăsarea butonului |
| bucățile numite în listă | descărcarea pachetelor alese |

## Câți GB pe ceas

1 GB = 1.000.000.000 octeți. Măsurat pe fișierele construite, nu estimat.

| Parte | Descărcat, octeți | Pe ceas, octeți |
| --- | ---: | ---: |
| Aplicația de ceas, cu lecțiile în ea | 8.836.617 (tot IPA-ul) | 20.494.141 |
| Model AI: Bonsai 1.7B, opțional | 248.302.272 | 248.302.272 |
| Model vocal | nu există | 0 |
| Wikipedia în română, cu Wikidata | 1.188.364.288 | 1.188.364.288 |
| Wikipedia în engleză, articole esențiale | 48.041.984 | 48.041.984 |
| Dicționar | 38.051.840 | 38.051.840 |
| Liste și manifest | 6.553 | 841 |
| Istoric, favorite, statistici | - | 4 KB - 0,8 MB, crește cu folosirea |
| Cache | - | 0 după instalare; bucățile se șterg pe măsură ce sunt lipite |
| **Total** | **1.531.597.842** | **1.543.255.366** |

**În aplicație**, baza lecțiilor are 8.216.576 octeți. Textul fiecărei materii, comprimat, în octeți: fapte interesante 485.152; matematică 87.847; istorie 75.321; română 61.857; fizică 53.993; informatică 47.908; biologie 39.956; geografie 38.279; legislație (Constituția) 36.095; engleză 29.397; logică 28.661; chimie 26.674; viața de zi cu zi 21.259; franceză 19.529; economie 10.657; psihologie 9.965; medicină 6.879; inginerie 6.198; educație civică 5.800; filosofie 5.649; drept 4.697; educație tehnologică 4.198; arte 3.835; muzică 2.758; latină 2.341. Întrebările de quiz au 380.939. Restul sunt indexuri: vecini de sens 2.592.768, căutare 1.081.344, documente 1.138.688.

**În pachetul Wikipedia:** text comprimat 608 MB, index de căutare 378 MB, titluri și adrese 83 MB, restul indexurilor 119 MB.

| Întrebare | Răspuns |
| --- | --- |
| **TOTAL ACUM PE CEAS** | **1,54 GB** cu toate pachetele; 0,02 GB fără niciunul |
| **TOTAL DUPĂ COMPLETAREA CONȚINUTULUI** | **între 1,56 și 1,60 GB**. Metoda: cele circa 1.455 de lecții lipsă, la mărimea medie a celor existente cu tot cu indexuri (10-16 MB), plus circa 6.150 de articole de lege, la mărimea articolelor din Constituție sau a celor din Wikipedia (5-30 MB) |
| **SPAȚIU LIBER NECESAR LA INSTALARE** | **1,91 GB**: pachetele, 64 MB pentru lipirea bucăților și 300 MB rezervă |
| **SPAȚIU LIBER NECESAR LA ACTUALIZARE** | circa 0,37-0,42 GB la noutățile de la 5 zile; **1,55 GB** dacă se înlocuiește toată Wikipedia, fiindcă versiunea veche rămâne până la capăt |
| **CREȘTERE ESTIMATĂ PE AN** | 30-60 MB la Wikipedia, plus pachetul de noutăți, sub 60 MB. Un pachet de probă a avut 7.966.720 de octeți |
| **Limita de 20 GB** | **DA**, este respectată |

Verificare: instalarea întreagă, prin codul aplicației, pe Linux, a ocupat 1.522.761.225 de octeți, față de 1.522.760.384 cât au fișierele adunate (diferență sub 0,001%). **În simulator nu s-a făcut o instalare cu toate pachetele**, doar cu cele de probă, pentru că datele nu sunt publicate.

Totalul e mult sub 5-10 GB din două motive: textul este comprimat (Wikipedia are 541.653 de articole în 1,19 GB) și lipsesc conținuturi: peste jumătate din lecții și codurile. Nu am adăugat date doar ca să crească mărimea.

## Ce era fals sau stricat și s-a reparat

| Ce | Cum s-a văzut |
| --- | --- |
| Interfața îngheța la deschiderea unui răspuns sau a unei lecții | `testNuSeBlocheaza` |
| „Start” de la prima pornire redeschidea ecranul | filmarea testului `testPrimaPornire` |
| Construirea bazei Wikipedia se bloca (o listă cu o legătură neînchisă, apoi numele de familie) | ar fi oprit și workflow-ul `Date` |
| În Wikipedia rămânea „en” în locul unor nume, iar „este” dispărea | sondajul din 100 de pasaje |
| Fracțiile scurte din formule erau citite greșit (3/2 ca 32) | citire de om |
| „Fără peroxizi” era tratat ca „cu peroxizi” | citirea celor 125 de răspunsuri |
| Ecuații cu logaritmi, integrale, limite, probleme în cuvinte | seturile de întrebări |
| Capturile foloseau o listă de pachete inventată | scoasă din cod; acum vine de la serverul de probă |
| Statisticile nu aveau ecran propriu | adăugat, `Personal.swift` |
| „Try again” după lipsă de spațiu nu făcea nimic, erorile de descărcare dispăreau, pauza se pierdea la repornire | agentul separat; `testDescarcareDinButoane` |
| După **Stop**, textul AI neverificat rămânea pe ecran | agentul separat |
| Calcule greșite date ca sigure (alt fel de mărime, condiții ignorate: „golește”, „gratis”, „sau”, „nu”) | agentul separat, trei treceri, și 8 loturi noi; `testPoarta`, `testLoturile`, `CapcaneTests`, `ConditiiTests` |
| Ecuații x⁴ rezolvate ca x², gaze calculate în °C, bani primiți scăzuți, vârste tratate ca „muncă împreună” | agentul separat, a treia trecere; `ConditiiTests` |
| Răspunsuri despre altcineva: legea lui Kepler la întrebarea despre Newton, populația Portugaliei din 1498, pârâul „Dunărea” de 23 km în locul fluviului | agentul separat; rulate din nou după reparație |
| Textul scris de AI se vedea ca verificat înainte să fie | agentul separat; acum scrie „AI is writing, not checked yet” |

**Nimic simulat în aplicație.** Scenele din `Demo.swift` pornesc doar cu argumentul `-ecran`, folosit la capturi, și deschid ecranele adevărate.

## Auditul agentului separat

Un agent separat, care nu a lucrat la reparații, a căutat afirmații false și funcții stricate, în trei treceri. După fiecare am reparat ce era grav.

| Trecerea | Corecte la prima rulare | Calcule greșite date ca sigure |
| --- | ---: | ---: |
| 1 | circa 113 din 221 (51%) | circa 20% |
| 2 | circa 62 din 89 (70%) | circa 20% |
| 3 | circa 60 din 82 (73%) | 3 din 30 (10%) |

La a treia trecere nu a găsit regresii, dar a găsit 10 tipare de calcule greșite; toate au fost reparate și au test. **Nu a mai existat o a patra trecere**, deci nu pot spune că nu mai sunt probleme grave. Setul secret, rulat după reparații, arată că mai sunt: 6 calcule greșite din 40.

Rămase cunoscute și nereparate: personajul principal din „Ultima noapte de dragoste…”, „cum adaug un element?” după o întrebare despre liste în Python, „Ce sunt factorii primi?” (răspunde despre genetică), „Ce este un algoritm greedy?” (fără definiție), „Cât măsoară un unghi drept?” (fără 90°), procesul prin care vântul modelează relieful, și toate greșelile din al doilea set secret.

## De unde se continuă

1. Tu: aprobi mutarea pe `main`, apoi **Actions > Date > Run workflow**. Fără asta nu există descărcări și actualizări.
2. Tu: cele 15 teste din [TESTE_PE_CEAS.md](TESTE_PE_CEAS.md).
3. Tu: alegi de unde iau codurile și legile.
4. Conținut: încă circa 47 de loturi a câte 31 de lecții, în ordinea IX-XII, V-VIII, facultate.

---

# Istoric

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
