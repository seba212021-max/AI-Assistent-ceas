# Raport de evaluare

Ultima actualizare: 31 decembrie 2026. Conținut măsurat: 304 de lecții (clasele V-XII și un început de facultate), Constituția (156 de articole) și, separat, același conținut împreună cu Wikipedia în română completă (532.098 de articole, 1.920.574 de pasaje). Totul a rulat pe Linux, **nimic pe ceas**.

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

**Ținta de 90% este atinsă pe setul 5, dar setul are numai 60 de întrebări și sunt mai „școlare” decât cele din seturile 2-4**, deci pe întrebări vorbite rezultatul poate fi mai aproape de 80-90%. Cele trei greșeli au fost: combinările „6 din 49”, piramidele și „ce fac dacă cineva nu respiră”; au primit apoi vocabular și o regulă pentru urgențe (acum 60 din 60).

**Întrebările fără răspuns nu sunt refuzate destul de des (80-84%): aici ținta nu este atinsă.** Regula pentru „câți bani am în cont” sau „cine câștigă la anul” a fost scrisă în același timp cu setul 5; fără ea erau 18 din 25.

### Seturi de lucru (căutarea a fost reglată pe ele, deci arată prea bine)

| Seturi | Întrebări | Doar lecțiile | Cu Wikipedia |
| --- | ---: | ---: | ---: |
| Pe materii, legislație și întrebări naturale (seturile 1-4 au intrat aici) | 687 | 679 (98%) | 676 (98%) |
| Cultură generală (`enciclopedie/`) | 60 | - | 50 (83%) |
| Fără răspuns, refuzate corect | 124 | 119 (95%) | 103 (83%) |

În total sunt 959 de întrebări: 810 cu răspuns (inclusiv 3 calcule din setul 5) și 149 fără.

## Ce a ajutat și ce nu

| Schimbare | Set 3, în primele 5 | Efect |
| --- | --- | --- |
| Fără vecini de sens | 86 din 105 | |
| Vecini de sens (word2vec pe Wikipedia, liste calculate dinainte, 2,4 MB) | 93 din 105 | păstrat; pe ceas nu rulează niciun model |
| Frecvența cuvintelor din toată Wikipedia | 96 din 105 | păstrat |
| Index titlu și redirecționare → articol | cultură generală: de la 42 la 51 din 60 | păstrat |
| Prag mai mare pentru enciclopedie (0,72) | refuzuri: de la 71 la 83 din 104 | păstrat |

Viteză pe un nucleu x86: circa 6 ms pe întrebare cu lecțiile, circa 50 ms cu Wikipedia. Pe ceas nu s-a măsurat.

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
