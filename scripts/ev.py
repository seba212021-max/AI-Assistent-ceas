"""Transformă Evaluare/intrebari/*.txt (întrebare = titlu | alt titlu) în TSV pentru `asistent-tool evalueaza`."""
import glob, os, sys
for f in sorted(glob.glob("Evaluare/intrebari/*.txt")):
    fel = os.path.basename(f)[:-4]
    for i, l in enumerate(open(f, encoding="utf8")):
        l = l.strip()
        if not l or l[0] == "#": continue
        if fel == "fara-raspuns": q, t = l, "-"
        elif fel == "calcule": q, t = l.rsplit(" => ", 1); t = "=" + t
        else: q, t = [x.strip() for x in l.rsplit(" = ", 1)]
        print(f"{fel}-{i+1}", fel, q, t, sep="\t")
