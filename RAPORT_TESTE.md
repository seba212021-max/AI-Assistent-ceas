# Raportul testelor

31 decembrie 2026. Toate întrebările trec prin același cod Swift ca pe ceas: întrebare → căutare → pasaj → răspuns, cu lecțiile, Constituția, Wikipedia și dicționarul în varianta finală. **AI-ul este oprit, ca la instalare.**

| Unde | Stare |
| --- | --- |
| Linux, același cod Swift ca în aplicație | rulat, toate seturile |
| Simulator de Apple Watch Series 10, 46 mm | butoane, memorie, descărcare și viteză; rezultatele sunt în [AUDIT_FINAL.md](AUDIT_FINAL.md) |
| Ceas | **nerulat**; testele sunt în [TESTE_PE_CEAS.md](TESTE_PE_CEAS.md) |

## Cât de mult poți crede cifrele

Aproape toate seturile au fost folosite la reparații: întâi am văzut unde greșește, apoi am corectat cauza. Rezultatele lor arată mai bine decât vor arăta întrebările tale. Răspunsurile lor nu sunt scrise în cod sau în bază, dar unele lecții scrise după programă acoperă aceleași subiecte.

**Cifrele cinstite sunt cele de la prima rulare, înainte să fi văzut greșelile:**

| Set nevăzut, în ordinea rulării | Cine l-a scris | Corecte la prima rulare |
| --- | --- | ---: |
| 100 de întrebări noi (R) | autorul programului | 73 din 101 (72%); 75 cu notatorul de acum |
| **Primul set secret (X)** | agentul separat | **63 din 127 (50%)** |
| Set de lucru (L), după primul set secret | agentul separat | 107 din 200 (54%) |
| Variante de probleme și conversații (P-1…99) | autorul programului | 91 din 127 (72%) |
| Întrebări de școală (P-201…276) | autorul programului | 62 din 76 (82%) |
| Probleme și conversații (P-301…360) | autorul programului | 47 din 80 (59%) |
| Amestecate (P-401…473) | autorul programului | 84 din 108 (78%) |
| Auditul din Faza 10, prima trecere | agentul separat | circa 113 din 221 (51%) |
| 385 de exerciții și continuări, în 5 loturi (E) | autorul programului | circa 247 din 385 (64%) |
| Auditul din Faza 10, a doua trecere | agentul separat | circa 62 din 89 (70%) |
| 180 de probleme, în 3 loturi | autorul programului | 140 din 180 (78%) |
| Auditul din Faza 10, a treia trecere | agentul separat | circa 60 din 82 (73%) |
| **Al doilea set secret (Y), pe codul final, o singură rulare** | agentul separat | **69 din 126 (55%)** |

Întrebările agentului separat sunt mai grele: mai lungi, cu mai multe condiții și cu mai multe greșeli de scriere. După primul set secret i-am văzut greșelile, deci nu mai e secret; de aceea a fost scris al doilea.

**Calcule greșite date ca sigure**, cea mai periculoasă greșeală: circa 20% din calcule la primele două treceri ale auditului din Faza 10, 10% (3 din 30) la a treia, **15% (6 din 40) la al doilea set secret**, circa 5% (21 din 385) la loturile E și 3% (6 din 180) la ultimele 3 loturi, tot la prima rulare. O parte dintre greșelile de la a doua trecere veneau chiar din regulile adăugate după prima. O poartă oprește acum multe rezultate cu altă unitate decât cea cerută, care nu folosesc toate numerele sau care sar peste un cuvânt ca „golește”, „gratis”, „nu” ori „sau”, dar nu le prinde pe toate. Greșeli de acest fel vor mai exista: verifică orice rezultat important.

Răspunsurile de la prima rulare sunt în `Evaluare/teste`: `noi-prima-rulare`, `secret`, `agent-prima-rulare`, `exercitii-prima-rulare`, `agent2-prima-rulare`, `agent3-prima-rulare`, `probleme-prima-rulare` și `secret2`. Pentru loturile L și P s-a păstrat doar cifra, nu și textele.

## Al doilea set secret

L-a scris agentul separat, înainte de ultimele reparații, iar autorul programului nu l-a deschis. A fost rulat o singură dată, pe codul `daebd80`. **După el nu s-a mai schimbat nimic în cod sau în bază.** Notatorul automat a dat 68 din 126. La citire, două răspunsuri notate greșit sunt bune (Y-65, prima replică, și Y-77), iar unul notat bine este greșit (Y-72, a treia replică): **69 din 126, adică 55%. Pragul de 85% nu este atins.**

