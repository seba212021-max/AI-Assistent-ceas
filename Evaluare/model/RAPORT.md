# Compararea modelelor

31 decembrie 2026. Totul a rulat pe Linux x86 cu puntea din aplicație (`Native/`, llama.cpp `v1.2.0`, un fir), **nimic pe ceas**.

**Concluzia:** Bonsai 1.7B (1 bit) este cel mai bun și devine modelul experimental recomandat pentru teste. Nici el nu întrece textul original din lecție, deci AI-ul rămâne oprit din start.

## Cum s-a măsurat

248 de întrebări în română, fiecare cu pasajul ei: 228 cu răspuns în pasaj și 20 cu un pasaj care nu răspunde. Aceleași instrucțiuni, cel mult 70 de tokeni, fără elemente aleatoare.

- **Corect**: răspunsul conține cuvintele-cheie așteptate.
- **Fidel**: nu apar numere noi și cel mult 15% din cuvinte lipsesc din pasaj și întrebare.
- **Bun**: corect, fidel, fără repetiții și fără engleză.
- **Refuz**: spune că nu știe când pasajul nu răspunde.

Notarea este automată, deci aproximativă. Gramatica nu are notă separată: am citit doar mostre.

## Rezultate

| Model | Licență | Fișier | Corect | Fidel | Bun | Refuz | Memorie proprie | Tokeni/s pe x86 |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Bonsai 1.7B, 1 bit** | Apache 2.0 | 248 MB | 67% | 79% | **56%** | 0 din 20 | 173 MB, **110 MB** cu setările noi | 7 |
| Gemma 3 270M, Q4_K_M | Gemma | 253 MB | 44% | 72% | 35% | 0 din 20 | 72 MB | 13 |
| Granite 4.0 H 350M, Q4_K_M | Apache 2.0 | 223 MB | 35% | 83% | 32% | 0 din 20 | 70 MB | 10 |
| LFM2.5 230M, Q6_K | LFM 1.0 | 191 MB | 41% | 63% | 30% | 0 din 20 | 41 MB | 25 |
| Granite 4.0 350M, Q4_K_M | Apache 2.0 | 237 MB | 32% | 68% | 24% | 0 din 20 | 69 MB | 12 |
| Qwen3 0.6B, IQ2_M | Apache 2.0 | 332 MB | 29% | 64% | 19% | 0 din 20 | 171 MB | 10 |
| LFM2.5 350M, Q4_K_M | LFM 1.0 | 229 MB | 25% | 51% | 14% | 0 din 20 | 42 MB | 17 |
| Falcon H1 0.5B, Q3_K_M | Falcon | 253 MB | 37% | 17% | 10% | 0 din 20 | 74 MB | 15 |
| Qwen3.5 0.8B, IQ2_M | Apache 2.0 | 372 MB | 37% | 3% | 2% | **9 din 20** | 136 MB | 7 |
| *Fără model: propozițiile potrivite din lecție* | - | 0 | 97% | prin definiție | **96%** | - | 0 | instantaneu |

Viteza este orientativă: trei procese rulau deodată. LFM2.5 230M a răspuns în engleză la 30% dintre întrebări.

## Ce ajunge pe ecran

Aplicația arată formularea modelului doar dacă tot ce spune se regăsește în pasaj; altfel revine la textul original.

| Model | Răspunsuri arătate din 228 | Corecte | Corecte cu textul direct, la aceleași întrebări | Arătate deși pasajul nu răspunde |
| --- | ---: | ---: | ---: | ---: |
| **Bonsai 1.7B** | 150 | 117 (78%) | 148 | 9 din 20 |
| Granite 4.0 H 350M | 124 | 69 (55%) | 121 | 9 din 20 |
| Gemma 3 270M | 126 | 76 (60%) | 125 | 11 din 20 |
| LFM2.5 230M | 97 | 64 (65%) | 94 | 9 din 20 |
| Granite 4.0 350M | 102 | 52 (50%) | 102 | 2 din 20 |
| Qwen3 0.6B | 67 | 33 (49%) | 65 | 5 din 20 |
| LFM2.5 350M | 58 | 28 (48%) | 58 | 6 din 20 |
| Falcon H1 0.5B | 37 | 23 (62%) | 35 | 2 din 20 |
| Qwen3.5 0.8B | 14 | 9 | 14 | 0 din 20 |

Doar Qwen3.5 recunoaște uneori că pasajul nu răspunde, dar comprimat la 2 biți inventează în aproape toate celelalte răspunsuri. De aceea refuzul îl decide căutarea, nu modelul.

## Mostre

| Întrebare | Bonsai 1.7B | Gemma 3 270M | LFM2.5 350M |
| --- | --- | --- | --- |
| Care organit produce energie prin respirație celulară? | Mitocondriile produc energie prin respirația celulară. | Acestei informații sunt din textul dat. | Care organiză produc energie prin respirație celulară? Cure: Cellulare |
| Ce oprește stratul de ozon? | Stratul de ozon oprește o mare parte din radiația ultravioletă. | Stratul de ozon este oprește de obicei de la o zonă de câmp… | Oprește stratul de ozon în zonele de căldură: una caldă, două temperate, două reci. |
| Ce se află la baza piramidei lui Maslow? | La baza piramidei lui Maslow, se află la nivelul de nevoi fiziologice. | Motivația intrinsecă vine din plăcerea activității… | Bază piramidei lui Maslow înseamnă că motivele sunt influencate… |
| Cine nu avea drepturi politice la Atena? | **Greșit:** Cetățeni, sclavii și străinii. | repetă întrebarea | Nem poate avea drepturi politice la Atena… |

Ultimul rând arată riscul: propoziția sună bine, dar schimbă „femeile” cu „cetățenii”.

## Memoria, partea nesigură

„Memorie proprie” este ce ocupă modelul peste fișierul mapat (`mmap`). Pentru Bonsai am trecut memoria conversației pe 8 biți și contextul de la 1024 la 768 de tokeni: de la 173 la 110 MB. Pe 12 întrebări, 11 răspunsuri au rămas identice, iar unul diferă ușor.

**Nu se știe dacă watchOS numără și fișierul mapat la limită.** Dacă nu, Bonsai ar sta în jur de 140 MB cu tot cu aplicația, sub ținta de 260 MB. Dacă da, ar trece de 380 MB și nu ar merge deloc. Cifra ta de 267 MB pentru LFM2.5 350M (fișier de 229 MB) seamănă cu a doua variantă. Testul de memorie din Diagnostic arată ambele valori; pașii sunt în `TESTE_PE_CEAS.md`.

Dacă sistemul închide aplicația cât lucrează modelul, la următoarea pornire AI-ul se oprește singur.

## Cum se repetă

`python3 Evaluare/model/set.py` face setul, `evalueaza model.gguf set.tsv 768 1 70` (din `Native/`) rulează un model, iar `python3 Evaluare/model/noteaza.py <folder>` dă tabelul. Răspunsurile brute nu sunt în repo.
