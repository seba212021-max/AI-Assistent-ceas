# Raport de evaluare

Ultima actualizare: 31 decembrie 2026. Conținut măsurat: 172 de lecții, 1.639 de pasaje, clasele IX-XII, fără Wikipedia și fără legislație.

## Cât de bună este căutarea

„Găsit” înseamnă că lecția corectă apare în primele 5 rezultate **și** scorul trece de pragul de la care aplicația răspunde.

| Măsurătoare | Întrebări | Găsit în primele 5 | Refuzuri corecte |
| --- | ---: | ---: | ---: |
| Seturi de lucru (căutarea a fost reglată pe ele) | 326 | 326 (100%) | 40 din 40 |
| **Set separat 1**, prima rulare | 70 | **56 (80%)** | **17 din 20** |
| **Set separat 2**, prima rulare, după corecturi | 72 | **58 (80%)** | **18 din 20** |

**Ținta de 90% nu este atinsă pe întrebări nevăzute.** Cifra care contează este cea din seturile separate: seturile de lucru arată mai bine doar pentru că au fost folosite la reglaj.

## De ce greșește

- Întrebări din viața de zi cu zi, al căror cuvânt nu apare în lecție: „de ce pare rupt paiul în apă” (refracția).
- Lecții apropiate: „când e inversabilă o matrice” găsește Determinanți, nu Matricea inversă.
- În aproximativ jumătate din greșeli aplicația spune că nu știe, dar propune lecția corectă la „subiecte apropiate”.
- Întrebări care nu au răspuns, dar conțin cuvinte din lecții: „cum găsesc o iubită” ajunge la romane.

## Limitele măsurătorii

- Întrebările și lecțiile au același autor, deci întrebările reale pot da un rezultat mai slab.
- Setul separat 1 a fost apoi folosit la reglaj și a trecut în `intrebari/naturale.txt`. O întrebare din setul 1 era etichetată greșit („cât e sin de 30 de grade” e rezolvată corect de calculator); este numărată aici ca greșeală.
- Nu s-a măsurat încă niciun model de limbaj și nimic nu a rulat pe ceas.

## Cum se repetă

`scripts/evalueaza.sh` construiește baza și rulează ambele grupe de seturi.
