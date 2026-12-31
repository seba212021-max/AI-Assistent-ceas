# Asistent

Asistent care răspunde în limba română, pentru Apple Watch Series 10 (46 mm), gândită să meargă fără internet. Caută în lecțiile de pe ceas, arată răspunsul și sursa, iar când nu găsește spune că nu știe.

Butoanele și meniurile sunt în engleză; răspunsurile, lecțiile și întrebările sunt în română.

> **Stadiu: în lucru.** Aplicația nu a fost încă încercată pe un ceas real. Ce trebuie verificat acolo este în [TESTE_PE_CEAS.md](TESTE_PE_CEAS.md).

| Vrei să afli | Citește |
| --- | --- |
| Ce este gata și ce urmează | [PLAN.md](PLAN.md) |
| Ce lecții există | [COVERAGE.md](COVERAGE.md) |
| Cât de bine răspunde | [Evaluare/RAPORT.md](Evaluare/RAPORT.md) |
| Ce model AI a fost ales și de ce e oprit | [Evaluare/model/RAPORT.md](Evaluare/model/RAPORT.md) |

## Instalare

Ai nevoie de un PC cu Windows 10 (22H2) sau 11, un cablu pentru iPhone, ceasul asociat cu iPhone-ul, watchOS 26 sau mai nou și un Apple ID gratuit.

### 1. Descarcă aplicația

Deschide **Windows PowerShell** și rulează:

```powershell
irm https://raw.githubusercontent.com/seba212021-max/AI-Assistent-ceas/main/install.ps1 | iex
```

Pe Desktop apare folderul **Asistent**, cu `Asistent.ipa`. Comanda nu cere parola și nu instalează nimic pe PC. Funcționează după ce proiectul ajunge pe ramura `main`; până atunci ia `Asistent.ipa` din [Releases](https://github.com/seba212021-max/AI-Assistent-ceas/releases).

### 2. Instaleaz-o pe ceas

Se folosește [WatchBridge](https://github.com/AdminZachary/WatchBridge), un program neoficial, făcut de altcineva. Autorul spune că a încercat drumul complet pe dispozitive reale, dar **nu precizează dacă merge cu un Apple ID gratuit** și nu am putut verifica. E mai prudent un Apple ID separat, făcut pentru asta.

1. Instalează **Apple Devices** din Microsoft Store.
2. Descarcă `watchbridge-windows.zip` din [pagina de versiuni](https://github.com/AdminZachary/WatchBridge/releases/latest), dezarhivează-l și pornește `WatchBridge.exe`. Programul nu este semnat, deci Windows te poate avertiza.
3. Conectează iPhone-ul prin cablu, deblochează-l și apasă **Ai încredere**.
4. Asociază ceasul din program și confirmă pe ceas.
5. Pe ceas: **Configurări > Intimitate și securitate > Mod dezvoltator**. Pornește-l, repornește ceasul, confirmă, apoi apasă **Check again** în program.
6. Conectează-te cu Apple ID-ul, alege `Asistent.ipa` și pornește instalarea. Programul pune întâi o aplicație mică pe iPhone, apoi Asistent pe ceas.
7. Pe iPhone: **Configurări > General > VPN și gestionare dispozitiv**, alege Apple ID-ul și apasă **Ai încredere**.

### 3. Descarcă datele

Aplicația vine cu un pachet mic de lecții și merge imediat. Modelul AI și pachetele mari **nu sunt publicate încă**. Când vor fi, se descarcă din **Data**, o singură dată, cu ceasul pe Wi-Fi și pe încărcător.

## Reînnoirea la 7 zile

Cu un Apple ID gratuit, aplicația merge 7 zile. WatchBridge are reînnoire automată înainte de expirare; las-o pornită și ține PC-ul și iPhone-ul în aceeași rețea Wi-Fi. Dacă nu a pornit singură, deschide WatchBridge și apasă reînnoirea.

- **Nu șterge aplicația.** Ștergerea ei șterge și lecțiile, istoricul și progresul.
- Folosește **același Apple ID**, ca aplicația să rămână aceeași pentru ceas.
- Dacă au trecut cele 7 zile, aplicația nu pornește, dar datele ar trebui să rămână. Instalează din nou peste ea. Acest lucru este încă de verificat pe ceas.

## Actualizări

- **Aplicația:** rulează din nou comanda de la pasul 1 și instalează peste versiunea veche.
- **Informațiile:** aplicația verifică la deschidere dacă au trecut 5 zile. Poți verifica și din **Data > Update information**. Actualizările pornesc după ce rulezi prima dată workflow-ul **Date** din Actions; apoi se fac singure la 5 zile.

Întrebările, istoricul și progresul nu părăsesc ceasul. Aplicația descarcă doar fișiere publice, aceleași pentru toți.

## Limite cunoscute

- **Profilul:** aplicația este reglată pentru matematică-informatică. Matematica, informatica și fizica apar primele, iar **Bac mode** arată probele profilului. În **Settings** se pot schimba profilul și clasa.
- **Conținut:** există 467 de lecții, pentru clasele V-XII și un început de facultate, la o parte dintre materii, și 5.724 de fapte interesante din Wikipedia. Din legislație există doar Constituția. Lipsesc codurile și cea mai mare parte din facultate. Pachetul Wikipedia este construit, dar nepublicat.
- **Căutare:** pe cele mai noi 120 de întrebări nevăzute, textul potrivit apare în primele 5 rezultate în 9 cazuri din 10, dar pe întrebări mai libere a fost și 8 din 10. Când nu există răspuns, refuză corect în circa 9 cazuri din 10 cu lecțiile și în 8 din 10 cu Wikipedia; în rest arată un text care nu răspunde la întrebare.
- **AI:** modelele mici încercate greșesc des în română, așa că AI-ul este oprit din start și marcat experimental. Aplicația arată direct textul din sursă.
- **Memorie:** limita de memorie a ceasului nu este documentată de Apple; ecranul **Diagnostic** o măsoară.
- **Dictarea în română cere internet.** Offline se scrie de la tastatură. Recunoașterea vocală offline a fost încercată și nu a trecut testele ([raport](Evaluare/voce/RAPORT.md)).

## Pentru dezvoltare

Totul se compilează în GitHub Actions, fără Mac. Testele și evaluarea rulează și pe Linux, cu Docker:

```bash
scripts/swift.sh test
scripts/swift.sh build -c release && scripts/evalueaza.sh
```

Lecțiile originale din `Continut/lectii` au licența CC BY-SA 4.0.
