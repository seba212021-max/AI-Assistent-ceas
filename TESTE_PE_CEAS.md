# Teste pe ceas

Aceste lucruri nu pot fi verificate în simulator. **Niciunul nu a fost făcut încă.** Notează rezultatul în dreapta.

## Acum, cu IPA-ul de probă

| Nr. | Ce faci | Ce trebuie să vezi | Rezultat |
| --- | --- | --- | --- |
| 1 | Instalezi cu WatchBridge și un Apple ID gratuit | Asistent apare pe ceas și pornește | |
| 2 | Deschizi **Setări > Diagnostic** și citești „Limita sistemului” | O valoare în MB. Trimite-o: de ea depinde alegerea modelului | |
| 3 | În Diagnostic, la Model, cauți mesajul „Procesorul nu are instrucțiunile necesare” | Mesajul nu apare | |
| 4 | Pornești modul avion și întrebi „ce este mitoza” | Răspuns și sursă, fără internet | |
| 5 | Întrebi „cine a câștigat meciul de aseară” | „Nu am informația asta” | |
| 6 | Scrii cu tastatura, fără diacritice | Merge și offline | |
| 7 | Pui o lecție la favorite, apoi instalezi același IPA peste | Lecția este încă la favorite | |
| 8 | Aștepți 7 zile și reînnoiești | Favoritele și istoricul sunt încă acolo | |
| 9 | Derulezi listele cu Digital Crown și privești orbul un minut | Mișcare fluidă, ceasul nu se încălzește | |
| 10 | Cobori mâna, apoi o ridici | Animația s-a oprit și repornește | |
| 11 | Cu o voce română instalată pe ceas, apeși **Ascultă** sub un răspuns | Răspunsul este citit în română. Fără voce română, butonul nu apare | |

## După publicarea modelelor

Sunt două, amândouă experimentale. Instalează întâi LFM2.5 350M (pentru el există o cifră de comparat: 267 MB pe Series 11), fă testul, șterge-l din **Date**, apoi repetă cu Bonsai 1.7B, care răspunde mai bine.

| Nr. | Ce faci | Ce trebuie să vezi | LFM2.5 350M | Bonsai 1.7B |
| --- | --- | --- | --- | --- |
| 12 | **Diagnostic > Test de memorie** | Testul se termină. Vârful este sub 260 MB | | |
| 13 | Dacă aplicația se închide la test, o deschizi și revii în Diagnostic | Scrie la ce pas s-a oprit | | |
| 14 | Pornești „Formulare cu AI” și pui 10 întrebări la rând | Notezi viteza (tokeni/s) și starea termică | | |
| 15 | Apeși oprirea în timpul răspunsului | Textul se oprește imediat | | |
| 16 | Dacă aplicația se închide în timpul unui răspuns, o deschizi din nou | „Formulare cu AI” s-a oprit singură, iar Diagnostic spune de ce | | |

## După publicarea pachetelor mari

| Nr. | Ce faci | Ce trebuie să vezi | Rezultat |
| --- | --- | --- | --- |
| 17 | Pornești descărcarea pe încărcător și lași ecranul stins | Continuă în fundal | |
| 18 | Oprești Wi-Fi la jumătate, apoi îl pornești | Reia de unde a rămas | |
| 19 | Instalezi din nou aplicația peste, după descărcare | Datele au rămas | |
| 20 | Cu Wikipedia instalată, întrebi „cine a compus rapsodia română” | Notezi cât durează până apare răspunsul | |
| 21 | Lași ceasul peste noapte după 5 zile de la ultima verificare | Data ultimei verificări s-a schimbat | |

## Testul de rezistență

Fă-l întâi fără AI, apoi, după publicarea modelelor, cu „Formulare cu AI” pornit. Înainte: ceasul descărcat de pe încărcător și ținut la mână, nivelul bateriei între 60% și 90%, nicio altă aplicație pornită.

### 20 de întrebări la rând

Pune-le una după alta, fără pauză: ce este mitoza, ce este fotosinteza, ce este un silogism, legea lui Ohm, teorema lui Pitagora, ce este un atom, cine a fost Mihai Viteazul, ce este inflația, ce este o metaforă, ce este ADN-ul, 15% din 240, x²-9=0, 5 km în m, ce este un algoritm, Marea Unire, ce este democrația, clima României, ce este un acid, ce este memoria, ce este un vector.

Bateria o citești din Centrul de control, restul din **Setări > Diagnostic**.

| Nr. | Ce notezi | Fără AI | Cu AI |
| --- | --- | --- | --- |
| 22 | Memoria „Folosită” înainte și după cele 20 de întrebări | | |
| 23 | Memoria „Vârf” la final. Cu AI, ținta este sub 260 MB | | |
| 24 | Temperatura din Diagnostic la întrebările 1, 10 și 20 și dacă ceasul s-a încălzit la mână | | |
| 25 | Cât durează răspunsul la întrebările 1 și 20 (și tokeni/s, cu AI) | | |
| 26 | Bateria înainte și după, plus câte minute a durat | | |
| 27 | Dacă aplicația s-a închis singură și la a câta întrebare | | |

### Situații dificile

| Nr. | Ce faci | Ce trebuie să vezi | Rezultat |
| --- | --- | --- | --- |
| 28 | Pornești modul avion, închizi aplicația de tot, o redeschizi și pui 5 dintre întrebările de mai sus | Răspunsuri cu sursă, fără mesaj de eroare despre internet | |
| 29 | În mod avion, apeși **Actualizează informațiile** | Un mesaj clar că nu e internet. Datele vechi merg în continuare | |
| 30 | Sub 20% baterie, pui 5 întrebări, apoi repeți cu modul consum redus pornit | Răspunde la toate. Notezi dacă e mai lent | |
| 31 | Pui o întrebare și cobori imediat mâna. O ridici după 10 secunde | Răspunsul e întreg sau continuă; aplicația nu s-a închis | |
| 32 | La fel, dar o ridici după 2 minute | Conversația e tot acolo | |
| 33 | După publicarea datelor: pornești o actualizare și oprești Wi-Fi la jumătate. Închizi aplicația, pornești Wi-Fi și o redeschizi | Datele vechi au mers tot timpul. Actualizarea se reia și se termină | |
| 34 | La fel, dar repornești ceasul în timpul actualizării | Aplicația pornește cu datele vechi sau cu cele noi, niciodată fără date | |
