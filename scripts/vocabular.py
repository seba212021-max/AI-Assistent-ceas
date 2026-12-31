"""Adaugă la @cuvinte termenii din fișierul „început de titlu|cuvinte” (o singură dată fiecare). Utilizare: vocabular.py <fisier>"""
import glob, sys, unicodedata
plat = lambda s: "".join(c for c in unicodedata.normalize("NFD", s.lower()) if not unicodedata.combining(c)).strip()
V = [l.rstrip("\n").split("|", 1) for l in open(sys.argv[1], encoding="utf8") if "|" in l]; folosite = set()
for f in sorted(glob.glob("Continut/lectii/**/*.txt", recursive=True)):
    l = open(f, encoding="utf8").read().split("\n"); cheie = None
    for i, x in enumerate(l):
        if x.startswith("# "): cheie = max((k for k, _ in V if x[2:].startswith(k)), key=len, default=None); print("fără vocabular:", x) if cheie is None else folosite.add(cheie)
        elif x.startswith("@cuvinte ") and cheie:
            are = [w.strip() for w in x[9:].split(",")]; vaz = {plat(w) for w in are}
            for w in next(b for k, b in V if k == cheie).split(","):
                if plat(w) not in vaz: vaz.add(plat(w)); are.append(w.strip())
            l[i] = "@cuvinte " + ", ".join(are); cheie = None
    open(f, "w", encoding="utf8").write("\n".join(l))
print("nefolosite:", [k for k, _ in V if k not in folosite])