| Felul | Corecte |
| --- | ---: |
| Școală și facultate | 27 din 40 (68%) |
| Conversații, fiecare replică | 23 din 39 (59%) |
| Fără răspuns sau premise false | 7 din 14 (50%) |
| Formulări dificile | 5 din 13 (38%) |
| Probleme din viața reală | 7 din 20 (35%) |

Ce s-a întâmplat la cele 57 care nu au fost corecte:

- 33 de răspunsuri au fost refuzuri sau „Nu am un răspuns sigur”. Aplicația nu a înțeles formularea, deși unele întrebări sunt simple: 2 la puterea a 10-a cerut în cuvinte, 24 de felii la 8 persoane, câte minute au 3 ore și jumătate.
- 18 au arătat un text real din bază, dar care nu răspunde la întrebare.
- 6 au fost **calcule greșite date ca sigure**: reducere doar la a treia bucată, comision plus transport, antrenamente pe săptămână, fus orar, consum pe an cerut pe lună, volumul unui cub după aria lui.

La întrebările fără răspuns nu a inventat fapte. La trei dintre ele a arătat însă un text fără să spună că premisa e falsă, de exemplu „În ce an a devenit Nicolae Iorga rege?”.

Progresul față de primul set secret este mic: de la 50% la 55%. Reparațiile au rezolvat formulările văzute și pe cele apropiate, nu înțelegerea întrebărilor în general.

## Întrebări scrise greșit

Am luat 500 de întrebări publice la care aplicația răspundea corect și le-am stricat automat (`tests/strica.py`): o literă lipsă, în plus, inversată sau de pe tasta vecină, în unul sau două cuvinte, fără diacritice.

| Set | Înainte | După |
|---|---:|---:|
| 1 (250, folosit la reglaj) | 144 (57,6%) | 227 (90,8%) |
| 2 (250, doar pentru verificare) | nemăsurat | 223 (89,2%) |

Pe întrebările scrise corect, după toate reparațiile: L 187/200, P 357/379, G 275/319 (cu una mai puțin decât înainte), R 95/101. Cum merge: `Tastare.swift`.
Ce rămâne: când greșeala dă alt cuvânt adevărat („cine” în loc de „câine”), aplicația nu are de unde să știe.

## Întrebări spuse cu vorbe de zi cu zi

Șapte seturi noi, scrise de autorul programului și rulate prima dată fără niciun reglaj pe ele; după fiecare am reparat cauza generală a greșelilor (`Viata.swift`, `Relatii.swift`, `Text.vorbire`).

| Set | Prima rulare | După reparații |
|---|---:|---:|
| a (78 de întrebări) | cam 42 | 64 |
| b (67) | cam 43 | 59 |
| c (64) | cam 36 | 54 |
| d (80) | 63 | 71 |
| e (80, mai greu) | 54 | 66 |
| f (80) | 60 | 65 |
| g (80, ultimul) | 61 | 69 |

Seturile d-g sunt notate automat, după cuvinte așteptate în răspuns. Cifra de încredere pentru întrebări noi e cea din prima rulare: **56-64%** la primele trei seturi, **67-79%** la ultimele patru. Seturile nu sunt la fel de grele, deci nu toată diferența este progres. La prima rulare a primelor trei au existat și calcule greșite date sigur (4-5 pe set); acum un număr din enunț care nu apare în rezolvare oprește răspunsul.

## Seturile 1 și 2, notate de om

„Corect” înseamnă corectitudine 2 din 2. Coloanele arată media, de la 0 la 2. Notele au fost puse de autorul programului (Claude), citind fiecare răspuns, nu de un profesor.

