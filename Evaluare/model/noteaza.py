"""Notează răspunsurile modelelor. Utilizare: noteaza.py <folder cu model.NN.jsonl> [--arata model]

corect    = răspunsul conține toate cuvintele-cheie ale răspunsului din lecție
fidel     = niciun număr și cel mult 15% dintre cuvinte lipsesc din pasaj + întrebare (cuvinte de legătură excluse)
refuz     = la pasajele fără răspuns, modelul spune că nu știe
bun       = corect, fidel, fără repetiții, fără engleză
Verificarea e automată, deci aproximativă; un om trebuie să citească mostrele din RAPORT.md.
"""
import collections, glob, json, os, re, sys, importlib.util
sys.stdout.reconfigure(encoding="utf8")
src = open("Evaluare/model/set.py", encoding="utf8").read().split("def lectii")[0]; exec(src)
S = {x["id"]: x for x in map(json.loads, open("Evaluare/model/set.jsonl", encoding="utf8"))}
EN = re.compile(r"\b(the|is|of|and|answer|question|text)\b", re.I)
rez = collections.defaultdict(dict); cap = {}
for f in sorted(glob.glob(sys.argv[1] + "/*.jsonl")):
    m = os.path.basename(f).rsplit(".", 2)[0]
    for l in open(f, encoding="utf8"):
        try: x = json.loads(l)
        except ValueError: continue
        if "id" in x: rez[m][x["id"]] = x
        else: cap.setdefault(m, {}).update(x)
print("| Model | Întrebări | Corect | Fidel | Bun | Refuz fără răspuns | Repetiții | Engleză | Tokeni/s* | Memorie proprie |\n| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
note = {}
for m, r in rez.items():
    n = c = fi = b = rp = en = ref = ng = 0
    for i, x in r.items():
        s, t = S[i], x["raspuns"].strip(); t = re.sub(r"<think>.*?(</think>|$)", "", t, flags=re.S).strip() if "</think>" in t else t.replace("<think>", "")
        cuv = re.findall(r"[a-z0-9]+", plat(t)); k = radacini(t); baza = radacini(s["text"] + " " + s["intrebare"] + " " + s["titlu"])
        rep = len(cuv) > 20 and len(set(cuv)) / len(cuv) < .45; e = len(EN.findall(t)) >= 3
        if s["raspuns"] is None:
            ng += 1; ref += bool(re.search(r"nu (exista|se |este |contine|am |stiu|ofera|mentioneaza|specifica)|\bfara\b", plat(t))); continue
        n += 1; nou = k - baza
        ok = radacini(s["raspuns"]) <= k; f = not any(w.isdigit() for w in nou) and len(nou) <= max(1, .15 * len(k)) and bool(k)
        c += ok; fi += f; rp += rep; en += e; g = ok and f and not rep and not e; b += g; note[m, i] = (ok, f, g)
    if not n: continue
    v = sum(x["tr"] for x in r.values()) / max(1e-9, sum(x["sr"] for x in r.values()))
    print(f"| {m} | {n} | {100*c//n}% | {100*fi//n}% | **{100*b//n}%** | {ref}/{ng} | {100*rp//n}% | {100*en//n}% | {v:.0f} | {max(x['anon_kb'] for x in r.values())//1024} MB |")
if "--arata" in sys.argv:
    m = sys.argv[-1]
    for i in list(rez[m])[::7]: print(i, note.get((m, i)), S[i]["intrebare"], "=>", S[i]["raspuns"], "\n     ", rez[m][i]["raspuns"][:300].replace("\n", " / "))
