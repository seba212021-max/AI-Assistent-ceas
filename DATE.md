# Datele descărcate de aplicație: surse și licențe

> Stare: la 31.12.2026 niciun fișier nu este publicat încă. Publicarea se pornește din Actions, workflow-ul „Date”.

După publicare, fișierele stau în [Releases, eticheta „date”](https://github.com/seba212021-max/AI-Assistent-ceas/releases/tag/date), în bucăți de cel mult 32 MB. Aplicația le descarcă, le verifică cu SHA-256 și le lipește.

| Pachet | Sursă | Licență | Modificări |
| --- | --- | --- | --- |
| Model Bonsai 1.7B (1 bit) | [prism-ml/Bonsai-1.7B-gguf](https://huggingface.co/prism-ml/Bonsai-1.7B-gguf) | [Apache 2.0](licente/Bonsai-Apache-2.0.txt), [notă](licente/Bonsai-NOTICE.txt) | niciuna, fișierul este doar tăiat în bucăți |
| Model LFM2.5-350M (Q4_K_M) | [LiquidAI/LFM2.5-350M-GGUF](https://huggingface.co/LiquidAI/LFM2.5-350M-GGUF) | [LFM Open License 1.0](licente/LFM-Open-License-1.0.txt); folosirea comercială este permisă doar sub 10 milioane USD venit anual | niciuna, fișierul este doar tăiat în bucăți |
| Lecții originale | acest proiect, `Continut/lectii` | CC BY-SA 4.0 | |
| Wikipedia în română | [dumps.wikimedia.org/rowiki](https://dumps.wikimedia.org/rowiki/), articolele au adresa lor în aplicație | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/deed.ro) | scoase tabelele, notele, galeriile și bibliografiile; din casete rămân câmpurile de bază, în secțiunea „Date principale”; formulele trecute în text simplu; scoase propozițiile rămase fără cuvinte după curățare |
| Wikidata (în pachetul Wikipedia) | [dumps.wikimedia.org/wikidatawiki](https://dumps.wikimedia.org/wikidatawiki/) | [CC0](https://creativecommons.org/publicdomain/zero/1.0/deed.ro) | date scurte (naștere, funcții, populație, capitale), adăugate la „Date principale”; valorile fără nume în română sau engleză sunt scoase |
| Dicționar român | [Wikționar, dumps.wikimedia.org/rowiktionary](https://dumps.wikimedia.org/rowiktionary/) | CC BY-SA 4.0 | 97.761 de cuvinte: sensuri, plural, sinonime, traduceri |
| Fapte interesante (în aplicație) | propoziții din Wikipedia în română, `Continut/fapte.jsonl`; fiecare are titlul și adresa articolului | CC BY-SA 4.0 | alese automat cu `scripts/date/fapte.py`, text neschimbat; verificate doar prin sondaj |
| Frecvențe și vecini de sens (în aplicație) | calculate din Wikipedia în română, `Continut/frecvente.txt` și `Continut/vecini.txt` | CC BY-SA 4.0 | liste de rădăcini de cuvinte, fără text din articole |
| Formele cuvintelor și perechile lor, pentru greșelile de tastare | numărate în Wikipedia în română, `Continut/forme.txt`; cuvintele de zi cu zi din `Continut/uzuale.txt` sunt scrise pentru aplicație | CC BY-SA 4.0 / proprii | cuvinte și frecvențe, fără text din articole |
| Constituția României (în aplicație) | [Wikisource](https://ro.wikisource.org/wiki/Constitu%C8%9Bia_Rom%C3%A2niei_(2003)), textul republicat în Monitorul Oficial nr. 767/2003 | text oficial, fără drepturi de autor | împărțit pe articole; necomparat cu Monitorul Oficial |
| Wikipedia în engleză, esențial | [dumps.wikimedia.org/enwiki](https://dumps.wikimedia.org/enwiki/), lista „Vital articles”, nivelul 3 | CC BY-SA 4.0 | circa 1.000 de articole, prelucrate la fel ca cele în română |
| Noutăți, la 5 zile | [modificările zilnice publicate de Wikimedia](https://dumps.wikimedia.org/other/incr/rowiki/) | CC BY-SA 4.0 | doar articole editate de oameni, în versiunea care a rezistat cel puțin 24 de ore |

## Mărimi, măsurate pe fișierele construite la 31.12.2026

| Parte | Descărcat, octeți | Pe ceas, octeți |
| --- | ---: | ---: |
| Aplicația de ceas, cu lecțiile în ea | 8.836.617 (tot IPA-ul) | 20.494.141 |
| Model AI: Bonsai 1.7B, opțional | 248.302.272 | 248.302.272 |
| Model vocal | nu există | 0 |
| Wikipedia în română, cu Wikidata | 1.188.364.288 | 1.188.364.288 |
| Wikipedia în engleză, articole esențiale | 48.041.984 | 48.041.984 |
| Dicționar | 38.051.840 | 38.051.840 |
| Liste și manifest | 6.553 | 841 |
| Istoric, favorite, statistici | - | 4 KB - 0,8 MB, crește cu folosirea |
| Cache | - | 0 după instalare; bucățile se șterg pe măsură ce sunt lipite |
| **Total** | **1.531.597.842** | **1.543.255.366** |