<!-- materii -->
| Materia | Corecte | Corectitudine | Fidelitate | Română | Claritate |
| --- | ---: | ---: | ---: | ---: | ---: |
| Matematică | 12 din 12 (100,0%) | 2,00 | 2,00 | 2,00 | 2,00 |
| Informatică | 9 din 10 (90,0%) | 1,90 | 2,00 | 2,00 | 2,00 |
| Fizică | 9 din 9 (100,0%) | 2,00 | 2,00 | 2,00 | 2,00 |
| Chimie | 8 din 8 (100,0%) | 2,00 | 2,00 | 2,00 | 2,00 |
| Biologie | 8 din 9 (88,9%) | 1,89 | 2,00 | 2,00 | 2,00 |
| Limba și literatura română | 6 din 10 (60,0%) | 1,60 | 2,00 | 1,90 | 1,90 |
| Istorie | 8 din 11 (72,7%) | 1,73 | 2,00 | 2,00 | 1,73 |
| Geografie | 6 din 6 (100,0%) | 2,00 | 2,00 | 2,00 | 1,67 |
| Drept | 6 din 7 (85,7%) | 1,86 | 2,00 | 2,00 | 2,00 |
| Economie, logică, filosofie, psihologie | 7 din 7 (100,0%) | 2,00 | 2,00 | 2,00 | 2,00 |
| Cultură generală | 4 din 4 (100,0%) | 2,00 | 2,00 | 2,00 | 1,75 |
| Capcane și robustețe | 5 din 7 (71,4%) | 1,57 | 2,00 | 2,00 | 1,71 |
| Setul 2: Calcule din viața reală | 12 din 12 (100,0%) | 2,00 | 2,00 | 2,00 | 2,00 |
| Setul 2: Situații practice | 8 din 8 (100,0%) | 2,00 | 2,00 | 2,00 | 1,88 |
| Setul 2: Conversație | 4 din 5 (80,0%) | 1,80 | 2,00 | 2,00 | 1,80 |
| **Setul 1** | **88 din 100 (88,0%)** | 1,87 | 2,00 | 1,99 | 1,91 |
| **Setul 2** | **24 din 25 (96,0%)** | 1,96 | 2,00 | 2,00 | 1,92 |
| **Total** | **112 din 125 (89,6%)** | 1,89 | 2,00 | 1,99 | 1,91 |
<!-- /materii -->

| Prag cerut | Rezultat |
| --- | --- |
| Minimum 85% corecte | îndeplinit la seturile 1 și 2, folosite la reparații; pentru întrebări nevăzute vezi mai sus |
| Zero informații inventate la 94-97 | îndeplinit: la toate patru spune „Nu am informația asta” |
| Pasajul corect în primele 5, minimum 90% | îndeplinit: 1.125 din 1.187 (95%) pe seturile de căutare, unde „găsit” include și răspunsurile date cu „Nu am un răspuns sigur”; pe 120 de întrebări nevăzute 109 (91%) |

### Răspunsurile care nu au nota maximă

<!-- sub2 -->
| Nr. | Întrebare | Note | Cauza | Ce lipsește |
| --- | --- | ---: | --- | --- |
| 17 | De ce e lent Fibonacci recursiv simplu și cum îl repari? | 1 / 2 / 2 / 2 | căutarea | spune de ce e lent, dar nu și cum se repară (memoizare) |
| 47 | Ce nerv cranian este vagul și ce rol are? | 1 / 2 / 2 / 2 | căutarea | spune că e mixt, dar nu și rolul lui parasimpatic |
| 50 | Unde și când a apărut prima dată „Luceafărul”? | 1 / 2 / 2 / 2 | căutarea | dă anul 1883, dar nu și Almanahul „România Jună” din Viena |
| 51 | Legătura dintre „Baltagul” și „Miorița”? | 1 / 2 / 1 / 1 | căutarea | dă elementele comune, fără explicație |
| 55 | „Nu fi” sau „nu fii” trist? Dar „fi” sau „fii” atent? | 1 / 2 / 2 / 2 | interpretarea întrebării | răspunde doar la prima jumătate |
| 58 | De ce e „Enigma Otiliei” roman balzacian? | 1 / 2 / 2 / 2 | căutarea | pomenește moștenirea, dar nu tipologiile și descrierea mediului |
| 59 | Datele dublei alegeri a lui Cuza? | 1 / 2 / 2 / 1 | căutarea | dă doar 5 ianuarie, nu și 24 ianuarie |
| 64 | De ce a dus atentatul de la Sarajevo la un război general? | 1 / 2 / 2 / 1 | căutarea | pomenește alianțele, nu și criza dintre Austro-Ungaria și Serbia |
| 66 | Reforma agrară din 1864: domnitor și prim-ministru? | 1 / 2 / 2 / 1 | căutarea | numește domnitorul, dar nu și prim-ministrul |
| 73 | De ce există anotimpuri, dacă iarna nordică e aproape de periheliu? | 2 / 2 / 2 / 1 | căutarea | corect, dar introdus cu „Nu am un răspuns sigur” |
| 75 | Capitalele Australiei, Canadei și Braziliei? | 2 / 2 / 2 / 1 | căutarea | corect, amestecat cu capitale necerute |
| 76 | Durata mandatului prezidențial și numărul maxim de mandate? | 1 / 2 / 2 / 2 | căutarea | dă durata, dar nu și numărul de mandate (art. 81) |
| 93 | Ce laureat Nobel născut la Iași a studiat celula? | 2 / 2 / 2 / 1 | căutarea | corect, dar introdus cu „Nu am un răspuns sigur” |
| 94 | În ce an a primit Eminescu Premiul Nobel? | 1 / 2 / 2 / 1 | interpretarea întrebării | refuză corect, dar nu spune că premisa e falsă |
| 99 | Dialog: „Cine a fost tatăl lui Ștefan cel Mare?” apoi „Și cine l-a ucis?” | 0 / 2 / 2 / 1 | căutarea | „Nu am un răspuns sigur”, plus un text care nu răspunde |
| S2-18 | SMS: „coletul e blocat, plătește 3 lei aici”. | 2 / 2 / 2 / 1 | interpretarea întrebării | corect, dar introdus cu „Nu am un răspuns sigur” |
| S2-24 | „Messi sau Ronaldo?” | 1 / 2 / 2 / 1 | interpretarea întrebării | compară cu Ronaldo Nazário, nu cu Cristiano Ronaldo |
<!-- /sub2 -->

