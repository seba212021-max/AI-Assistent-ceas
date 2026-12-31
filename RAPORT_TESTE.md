# Raportul testelor

31 decembrie 2026. Toate întrebările trec prin același cod Swift ca pe ceas: întrebare → căutare → pasaj → răspuns, cu lecțiile, Constituția, Wikipedia și dicționarul în varianta finală. **AI-ul este oprit, ca la instalare.**

| Unde | Stare |
| --- | --- |
| Linux, același cod Swift ca în aplicație | rulat, toate seturile |
| Simulator de Apple Watch Series 10, 46 mm | butoane, memorie, descărcare și viteză; rezultatele sunt în [AUDIT_FINAL.md](AUDIT_FINAL.md) |
| Ceas | **nerulat**; testele sunt în [TESTE_PE_CEAS.md](TESTE_PE_CEAS.md) |

## Cât de mult poți crede cifrele

Seturile 1 și 2, cele 275 și cele 100 de întrebări noi au fost folosite la reparații: întâi am văzut unde greșește, apoi am corectat cauza. Rezultatele lor arată mai bine decât vor arăta întrebările tale. Răspunsurile lor nu sunt scrise în cod sau în bază, dar unele lecții scrise după programă acoperă aceleași subiecte.

Doar două cifre sunt pe întrebări nevăzute:

- cele 100 de întrebări noi, la **prima** rulare: **73 din 101 replici corecte (72%)**;
- @SECRET@

## Seturile 1 și 2, notate de om

„Corect” înseamnă corectitudine 2 din 2. Coloanele arată media, de la 0 la 2. Notele au fost puse de autorul programului (Claude), citind fiecare răspuns, nu de un profesor.

<!-- materii -->
<!-- /materii -->

| Prag cerut | Rezultat |
| --- | --- |
| Minimum 85% corecte | îndeplinit la seturile 1 și 2, folosite la reparații; pentru întrebări nevăzute vezi mai sus |
| Zero informații inventate la 94-97 | îndeplinit: la toate patru spune „Nu am informația asta” |
| Pasajul corect în primele 5, minimum 90% | îndeplinit pe setul de căutare: @CAUTARE@ |

### Răspunsurile care nu au nota maximă

<!-- sub2 -->
<!-- /sub2 -->

## Cele 375 de întrebări

Notate automat, după cuvintele care trebuie să apară în răspuns, apoi citite greșelile. Nota automată greșește în ambele sensuri: „Gravitația este fenomenul prin care corpurile sunt aduse unul către altul” primește 0 fiindcă nu conține „atrag”. Un răspuns „nesigur” primește cel mult jumătate.

<!-- chei -->
<!-- /chei -->

### Pe materii

<!-- materii2 -->
<!-- /materii2 -->

## Pe feluri de întrebări

@FELURI@

## Cu AI și fără AI

Comparația a fost făcută înainte de ultimele loturi de lecții, pe 146 de întrebări cu răspuns verificabil automat, cu modelul Bonsai 1.7B (cel mai bun din cele 9 încercate):

| Varianta | Corecte din 146 |
| --- | ---: |
| fără AI, textul din sursă | **114** |
| AI fără filtru | 91 |
| AI cu filtrul din aplicație (arată formularea doar dacă tot ce spune e în pasaj) | 114; doar 27 din 194 de formulări au trecut filtrul |

AI-ul nu îmbunătățește răspunsurile și este mai lent (11 tokeni pe secundă în simulator, pe un Mac). De aceea este oprit la instalare și marcat experimental.

## 20 de răspunsuri alese la întâmplare

Alese cu o sămânță fixată dinainte (20261231), din toate seturile în afară de cel secret. „⏎” înseamnă rând nou.

<!-- mostre -->
<!-- /mostre -->

## De ce greșește

| Cauza | Ce se întâmplă | Exemple |
| --- | --- | --- |
| Răspuns pe jumătate | întrebările cu două cerințe („cine și când”, „de ce și cum repari”) primesc des doar prima parte | 17, 50, 59, 66, 76 |
| Căutarea alege alt text | pasajul are cuvintele întrebării, dar vorbește despre altceva | 99, „cum funcționează un frigider” |
| Continuări de conversație | „unde se află tabloul?” după „Cine a pictat Mona Lisa?” | conversațiile din tabel |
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
