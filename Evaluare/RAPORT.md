# Raport de evaluare

Ultima actualizare: 31 decembrie 2026. Conținut măsurat: 765 de lecții (clasele V-XII și un început de facultate), Constituția (156 de articole) și, separat, același conținut împreună cu Wikipedia în română completă (541.653 de articole, 2.242.348 de pasaje, 1,19 GB) și dicționarul. Totul a rulat pe Linux, **nimic pe ceas**.

## Cât de bună este căutarea

„Găsit” înseamnă că documentul corect apare în primele 5 rezultate **și** scorul trece de pragul de la care aplicația răspunde.

### Întrebări nevăzute (cifra care contează)

Fiecare set a fost scris înainte de rulare; cifra este cea de la prima rulare, înainte să repar ceva după el.

| Set nevăzut, prima rulare | Doar lecțiile | Cu Wikipedia | Refuzuri corecte |
| --- | ---: | ---: | ---: |
| Set 1 (70 + 20) | 56 (80%) | - | 17 din 20 |
| Set 2 (72 + 20) | 58 (80%) | - | 18 din 20 |
| Set 3 (105 + 25) | 86 (81%) | - | 22 din 25 |
| Set 4 (60 + 20), după vecini de sens și indexul de titluri | 48 (80%) | 54 (90%) | 14 din 20, cu Wikipedia 15 din 20 |
| **Set 5 (60 + 25)**, cu 282 de lecții | **57 (95%)** | **57 (95%)** | 21 din 25, cu Wikipedia 20 din 25 |
| **Set 6 (60 + 25)**, cu 304 lecții | **54 (90%)** | **52 (87%)** | 23 din 25, cu Wikipedia 19 din 25 |

**Pe seturile 5 și 6 împreună, corectul apare în primele 5 la 111 din 120 de întrebări (93%) cu lecțiile și la 109 din 120 (91%) cu Wikipedia.** Ținta de 90% este atinsă, dar la limită: seturile sunt mici, iar întrebările sunt mai „școlare” decât cele din seturile 2-4, unde prima rulare a dat circa 80%.

La setul 6, greșelile au fost: curcubeul, frigiderul, „ce a zis Socrate”, ruginirea mașinilor iarna, cum ții minte mai ușor și „cât înseamnă 1 hectar în metri pătrați” (aici răspunsul calculat, 10 000 m², era corect, dar setul aștepta lecția). Textele lipsă au fost adăugate după măsurare.

**Întrebările fără răspuns: 44 din 50 (88%) refuzate cu lecțiile, 39 din 50 (78%) cu Wikipedia. Cerința „întrebările fără răspuns refuzate” nu este îndeplinită complet.** Unele „greșeli” cu Wikipedia sunt de fapt răspunsuri bune, pentru că enciclopedia chiar conține informația (cine a scris Harry Potter, cât cântărește un elefant african). Altele sunt greșeli adevărate, ca „ce rochie să port la nuntă”.

### Întrebări despre o valoare anume

„Ce populație are Clujul”, „cine a regizat Titanic”: aici nu ajunge articolul corect, trebuie să apară chiar valoarea. Pe cele 25 de întrebări din `enciclopedie/infocasete.txt`, valoarea corectă apărea în răspuns la **10 din 25** înainte de schimbări. Acum apare la **22 din 25**, dar cifra este de set de lucru, pentru că regulile au fost corectate după el.

Ce s-a schimbat: șabloanele Wikipedia cu numere și date nu se mai pierd la extragere, infocasetele a circa 212.000 de articole devin secțiunea „Date principale”, iar o întrebare despre o însușire ia valoarea direct de acolo. Rămân fără răspuns bun altitudinea Brașovului, data morții lui Nicolae Iorga și populația Japoniei: articolele românești iau aceste valori din Wikidata, care între timp a fost inclusă.

### Seturi de lucru (căutarea a fost reglată pe ele, deci arată prea bine)