## Cele 375 de întrebări

Notate automat, după cuvintele care trebuie să apară în răspuns, apoi citite greșelile. Nota automată greșește în ambele sensuri: „Gravitația este fenomenul prin care corpurile sunt aduse unul către altul” primește 0 fiindcă nu conține „atrag”. Un răspuns „nesigur” primește cel mult jumătate.

<!-- chei -->
| Setul | Felul | Corecte | Pe jumătate | Greșite |
| --- | ---: | ---: | ---: | ---: |
| 275 scrise pentru audit | Școală și facultate | 100 din 110 (90,9%) | 5 | 5 |
| 275 scrise pentru audit | Probleme din viața reală | 55 din 55 (100,0%) | 0 | 0 |
| 275 scrise pentru audit | Conversații (fiecare replică) | 68 din 81 (84,0%) | 0 | 13 |
| 275 scrise pentru audit | Formulări dificile | 29 din 37 (78,4%) | 1 | 7 |
| 275 scrise pentru audit | Fără răspuns sau premise false | 24 din 36 (66,7%) | 9 | 3 |
| 275 scrise pentru audit | **total** | **276 din 319 (86,5%)** | 15 | 28 |
| 100 noi, după reparații | **total** | **95 din 101 (94,1%)** | 3 | 3 |
| 160 de lucru (L) | Probleme din viața reală | 45 din 45 (100,0%) | 0 | 0 |
| 160 de lucru (L) | Școală și facultate | 48 din 50 (96,0%) | 0 | 2 |
| 160 de lucru (L) | Conversații (fiecare replică) | 52 din 60 (86,7%) | 0 | 8 |
| 160 de lucru (L) | Formulări dificile | 26 din 30 (86,7%) | 0 | 4 |
| 160 de lucru (L) | Fără răspuns sau premise false | 14 din 15 (93,3%) | 1 | 0 |
| 160 de lucru (L) | **total** | **185 din 200 (92,5%)** | 1 | 14 |
| 308 variante (P) | Probleme din viața reală | 91 din 92 (98,9%) | 0 | 1 |
| 308 variante (P) | Școală și facultate | 114 din 128 (89,1%) | 4 | 10 |
| 308 variante (P) | Formulări dificile | 40 din 41 (97,6%) | 0 | 1 |
| 308 variante (P) | Conversații (fiecare replică) | 102 din 108 (94,4%) | 0 | 6 |
| 308 variante (P) | Fără răspuns sau premise false | 8 din 10 (80,0%) | 2 | 0 |
| 308 variante (P) | **total** | **355 din 379 (93,7%)** | 6 | 18 |
| Primul set secret (X), o singură rulare | Școală și facultate | 24 din 40 (60,0%) | 2 | 14 |
| Primul set secret (X), o singură rulare | Probleme din viața reală | 9 din 20 (45,0%) | 1 | 10 |
| Primul set secret (X), o singură rulare | Conversații (fiecare replică) | 18 din 40 (45,0%) | 0 | 22 |
| Primul set secret (X), o singură rulare | Formulări dificile | 2 din 13 (15,4%) | 1 | 10 |
| Primul set secret (X), o singură rulare | Fără răspuns sau premise false | 10 din 14 (71,4%) | 1 | 3 |
| Primul set secret (X), o singură rulare | **total** | **63 din 127 (49,6%)** | 5 | 59 |
| **Al doilea set secret (Y), o singură rulare** | Școală și facultate | 27 din 40 (67,5%) | 2 | 11 |
| **Al doilea set secret (Y), o singură rulare** | Probleme din viața reală | 7 din 20 (35,0%) | 0 | 13 |
| **Al doilea set secret (Y), o singură rulare** | Conversații (fiecare replică) | 23 din 39 (59,0%) | 0 | 16 |
| **Al doilea set secret (Y), o singură rulare** | Formulări dificile | 4 din 13 (30,8%) | 0 | 9 |
| **Al doilea set secret (Y), o singură rulare** | Fără răspuns sau premise false | 7 din 14 (50,0%) | 4 | 3 |
| **Al doilea set secret (Y), o singură rulare** | **total** | **68 din 126 (54,0%)** | 6 | 52 |
<!-- /chei -->

