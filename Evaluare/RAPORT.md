# Raport de evaluare

Ultima actualizare: 31 decembrie 2026. Conținut măsurat: 240 de lecții (clasele V-XII) și, separat, același conținut împreună cu Wikipedia în română completă (532.098 de articole, 1.920.574 de pasaje). Fără legislație. Totul a rulat pe Linux, **nimic pe ceas**.

## Cât de bună este căutarea

„Găsit” înseamnă că documentul corect apare în primele 5 rezultate **și** scorul trece de pragul de la care aplicația răspunde.

### Întrebări nevăzute (cifra care contează)

Fiecare set a fost scris înainte de rulare și apoi măsurat o singură dată.

| Set nevăzut, prima rulare | Doar lecțiile | Cu Wikipedia | Refuzuri corecte |
| --- | ---: | ---: | ---: |
| Set 1 (70 + 20) | 56 (80%) | - | 17 din 20 |
| Set 2 (72 + 20) | 58 (80%) | - | 18 din 20 |
| Set 3 (105 + 25) | 86 (81%) | - | 22 din 25 |
| **Set 4 (60 + 20)**, după vecini de sens și indexul de titluri | 48 (80%) | **54 (90%)** | 14 din 20, cu Wikipedia 15 din 20 |

**Ținta de 90% este atinsă la limită, doar cu pachetul Wikipedia descărcat și pe un set de numai 60 de întrebări.** Cu pachetul mic din aplicație rezultatul e în jur de 80%; șase dintre cele 12 greșeli ale setului 4 sunt subiecte care nu există în lecții (Freud, becul, somnul, stresul, placebo, Enescu). Întrebările fără răspuns **nu** sunt refuzate destul de des: aici ținta nu este atinsă.

### Seturi de lucru (căutarea a fost reglată pe ele, deci arată prea bine)

| Seturi | Întrebări | Doar lecțiile | Cu Wikipedia |
| --- | ---: | ---: | ---: |
| Pe materii și întrebări naturale (seturile 1-3 au intrat aici) | 607 | 593 (97%) | 589 (97%) |
| Cultură generală (`enciclopedie/`) | 60 | - | 50 (83%) |
| Fără răspuns, refuzate corect | 104 | 100 (96%) | 83 (79%) |

În total sunt 854 de întrebări: 730 cu răspuns și 124 fără.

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
- Întrebări personale care folosesc cuvinte din lecții: „câți bani am în cont” ajunge la Educație financiară, „ce mesaj am primit” la Comunicare.
- Cu Wikipedia activă, „cât costă un iPhone” sau „cât e ceasul la New York” găsesc articolul despre subiect, dar acesta nu răspunde la întrebare. Aplicația arată textul și sursa, deci nu inventează, dar ar trebui să spună că nu știe.

## Limitele măsurătorii

- Întrebările și lecțiile au același autor, deci întrebările reale pot da un rezultat mai slab.
- La setul 4, o etichetă la un calcul a fost corectată după rulare (aplicația dă 8,0467 km, eticheta cerea mai multe zecimale); calculele nu sunt numărate în cele 60.
- Unele întrebări „fără răspuns” au devenit legitime odată cu Wikipedia („cine a scris Harry Potter”). Au rămas numărate ca greșeli.
- Modelele de limbaj sunt evaluate separat, în `model/`.

## Cum se repetă

`scripts/evalueaza.sh` construiește baza și rulează seturile; `scripts/evalueaza.sh cale/ro.db` le rulează și cu enciclopedia.
