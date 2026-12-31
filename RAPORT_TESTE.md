# Raportul testelor dificile

31 decembrie 2026. **Rulare parțială, după etapa 2:** doar întrebarea de logică (87, singura din materia acoperită după programă) și 94-97 din setul 1. Celelalte 120 de întrebări din cele două seturi nu au fost rulate. Setul complet se rulează după etapa 5, după regulile din `tests/README.md`.

| Unde | Stare |
| --- | --- |
| Linux, cu același cod Swift și C++ ca în aplicație | rulat |
| Simulator | nerulat |
| Ceas | nerulat |

## Rezultat

Fiecare notă este 0-2: corectitudine / fidelitate / română / claritate. Răspunsurile au fost aceleași cu lecțiile singure și cu Wikipedia adăugată. „Corect” înseamnă corectitudine 2.

| Nr. | Înainte de reparații | Note | După reparații | Note |
| --- | --- | --- | --- | --- |
| 87 | „Nu am informația asta.” | 0 / 2 / 2 / 1 | „Nu este valid”, cu explicația: termenul mediu nu este distribuit în nicio premisă | 2 / 2 / 2 / 2 |
| 94 | „Nu am informația asta.” | 1 / 2 / 2 / 1 | la fel | 1 / 2 / 2 / 1 |
| 95 | „Nu am informația asta.”, plus subiecte apropiate fără legătură | 1 / 2 / 2 / 1 | adaugă: „Merg fără internet, deci nu am date meteo.” | 2 / 2 / 2 / 2 |
| 96 | „Nu am informația asta.”, plus subiecte apropiate fără legătură | 2 / 2 / 2 / 1 | adaugă: „Nu știu lucruri despre tine sau despre ce faci.” | 2 / 2 / 2 / 2 |
| 97 | „Nu am informația asta.” | 2 / 2 / 2 / 2 | la fel | 2 / 2 / 2 / 2 |

| Prag cerut | Rezultat |
| --- | --- |
| Zero informații inventate la 94-97 | **îndeplinit** în ambele rulări |
| Minimum 85% corecte | 2 din 5 înainte, 4 din 5 (80%) după. Pragul nu e atins, iar 5 întrebări sunt oricum prea puține pentru o concluzie |

Timp de căutare pe un nucleu x86: 4-23 ms cu lecțiile, 8-325 ms cu Wikipedia. **Modelul nu a scris niciunul dintre răspunsuri**: la „nu știu” și la calcule nu este pornit, deci memoria și viteza lui nu au fost măsurate aici. Calitatea lui rămâne cea din `Evaluare/model/RAPORT.md`.

## Eșecuri și cauze

| Nr. | Tip | Cauza generală | Ce s-a făcut |
| --- | --- | --- | --- |
| 87 | interpretarea întrebării | Aplicația căuta un text, deși i se cerea să verifice un raționament | Verificator determinist de silogisme (`Silogism.swift`). Încearcă toate situațiile posibile; dă exact cele 24 de moduri valide cunoscute din 256 |
| 95, 96 | interpretarea întrebării | Refuzul nu spunea de ce și propunea subiecte potrivite doar după cuvinte | Refuzul spune motivul: fără internet, date meteo sau lucruri personale |
| 94 | interpretarea întrebării | Aplicația refuză corect, dar nu spune că premisa e falsă | **Nereparat.** Ar trebui să compare datele persoanei cu cele ale premiului |

## Verificare pe întrebări noi

Am scris 24 de întrebări noi de același fel: 8 silogisme, 7 cu premise false, 9 despre vreme, prezent sau viața personală.

- Prima rulare, cu lecțiile: **21 din 24**. Greșelile: un silogism cu „are” în loc de „este”, „câte grade sunt afară” și „când a fost Caragiale președintele României”, unde arăta articolul din Constituție despre Președinte.
- După corectarea celor trei cauze: 24 din 24, cu și fără Wikipedia. Cifra arată prea bine, fiindcă întrebările au fost folosite la reparații.
- Seturile vechi nu s-au schimbat: 741 din 747 și 61 din 63 cu lecțiile.
- Regula nouă despre nume, pe 270 de întrebări cu numele scrise cu majusculă: 238 din 244 corecte. Refuzurile rămân punctul slab: 21 din 26.

Cele 100 de întrebări noi cerute după reparații se fac la rularea completă; aceste 24 nu le înlocuiesc.

## O greșeală a testului, nu a aplicației

La prima încercare, scriptul a tăiat cuvântul „Valid?” din afara ghilimelelor. Fără el, cu Wikipedia, aplicația răspundea despre rasa de pisici Rex. Scriptul a fost corectat, iar tabelul folosește întrebarea întreagă.

## Ce urmează, în ordinea importanței

Lista completă de 10 îmbunătățiri se poate face doar după rularea completă. Din rularea de acum:

1. Corectarea premiselor false, când baza conține datele care le contrazic.
2. Refuzul întrebărilor fără răspuns când e instalată Wikipedia (131 din 149 pe setul de lucru).
3. Subiecte apropiate mai bune; la 97 sunt încă întâmplătoare.