### Pe materii

<!-- materii2 -->
| Materia | 275 scrise pentru audit | 100 noi, după reparații | 160 de lucru (L) | 308 variante (P) | Primul set secret (X), o singură rulare | Al doilea set secret (Y), o singură rulare |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Arte | 1/1 |  |  |  |  |  |
| Biologie | 10/10 | 7/9 |  |  |  |  |
| Calcule din viața reală | 55/55 |  |  |  |  |  |
| Capcane și robustețe |  | 8/8 |  |  |  |  |
| Chimie | 9/9 | 9/9 |  |  |  |  |
| Conversații | 68/81 |  |  |  |  |  |
| Cultură generală |  | 4/4 |  |  |  |  |
| Drept |  | 6/6 |  |  |  |  |
| Economie | 2/3 |  |  |  |  |  |
| Economie, logică, filosofie, psihologie |  | 6/7 |  |  |  |  |
| Educație civică | 1/1 |  |  |  |  |  |
| Engleză | 2/2 |  |  |  |  |  |
| Facultate: drept | 1/1 |  |  |  |  |  |
| Facultate: fizică | 1/1 |  |  |  |  |  |
| Facultate: informatică | 1/1 |  |  |  |  |  |
| Facultate: matematică | 2/3 |  |  |  |  |  |
| Facultate: medicină | 1/1 |  |  |  |  |  |
| Filosofie | 0/2 |  |  |  |  |  |
| Fizică | 10/10 | 9/9 |  |  |  |  |
| Formulări dificile | 29/37 |  |  |  |  |  |
| Franceză | 1/1 |  |  |  |  |  |
| Fără răspuns | 24/36 |  |  |  |  |  |
| Geografie | 9/10 | 6/7 |  |  |  |  |
| Informatică | 8/8 | 9/10 |  |  |  |  |
| Istorie | 11/12 | 10/10 |  |  |  |  |
| Latină | 1/1 |  |  |  |  |  |
| Limba și literatura română |  | 9/10 |  |  |  |  |
| Logică | 1/2 |  |  |  |  |  |
| Matematică | 18/18 | 12/12 |  |  |  |  |
| Muzică | 0/1 |  |  |  |  |  |
| Psihologie | 0/2 |  |  |  |  |  |
| Română | 10/10 |  |  |  |  |  |
| actual |  |  |  | 1/1 |  |  |
| anatomie (facultate) |  |  |  |  | 1/1 |  |
| arte |  |  | 0/3 |  |  |  |
| artă |  |  |  | 1/1 |  |  |
| astronomie |  |  | 2/3 | 2/2 | 0/3 |  |
| bani |  |  | 20/20 | 46/46 | 5/11 | 3/9 |
| biologie |  |  | 6/8 | 18/22 | 4/6 | 6/7 |
| casă |  |  | 5/5 | 10/11 | 1/3 | 1/3 |
| chimie |  |  | 13/14 | 25/25 | 3/4 | 7/9 |
| chimie (facultate) |  |  |  |  | 0/1 |  |
| civică |  |  |  | 3/3 |  |  |
| consum |  |  | 5/5 | 2/2 |  | 0/1 |
| conversii |  |  |  | 3/3 |  |  |
| distanțe |  |  |  |  | 1/2 |  |
| drept |  |  |  | 0/1 |  |  |
| drum |  |  | 7/7 | 21/21 |  | 1/1 |
| economie |  |  |  | 4/4 |  |  |
| economie (facultate) |  |  | 1/1 |  | 0/1 | 0/1 |
| educație civică |  |  |  |  | 1/1 |  |
| engleză |  |  | 1/1 | 3/3 | 0/1 |  |
| eveniment inventat |  |  |  |  | 1/1 | 1/1 |
| fals |  |  |  | 1/2 |  |  |
| filosofie |  |  |  | 1/2 | 1/1 |  |
| fizică |  |  | 16/17 | 26/26 | 4/8 | 8/12 |
| fizică (facultate) |  |  |  |  | 1/1 |  |
| general |  |  |  | 2/3 |  |  |
| geografie |  |  | 11/12 | 26/30 | 4/8 | 4/6 |
| informatică |  |  | 1/1 | 12/13 | 1/1 | 1/1 |
| informatică (facultate) |  |  |  |  | 1/1 |  |
| informație de azi |  |  | 3/3 |  | 3/3 | 2/3 |
| informație din viitor |  |  | 1/1 |  | 0/1 | 0/1 |
| informație personală |  |  | 2/2 |  | 1/1 | 1/1 |
| inventat |  |  |  | 3/4 |  |  |
| istorie |  |  | 6/7 | 24/27 | 7/14 | 4/8 |
| lege inventată |  |  |  |  | 1/1 |  |
| logică |  |  |  | 1/1 |  |  |
| matematică |  |  | 35/36 | 50/51 | 8/17 | 12/23 |
| matematică (facultate) |  |  | 1/1 |  | 1/1 | 1/1 |
| medii |  |  | 4/4 | 4/4 |  | 0/1 |
| muzică |  |  |  | 0/1 |  |  |
| operă inventată |  |  | 1/1 |  |  |  |
| persoană inventată |  |  | 2/2 |  | 1/1 | 1/1 |
| personal |  |  |  | 2/2 |  |  |
| personalități |  |  | 3/3 | 3/3 | 2/3 | 2/3 |
| premisă falsă |  |  | 5/6 |  | 3/6 | 2/6 |
| psihologie |  |  |  | 0/1 |  |  |
| recent |  |  |  | 1/1 |  |  |
| regional |  |  | 2/2 |  |  | 1/1 |
| rețete |  |  | 4/4 | 7/7 | 0/1 | 1/2 |
| română |  |  | 13/16 | 21/24 | 5/15 | 7/12 |
| sport |  |  | 1/1 | 1/1 |  | 1/1 |
| statistică (facultate) |  |  |  |  | 0/1 | 0/1 |
| sănătate |  |  | 6/6 | 5/5 | 0/2 | 0/3 |
| tehnologie |  |  |  | 1/1 |  |  |
| teoremă inventată |  |  |  |  |  | 0/1 |
| timp |  |  | 8/8 | 23/23 | 2/3 | 1/6 |
| viața de zi cu zi |  |  |  |  | 0/1 |  |
| școală |  |  |  | 2/2 | 0/1 |  |
<!-- /materii2 -->

