# Seturile de întrebări dificile

| Fișier | Ce conține |
| --- | --- |
| `intrebari_dificile.json` | Setul 1: 100 de întrebări primite (id 1-100) |
| `intrebari_dificile_2.json` | Setul 2: 25 de întrebări primite (id S2-1 - S2-25) |
| `generate.json` | 275 de întrebări scrise pentru audit (id G-…); după ele s-a reparat |
| `noi.json` | 100 de întrebări noi, scrise după reparații (id R-…); doar **prima** lor rulare spune ceva despre întrebări nevăzute |
| `secrete.json` | 100 de întrebări scrise de un agent separat, rulate o singură dată (id X-…). Eșecurile au fost văzute după aceea, deci nu mai sunt secrete |
| `lucru.json` | 160 de întrebări scrise de același agent pentru reparații (id L-…) |
| `variante.json` | loturi scrise de autorul programului, fiecare rulat o dată înainte de reparații (id P-…) |
| `secrete2.json` | al doilea set secret, 100 de întrebări ale agentului separat, rulat o singură dată, la final (id Y-…) |
| `ruleaza.py` | Trece întrebările prin lanțul aplicației: `--id 87,94-97`, `--id G`, `--id R` |
| `noteaza.py` | Notează răspunsurile după cheile așteptate |
| `verifica_calcule.py` | Recalculează răspunsurile numerice așteptate, fără aplicație |
| `verifica_sursa.py` | Compară pasaje luate la întâmplare din bază cu Wikipedia |
| `test_wiki.py` | Teste pentru curățarea textului din Wikipedia |

Rezultatele sunt în `RAPORT_TESTE.md`.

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
