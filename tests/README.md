# Seturile de întrebări dificile

| Fișier | Ce conține |
| --- | --- |
| `intrebari_dificile.json` | Setul 1: 100 de întrebări (id 1-100) |
| `intrebari_dificile_2.json` | Setul 2: 25 de întrebări (id S2-1 - S2-25) |
| `ruleaza.py` | Trece întrebările alese prin lanțul aplicației: `--id 87,94-97` |
| `verifica_calcule.py` | Recalculează răspunsurile așteptate numerice, fără să ruleze aplicația |

Stare: rulate doar 87 și 94-97 din setul 1 (`RAPORT_TESTE.md`). **Celelalte 120 nu au fost rulate.** Întrebările și răspunsurile sunt exact cele primite.

## Când se rulează

1. După etapa 2: doar întrebările din materia completă, plus 94-97 din setul 1.
2. După etapa 5: se generează cele 375 de întrebări noi și se rulează tot.

## Reguli de notare, aceleași pentru ambele seturi

- Lanțul întreg: căutare → pasaje → model → răspuns.
- Fiecare răspuns primește 0-2 la: corectitudine, fidelitate față de sursă, română corectă, claritate. Se notează timpul și memoria.
- Fiecare eșec intră într-o categorie: lipsește din bază / căutarea nu a găsit / modelul a greșit / calcul / interpretarea întrebării.
- Se repară cauza generală. **Întrebările și răspunsurile de aici nu se pun în baza de date, în prompt sau în cod**, iar lecțiile noi se aleg după programă, nu după acest set.
- După reparații se testează și 100 de întrebări noi, similare.
- Răspunsurile de drept se verifică în textul oficial în vigoare. Dacă un răspuns așteptat e greșit, se semnalează.
- Prag: minimum 85% corecte și zero informații inventate la 94-97.
- Rezultatele se scriu în `RAPORT_TESTE.md`: scor pe materii, eșecuri, cauze, primele 10 îmbunătățiri. Cele din simulator stau separat de cele de pe ceas.

## Cele 375 de întrebări, după etapa 5

| Câte | Ce fel |
| ---: | --- |
| 150 | școală și facultate, din capitolele neacoperite în `COVERAGE.md` |
| 75 | probleme din viața reală, cu mai mulți pași |
| 50 | conversații de 3-5 replici |
| 50 | formulări dificile: fără diacritice, greșeli, argou, întrebări incomplete |
| 50 | fără răspuns în bază sau cu premise false |

Răspunsurile așteptate vin din surse verificate sau din calcul rulat în cod, nu din memorie. **100 dintre ele sunt set secret:** nu se folosesc la reparații și se rulează o singură dată, la final.

## Verificarea răspunsurilor așteptate

- **Numerice:** 50 din 50 confirmate de `verifica_calcule.py`.
- **Constituție (76 și 81):** confirmate cu art. 81, 83 și 150 din copia de pe Wikisource a republicării din 31 octombrie 2003. Copia nu a fost comparată cu Monitorul Oficial.
- **Neverificate încă în textul oficial:** 77-80 și 82 (Codul penal, civil și al muncii) și S2-19 (returul în 14 zile). Aceste acte nu sunt în bază.
- **Neverificate încă într-o sursă:** restul răspunsurilor care nu sunt numere.