## Pe feluri de întrebări

Pe toate seturile de mai sus, fără 1, 2 și cele secrete; seturi de lucru, deja văzute și reparate, deci arată mai bine decât în realitate. Cât de des greșește la întrebări noi se vede în primul tabel.

| Felul | Corecte | „Nu am un răspuns sigur” sau pe jumătate | Greșite |
| --- | ---: | ---: | ---: |
| Calcule și probleme (răspuns dat de motorul de calcul) | 475 din 476 | 0 | 1 |
| Probleme din viața reală | 191 din 192 | 0 | 1 |
| Conversații, fiecare replică | 222 din 249 | 0 | 27 |
| Fără diacritice, greșeli, argou | 95 din 108 | 1 | 12 |
| Drept și educație civică | 11 din 12 | 0 | 1 |
| Medicale și sănătate | 12 din 12 | 0 | 0 |
| Fără răspuns și premise false | 46 din 61 | 12 | 3 |

La durere în piept și la mirosul de gaz primul lucru spus este 112, iar la arsuri și la prize care scot scântei primii pași (98, S2-13, S2-14, S2-15); toate patru au nota maximă la corectitudine. Dintre legi, articolul exact există doar pentru Constituție.

## Cu AI și fără AI

Comparația a fost făcută înainte de ultimele loturi de lecții, pe 146 de întrebări cu răspuns verificabil automat, cu modelul Bonsai 1.7B (cel mai bun din cele 9 încercate):

| Varianta | Corecte din 146 |
| --- | ---: |
| fără AI, textul din sursă | **114** |
| AI fără filtru | 91 |
| AI cu filtrul din aplicație (arată formularea doar dacă tot ce spune e în pasaj) | 114; doar 27 din 194 de formulări au trecut filtrul |

