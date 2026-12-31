# Instalare pe Apple Watch, de pe Windows

> Drumul acesta nu a fost încă încercat pe ceasul tău. Dacă un pas arată altfel, oprește-te și trimite o poză.

## Ce îți trebuie

- PC cu Windows 10 (22H2) sau 11 și un cablu pentru iPhone;
- iPhone-ul cu care este asociat ceasul, amândouă pe aceeași rețea Wi-Fi ca PC-ul;
- ceasul cu watchOS 26 sau mai nou, pe încărcător;
- un Apple ID gratuit. E mai prudent unul separat, făcut doar pentru asta;
- spațiu liber pe ceas: mărimile exacte sunt în [DATE.md](DATE.md).

## 1. Descarcă aplicația

Deschide **Windows PowerShell** și rulează:

```powershell
irm https://raw.githubusercontent.com/seba212021-max/AI-Assistent-ceas/main/install.ps1 | iex
```

Pe Desktop apare folderul **Asistent**, cu `Asistent.ipa`. Comanda verifică fișierul descărcat, nu cere parola și nu instalează nimic pe PC.

Comanda merge abia după ce proiectul ajunge pe ramura `main`. Până atunci, ia `Asistent.ipa` din [Releases](https://github.com/seba212021-max/AI-Assistent-ceas/releases), de la cel mai nou `build`.

## 2. Pune aplicația pe ceas

Se folosește [WatchBridge](https://github.com/AdminZachary/WatchBridge), un program neoficial, făcut de altcineva. Autorul spune că a încercat drumul complet pe dispozitive reale, dar **nu precizează dacă merge cu un Apple ID gratuit**, iar eu nu am putut verifica.

1. Instalează **Apple Devices** din Microsoft Store.
2. Descarcă `watchbridge-windows.zip` din [pagina de versiuni](https://github.com/AdminZachary/WatchBridge/releases/latest), dezarhivează-l și pornește `WatchBridge.exe`. Programul nu este semnat, deci Windows te poate avertiza.
3. Conectează iPhone-ul prin cablu, deblochează-l și apasă **Ai încredere**.
4. Asociază ceasul din program și confirmă pe ceas.
5. Pe ceas: **Configurări > Intimitate și securitate > Mod dezvoltator**. Pornește-l, repornește ceasul, confirmă, apoi apasă **Check again** în program.
6. Conectează-te cu Apple ID-ul, alege `Asistent.ipa` și pornește instalarea. Programul pune întâi o aplicație mică pe iPhone, apoi Asistent pe ceas.
7. Pe iPhone: **Configurări > General > VPN și gestionare dispozitiv**, alege Apple ID-ul și apasă **Ai încredere**.

## 3. Descarcă datele

Lecțiile, Constituția și formulele vin cu aplicația, deci poți pune întrebări imediat, fără internet.

Pachetele mari se descarcă o singură dată, din **Data**, cu ceasul pe Wi-Fi și pe încărcător. Poți pune pauză; dacă se oprește internetul, reia de unde a rămas. După aceea ceasul poate sta în mod avion.

**Pachetele mari trebuie publicate întâi de tine**, o singură dată: pe GitHub, în **Actions > Date > Run workflow**, cu `tot` ales. Durează câteva ore. Butonul apare după ce proiectul ajunge pe ramura `main`.

## 4. Reînnoirea la 7 zile

Cu un Apple ID gratuit, aplicația merge 7 zile. WatchBridge are reînnoire automată; las-o pornită și ține PC-ul și iPhone-ul în aceeași rețea Wi-Fi. Dacă nu a pornit singură, deschide WatchBridge și apasă reînnoirea.

- **Nu șterge aplicația.** Odată cu ea se șterg lecțiile descărcate, istoricul și progresul.
- Folosește mereu **același Apple ID**.
- Dacă au trecut cele 7 zile, aplicația nu mai pornește. Instaleaz-o din nou peste cea veche: datele ar trebui să rămână, dar lucrul acesta trebuie încă verificat pe ceas (testul 4 din [TESTE_PE_CEAS.md](TESTE_PE_CEAS.md)).

## 5. O versiune nouă a aplicației

Rulează din nou comanda de la pasul 1 și instalează peste versiunea veche. Informațiile se actualizează separat, din aplicație: **Data > Update information**.

## Dacă ceva nu merge

| Ce vezi | Ce faci |
| --- | --- |
| Ceasul nu apare în program | Deblochează ceasul și iPhone-ul, verifică să fie pe aceeași rețea Wi-Fi și oprește VPN-ul |
| „Aplicația nu mai este disponibilă” | Au trecut 7 zile. Reînnoiește, fără să ștergi aplicația |
| „Untrusted developer” | Repetă pasul 2.7 pe iPhone |
| Limita de aplicații a fost atinsă | Un Apple ID gratuit ține cel mult 3 aplicații instalate astfel. Scoate una care nu e Asistent |
| Descărcarea datelor dă eroare 404 | Pachetele nu au fost publicate încă; vezi pasul 3 |
