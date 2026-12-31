"""Construiește setul de evaluare a modelelor: întrebare + pasajul dat + răspunsul corect.

Întrebările vin din lecțiile originale (secțiunea Întrebări), iar pasajul este secțiunea din aceeași lecție care conține răspunsul.
Promptul este identic cu cel din aplicație (Asamblare.mesaj). 20 de întrebări primesc intenționat un pasaj fără răspuns.
Utilizare: python3 Evaluare/model/set.py > build/model.tsv   (și scrie Evaluare/model/set.jsonl)
"""
import glob, json, random, re, unicodedata
SISTEM = re.search(r'static let sistem = "(.*?)"\n', open("Packages/AsistentKit/Sources/AsistentCore/Raspuns.swift", encoding="utf8").read()).group(1)
def plat(s): return "".join(c for c in unicodedata.normalize("NFD", s.lower()) if not unicodedata.combining(c))
GOALE = set("a ai al ale am ar are au ca ce cel cea cei cu da de din doar e este fi in la le mai nu o pe pentru prin sa sau se si sunt un una unei unor unui mereu peste".split())
def radacini(s): return {w if w.isdigit() else w[:5] for w in re.findall(r"[a-z0-9]+", plat(s)) if w not in GOALE and (len(w) > 1 or w.isdigit())}
def lectii():
    for f in sorted(glob.glob("Continut/lectii/*/*.txt")):
        mat = tit = sec = None; S = {}; Q = []
        for l in open(f, encoding="utf8").read().split("\n") + ["# "]:
            if l.startswith("@materie "): mat = l[9:].strip()
            elif l.startswith("# "):
                if tit: yield mat, tit, S, Q
                tit, sec, S, Q = l[2:].strip(), None, {}, []
            elif l.startswith("## "): sec = l[3:].strip()
            elif l.startswith("@") or not sec: continue
            elif sec == "Întrebări":
                if l.startswith("? "): Q.append([l[2:], "", ""])
                elif l.startswith("+ "): Q[-1][1] = l[2:]
                elif l.startswith("= "): Q[-1][2] = l[2:]
            else: S[sec] = (S.get(sec, "") + "\n" + l).strip()
random.seed(7)
toate, texte = {}, {}
for mat, tit, S, Q in lectii():
    texte.setdefault(mat, []).append((tit, S.get("Pe scurt", "")))
    for q, r, e in Q:
        k = radacini(r)
        if not k or r.lower() in ("da", "nu", "adevărat", "fals") or len(r) > 90: continue
        for s in ("Pe scurt", "Definiții", "Cronologie", "Greșeli frecvente", "Formule"):
            t = S.get(s, "")
            if t and k <= radacini(t) and len(k - radacini(q)) >= 1:
                toate.setdefault(mat, []).append(dict(materie=mat, titlu=tit, intrebare=q, raspuns=r, text=t[:1000])); break
o = []
for mat, l in sorted(toate.items()):
    random.shuffle(l); o += l[:19 if mat != "Logică" else 16]
for i, x in enumerate(o): x["id"] = f"m{i+1:03}"
gol = []
for i in range(20):
    x = random.choice(o); alt = random.choice([t for m, l in texte.items() if m != x["materie"] for t in l])
    gol.append(dict(id=f"g{i+1:02}", materie=x["materie"], titlu=alt[0], intrebare=x["intrebare"], raspuns=None, text=alt[1][:1000]))
with open("Evaluare/model/set.jsonl", "w", encoding="utf8") as f:
    for x in o + gol: f.write(json.dumps(x, ensure_ascii=False) + "\n")
esc = lambda s: s.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", " ")
for x in o + gol:
    print(x["id"], esc(SISTEM), esc(f"Text:\n{x['titlu']}: {x['text']}\n\nÎntrebare: {x['intrebare']}\nRăspunde pe scurt la întrebare, folosind doar textul."), sep="\t")