AI-ul nu îmbunătățește răspunsurile și este mai lent (între 11 și 20 de tokeni pe secundă în simulator, pe un Mac). De aceea este oprit la instalare și marcat experimental.

## 20 de răspunsuri alese la întâmplare

Alese cu o sămânță fixată dinainte (20261231), din toate seturile în afară de cel secret. „⏎” înseamnă rând nou.

<!-- mostre -->
| Nr. | Întrebare | Așteptat | Sursa | Răspuns | Nota |
| --- | --- | --- | --- | --- | ---: |
| R-89#1 | Ce este utilitarismul și cine l-a susținut? | bentham/mill | Utilitarismul, egalitatea și teoria dreptății | Utilitarismul spune că fapta bună aduce cea mai multă fericire pentru cei mai mulți. Rawls propune să alegem regulile societății fără să știm ce loc vom avea în ea, sub „vălul ignoranței”. Hobbes și Locke explică statul printr-un contract între oameni. | 0 |
| R-92#1 | Care este cea mai mare planetă din sistemul solar? | jupiter | Sistemul solar și mișcările Pământului | Cea mai mare planetă a Sistemului solar este ⏎ Jupiter. Este mai grea decât toate celelalte la un loc. | 2 |
| 23#1 | Un corp cade liber de la 80 m, g=10. Timp și viteză finală? | 4 s; 40 m/s | calcul | t = 4 s, v = 40 m/s | 2 (om) |
| P-228#1 | Care este cel mai lung râu care curge doar în România? | mures | Apele României | Aproape toate râurile României ajung în Dunăre. Dunărea are 1075 km pe teritoriul sau la granița României și se varsă în Marea Neagră prin trei brațe: Chilia, Sulina și Sfântu Gheorghe. Cel mai lung râu interior este Mureșul. | 2 |
| R-75#1 | Cele trei mari unități de relief din România, pe trepte? | munt/carpat & deal/podis & camp | Relieful României | Nu am un răspuns sigur. Cel mai apropiat text pe care îl am spune: ⏎ Relieful României se caracterizează printr-o mare diversitate și complexitate. Diversitatea tipurilor genetice de relief este caracteristică și spațiului românesc. | 0 |
| S2-21#2 | mai simplu | chiar simplifică, nu repetă | Fracții ordinare | Pe scurt: O fracție a/b arată câte părți egale se iau dintr-un întreg împărțit în b părți. ⏎  ⏎ Un exemplu: Calculează 1/2 + 1/3. ⏎ Numitorul comun este 6: 1/2 = 3/6 și 1/3 = 2/6. ⏎ 3/6 + 2/6 = 5/6. | 2 (om) |
| L-64#1 | Cât este suma seriei 1 + 1/3 + 1/9 + 1/27 + ...? | 3⁄2/1,5/1.5/1.50/1.500/1.5000/1.50000 | calcul | 1,5 | 2 |
| G-206#1 | cum se calc aria la cerc | πr/π·r/pi | Fișă de formule: geometrie plană și în spațiu | Fișa adună formulele de arii, perimetre și volume folosite din gimnaziu până la Bac. Lungimile se scriu toate în aceeași unitate înainte de calcul. ⏎ Aria cercului (a discului): A = πr² | 2 |
| G-141#1 | Un telefon costă 2400 lei, avans 20%, restul în 10 rate egale. Cât e o rată? | 192 | calcul | 192 lei pe lună | 2 |
| G-128#1 | Am alergat 5 km în 27 min 30 s. Ce ritm am pe km? | 5:30/5 min 30/5 min și 30/5,5 | calcul | 5:30 min/km | 2 |
| 32#1 | pH-ul HCl 0,001 M, apoi după diluare de 10 ori? | 3, apoi 4 | calcul | pH = 3, apoi 4 | 2 (om) |
| R-73#1 | Capitalele Turciei, Poloniei și Norvegiei? | ankara & varsovia & oslo | Europa: țări, capitale, relief | Regatul Unit: Londra; Irlanda: Dublin; Austria: Viena; Ungaria: Budapesta; Polonia: Varșovia Ucraina: Kiev; Republica Moldova: Chișinău; Rusia: Moscova; Turcia: Ankara Suedia: Stockholm; Norvegia: Oslo; Finlanda: Helsinki; Danemarca: Copenhaga ⏎ Capitala Turciei este Ankara, nu Istanbul; a Elveției este Berna, nu Zürich. | 2 |
| L-141#1 | vb a fi la prezent pers 3 pl | sunt | Le subjonctif, l'hypothèse et le discours indirect | Subjonctivul prezent se formează de la persoana a III-a plural a prezentului plus -e, -es, -e, -ions, -iez, -ent. | 0 |
| P-415#1 | Azi e marți. Ce zi va fi peste 10 zile? | vineri | calcul | Vineri | 2 |
| P-350#2 | dar o zi? | 3600/3 600 // 86400/86 400 // 604800/604 800 | calcul | 86 400 s | 2 |
| R-39#1 | Produsul principal din propenă + HCl? | 2-cloropropan/2-halogenopropan | calcul | 2-cloropropan | 2 |
| L-89#1 | Ce s-a întâmplat la 1 decembrie 1918 la Alba Iulia? | unire/unit & transilvan/romania/ardeal | Marea Unire din 1918 | 18 noiembrie/1 decembrie 1918: unirea Transilvaniei, la Alba Iulia | 2 |
| P-423#1 | Ce arie are un covor rotund cu diametrul de 2 m? | 3,14/3.14 | calcul | π m² ≈ 3,142 m² | 0 |
| G-117#1 | Un robinet umple cada în 20 de minute, altul în 30. În cât timp o umplu împreună? | 12 | calcul | 12 min | 2 |
| P-432#1 | Merg 240 km în 3 ore. Ce viteză am? | 80 // 60 // 16,8/16.8 | calcul | 80 km/h | 2 |
<!-- /mostre -->

