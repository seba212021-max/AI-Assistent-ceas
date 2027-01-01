# Asistent

Asistent care răspunde în limba română, pentru Apple Watch Series 10 (46 mm), gândită să meargă fără internet. Caută în lecțiile de pe ceas, arată răspunsul și sursa, iar când nu găsește spune că nu știe.

Butoanele și meniurile sunt în engleză; răspunsurile, lecțiile și întrebările sunt în română.

> **Stadiu: în lucru.** Aplicația nu a fost încă încercată pe un ceas real. Ce trebuie verificat acolo este în [TESTE_PE_CEAS.md](TESTE_PE_CEAS.md).

| Vrei să afli | Citește |
| --- | --- |
| Ce este gata și ce urmează | [PLAN.md](PLAN.md) |
| Ce lecții există | [COVERAGE.md](COVERAGE.md) |
| Ce este dovedit, cerință cu cerință, și câți GB ocupă | [AUDIT_FINAL.md](AUDIT_FINAL.md) |
| Cât de bine răspunde la întrebări | [RAPORT_TESTE.md](RAPORT_TESTE.md) |
| Cât de bine găsește textul potrivit | [Evaluare/RAPORT.md](Evaluare/RAPORT.md) |
| Ce model AI a fost ales și de ce e oprit | [Evaluare/model/RAPORT.md](Evaluare/model/RAPORT.md) |

## Instalare și reînnoire

Pașii pentru Windows, de la prima instalare până la reînnoirea de la 7 zile, sunt în [INSTALARE.md](INSTALARE.md).

## Actualizări

- **Aplicația:** rulează din nou comanda de la pasul 1 din [INSTALARE.md](INSTALARE.md) și instalează peste versiunea veche.
- **Informațiile:** aplicația verifică la deschidere dacă au trecut 5 zile. Poți verifica și din **Data > Update information**. Actualizările pornesc după ce rulezi prima dată workflow-ul **Date** din Actions; apoi se fac singure la 5 zile.

Întrebările scrise, istoricul și progresul nu părăsesc ceasul. Dacă dictezi, vocea este trimisă la Apple, ca în orice aplicație. Aplicația descarcă doar fișiere publice, aceleași pentru toți.

## Limite cunoscute

- **Profilul:** aplicația este reglată pentru matematică-informatică. Matematica, informatica și fizica apar primele, iar **Bac mode** arată probele profilului. În **Settings** se pot schimba profilul și clasa.
- **Conținut:** există 1.026 de lecții, pentru clasele V-XII și un început de facultate, la o parte dintre materii, și 5.724 de fapte interesante din Wikipedia. Din legislație există doar Constituția. Lipsesc codurile și cea mai mare parte din facultate. Pachetul Wikipedia este construit, dar nepublicat.
- **Răspunsuri:** la întrebări pe care nu le-a mai văzut, între 50% și 82% au fost corecte, după cât de grele erau; la ultimul test secret, 55%; cifrele sunt în [RAPORT_TESTE.md](RAPORT_TESTE.md). Greșește mai ales la întrebări cu două cerințe și la continuările de conversație. Uneori dă sigur pe el un calcul greșit: la testele scrise de un agent separat, între unul din zece și unul din cinci calcule; la cele scrise de autor, unul din 25-30. Pașii sunt sub răspuns: verifică-i la orice rezultat important.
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
