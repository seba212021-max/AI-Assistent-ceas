# Experiment: dictare în română fără internet

31 decembrie 2026, whisper.cpp `v1.9.6`, pe Linux x86. **Rezultat: nu trece testele, deci nu este în aplicație.**

Înregistrări reale în română din [FLEURS](https://huggingface.co/datasets/google/fleurs) (Google, CC BY 4.0), propoziții de cel mult 18 cuvinte. Diacriticele și punctuația nu contează la notare.

| Model | Fișier | Înregistrări | Cuvinte greșite | Memorie maximă | Timp pe secundă de audio |
| --- | ---: | ---: | ---: | ---: | ---: |
| whisper tiny, Q5_1 | 32 MB | 40 | 78% | 108 MB | 0,12 s |
| whisper base, Q5_1 | 60 MB | 40 | 66% | 156 MB | 0,28 s |
| whisper small, Q5_1 | 190 MB | 12 | 31% | 352 MB | 0,57 s, pe 2 fire |

Exemplu: „Fusese programat să fie tăiat marți, dar a fost salvat de o decizie judecătorească de urgență.”

- tiny: „Si se programul assă fie teamat, ta rafos sală de 16 de cadurască de urcenta.”
- base: „Voste se programa să fie te-a mart, dar a fost salvat de decisi, de cădura, ați cădevul cență.”
- small: „Fusă se programoase fietea Marț, dar a fost salvat de decizie judecăturaia scă de urgența.”

Modelele care încap pe ceas nu înțeleg româna. Cel mai bun dintre ele cere mai multă memorie decât limita de circa 314 MB și tot greșește o treime din cuvinte. Nu am găsit pe Hugging Face o variantă tiny sau base antrenată pentru română.

De încercat altădată: [racai/wav2vec2-base-100k-voxpopuli-romanian](https://huggingface.co/racai/wav2vec2-base-100k-voxpopuli-romanian) (MIT, antrenat pentru română). Nu l-am măsurat; ar cere alt motor de rulare decât cel din aplicație.

Până atunci rămân tastatura, care merge offline, și dictarea sistemului, care cere internet în română.

Fișierul `masoara.py` repetă măsurarea.