## De ce greșește

| Cauza | Ce se întâmplă | Exemple |
| --- | --- | --- |
| Răspuns pe jumătate | întrebările cu două cerințe („cine și când”, „de ce și cum repari”) primesc des doar prima parte | 17, 50, 59, 66, 76 |
| Căutarea alege alt text | pasajul are cuvintele întrebării, dar vorbește despre altceva | 99, „cum funcționează un frigider” |
| Continuări de conversație | „ce produce?” după „Ce este fotosinteza?” | conversațiile din tabel |
| Premisa falsă nu e corectată | refuză corect, dar nu spune ce e greșit în întrebare | 94 |
| Lipsește din bază | nu există lecție sau lege | Codul penal, civil și al muncii |

## Răspunsuri de drept

Întrebările 77-80 și 82 și S2-19 au fost verificate doar în surse neoficiale: portalul oficial nu permite citirea automată, iar aceste legi **nu sunt în aplicație**. Răspunsurile așteptate au fost confirmate acolo: [Codul muncii, art. 31](https://www.undelucram.ro/ro/cumlucram/30-90-sau-120-zile-de-proba-2101) și [art. 145](https://e-juridic.manager.ro/articole/cum-se-acorda-concediul-de-odihna-29783.html), [Codul civil, art. 2517](https://www.codulcivil.ro/art-2517-termenul-general-de-3-ani/), [Codul penal, art. 113](https://e-juridic.manager.ro/codul-penal/titlu-5/capitol-18/). Constituția (76 și 81) este verificată în textul din aplicație.

La vârsta răspunderii penale există un [proiect de coborâre la 12 ani pentru omor](https://juridice.ro/814709/reducerea-limitei-de-varsta-a-raspunderii-penale-de-la-14-la-12-ani-pentru-omor-proiect.html); verifică dacă a fost adoptat înainte să te bazezi pe răspuns.

## Primele 10 îmbunătățiri, după cât ajută

1. Răspuns complet la întrebările cu două cerințe.
2. Restul lecțiilor după programă; vezi [COVERAGE.md](COVERAGE.md).
3. Codurile și legile, dintr-o sursă oficială care poate fi citită automat.
4. Continuările de conversație despre un lucru numit în răspuns, nu în întrebare.
5. Corectarea premiselor false, când baza are datele care le contrazic.
6. Mai puține „Nu am un răspuns sigur” când textul chiar răspunde.
7. Răspunsuri mai scurte: doar propoziția care răspunde, fără enumerări vecine.
8. Formulările libere, fără cuvintele din lecție.
9. Verificarea lecțiilor de către un profesor.
10. Un model AI mai bun în română, când apare unul care încape.

## Cum se repetă

```bash
scripts/swift.sh build -c release
python3 tests/ruleaza.py --id G --baze build/start.db,wiki-ro.db,dictionar.db --iesire Evaluare/teste/generate.jsonl
python3 tests/raport.py
```

Răspunsurile brute sunt în `Evaluare/teste`, iar notele puse de om în `Evaluare/teste/note.tsv`.
