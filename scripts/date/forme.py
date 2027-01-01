"""Cuvintele întregi din Wikipedia română, fără diacritice, cu frecvența lor: după ele se îndreaptă greșelile de tastare.
Utilizare: forme.py <pachet wikipedia.db> <iesire.txt> [câte=45000] [din câte pasaje unul=6] [câte perechi=90000] [dicționar.db]
Perechile („ce este”) spun ce cuvânt se potrivește lângă vecinul lui. Din cuvintele mai rare rămân doar cele care sunt și în dicționar."""
import collections, multiprocessing, re, sqlite3, sys, zlib
PLAT = str.maketrans("ăâîșțşţéèêáàäöóôüúíç", "aaisтsтeeeaaaooouuic".replace("т", "t")); CUV = re.compile(r"[a-z]{1,24}|\d+"); PROP = re.compile(r"[.,;:!?()\n\"„”]")
def text(b, d):
    for w in (-15, 15):
        try: z = zlib.decompressobj(w, zdict=d) if d else zlib.decompressobj(w); return (z.decompress(b) + z.flush()).decode("utf8")
        except (zlib.error, UnicodeDecodeError): pass
    return bytes(b).decode("utf8", "ignore")
def parte(x):
    cale, k, n, pas = x; c = sqlite3.connect(f"file:{cale}?mode=ro", uri=True); r = c.execute("SELECT val FROM dictionar").fetchone(); d = r[0] if r else None; f = collections.Counter(); g = collections.Counter()
    m = c.execute("SELECT max(id) FROM pasaj").fetchone()[0]
    for (b,) in c.execute("SELECT text FROM pasaj WHERE id>=? AND id<? AND id%?=0", (m * k // n, m * (k + 1) // n + (k == n - 1), pas)): 
        for s in PROP.split(text(b, d).lower().translate(PLAT)): v = ['#' if x[0].isdigit() else x for x in CUV.findall(s)]; f.update(v); g.update(zip(v, v[1:]))
    return f, collections.Counter({x: n for x, n in g.items() if n > 1})
if __name__ == "__main__":
    cale, iesire = sys.argv[1:3]; k = int(sys.argv[3]) if len(sys.argv) > 3 else 45000; pas = int(sys.argv[4]) if len(sys.argv) > 4 else 6; np = int(sys.argv[5]) if len(sys.argv) > 5 else 90000; f = collections.Counter(); g = collections.Counter()
    with multiprocessing.Pool(4) as p:
        for x, y in p.imap_unordered(parte, [(cale, i, 16, pas) for i in range(16)]): f.update(x); g.update(y)
    r = f.most_common(k); t = sum(f.values())   # „#” ține locul oricărui număr: „# luni”
    if len(sys.argv) > 6:
        d = {w for (x,) in sqlite3.connect(f"file:{sys.argv[6]}?mode=ro", uri=True).execute("SELECT titlu FROM document") for w in CUV.findall(x.lower().translate(PLAT))}
        r += [x for x in f.most_common(len(f))[k:] if x[0] in d and len(x[0]) > 3 and x[1] > 1]
    bune = {w for w, _ in r}; h = [(x, n) for x, n in g.most_common(np * 2) if x[0] in bune and x[1] in bune][:np]
    with open(iesire, "w") as o: o.write(f"{t}\n" + "\n".join(f"{w} {n}" for w, n in sorted(r)) + "\n" + "".join(f"{a} {b} {n}\n" for (a, b), n in sorted(h)))
    print(t, "cuvinte,", len(f), "forme; ultima păstrată are", r[-1][1])