| Seturi | Întrebări | Doar lecțiile | Cu Wikipedia |
| --- | ---: | ---: | ---: |
| Pe materii, legislație și întrebări naturale (seturile 1-5 au intrat aici) | 1.039 | 996 (96%) | 991 (95%) |
| Setul 6, după corecturi | 63 | 60 (95%) | 58 (92%) |
| Cultură generală (`enciclopedie.txt`) | 60 | - | 51 (85%) |
| O valoare anume (`infocasete.txt`), articolul corect | 25 | - | 25 (100%) |
| Fără răspuns, refuzate corect | 172 | 166 (97%) | 150 (87%) |

Când apare o lecție nouă care răspunde la o întrebare veche, titlul ei se adaugă la răspunsurile acceptate (ultima dată la două întrebări: rezistența în serie și felul cuvântului „repede”).

La cele 100 de întrebări scrise pentru lecțiile noi de clasa a IX-a, prima rulare a dat 89 din 100 cu lecțiile și 87 din 100 cu Wikipedia. Întrebările au fost scrise de cine a scris și lecțiile, deci cifra este optimistă. După reparații au intrat în setul de lucru de mai sus.

La cele 131 de întrebări scrise pentru lecțiile următoare (matematică, informatică și fizică la mate-info, plus română, istorie, chimie și economie), prima rulare a dat 121 din 131 cu lecțiile. Aceeași observație: cifra este optimistă.

În total sunt 1.359 de întrebări: 1.187 cu răspuns (inclusiv calculele) și 172 fără. Toate la un loc, cu Wikipedia: 1.125 din 1.187 (95%) în primele 5.

## Ce a ajutat și ce nu

| Schimbare | Set 3, în primele 5 | Efect |
| --- | --- | --- |
| Fără vecini de sens | 86 din 105 | |
| Vecini de sens (word2vec pe Wikipedia, liste calculate dinainte, 2,4 MB) | 93 din 105 | păstrat; pe ceas nu rulează niciun model |
| Frecvența cuvintelor din toată Wikipedia | 96 din 105 | păstrat |
| Index titlu și redirecționare → articol | cultură generală: de la 42 la 51 din 60 | păstrat |
| Prag mai mare pentru enciclopedie (0,72) | refuzuri: de la 71 la 83 din 104 | păstrat |

Viteză pe un nucleu x86: circa 6 ms pe întrebare cu lecțiile, circa 35 ms cu Wikipedia. Pe ceas nu s-a măsurat.

## De ce greșește

- Cuvântul întrebării nu apare în lecție: „de ce pare rupt paiul în apă” (refracția). Lecția corectă apare des la „subiecte apropiate”.
- Cereri de moment care folosesc cuvinte din lecții: „cât e ceasul” ajunge la Relativitate (ceasurile în mișcare), „ce să mănânc la cină” la relațiile trofice.
- Cu Wikipedia activă, „cât costă un iPhone” sau „cât e ceasul la New York” găsesc articolul despre subiect, dar acesta nu răspunde la întrebare. Aplicația arată textul și sursa, deci nu inventează, dar ar trebui să spună că nu știe.

## Limitele măsurătorii

- Întrebările și lecțiile au același autor, deci întrebările reale pot da un rezultat mai slab.
- La setul 4, o etichetă la un calcul a fost corectată după rulare (aplicația dă 8,0467 km, eticheta cerea mai multe zecimale); calculele nu sunt numărate în cele 60.
- Unele întrebări „fără răspuns” au devenit legitime odată cu Wikipedia („cine a scris Harry Potter”). Au rămas numărate ca greșeli.
- Modelele de limbaj sunt evaluate separat, în `model/`.

## Cum se repetă

`scripts/evalueaza.sh` construiește baza și rulează seturile; `scripts/evalueaza.sh cale/ro.db` le rulează și cu enciclopedia.
