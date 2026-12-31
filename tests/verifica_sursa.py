"""Ia pasaje la întâmplare din pachetul Wikipedia și le compară cu textul articolului de pe Wikipedia.

verifica_sursa.py <wiki-ro.db> [câte] [sămânța]
Un pasaj e „la fel” dacă aproape toate grupurile lui de 4 cuvinte la rând există și în textul brut al articolului. Restul se listează și se citesc de om:
diferența poate fi o greșeală de extragere, dar și o editare făcută pe Wikipedia după data pachetului.
"""
import json, random, re, sqlite3, sys, time, urllib.error, urllib.parse, urllib.request, zlib
c = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True); n = int(sys.argv[2]) if len(sys.argv) > 2 else 100; random.seed(sys.argv[3] if len(sys.argv) > 3 else "1")
mx = c.execute("select max(id) from pasaj").fetchone()[0]; UA = {"User-Agent": "asistent-offline-build/1.0"}
def desface(b):
    if isinstance(b, str): return b
    for w in (-15, 15):
        try: return zlib.decompress(b, w).decode()
        except zlib.error: pass
    d = c.execute("select val from meta where cheie='dict'").fetchone(); return ""
def cuv(t): return re.findall(r"\w+", t.lower().replace("ş", "ș").replace("ţ", "ț"))
def curat(t):
    t = re.sub(r"<ref[^>/]*/>|<ref.*?</ref>|<!--.*?-->", " ", t, flags=re.S); t = re.sub(r"\[\[(?:[^|\]]*\|)?([^\]]*)\]\]", r"\1", t); t = re.sub(r"\[https?:\S+ ([^\]]*)\]", r"\1", t)
    return re.sub(r"'''?|<[^>]+>|&nbsp;", " ", t).replace("|", " ")
def dictionar():
    for q in ("select val from meta where cheie='dictionar'", "select text from dictionar", "select * from dictionar limit 1"):
        try:
            r = c.execute(q).fetchone()
            if r: return [x for x in r if isinstance(x, bytes)]
        except sqlite3.Error: pass
    return []
D = dictionar()
def text(b):
    for w in (-15, 15):
        for d in D + [None]:
            try: z = zlib.decompressobj(w, zdict=d) if d else zlib.decompressobj(w); return (z.decompress(b) + z.flush()).decode()
            except (zlib.error, UnicodeDecodeError): pass
    raise SystemExit("nu pot citi pasajul")
bune = rele = lipsa = 0; lista = []
while bune + rele + lipsa < n:
    r = c.execute("select p.titlu, p.text, d.titlu, d.url from pasaj p join document d on d.id=p.doc where p.id=?", (random.randint(1, mx),)).fetchone()
    if not r or r[0] == "Date principale": continue
    t = text(r[1]) if isinstance(r[1], bytes) else r[1]
    if len(t) < 120: continue
    try:
      for k in range(4):
        try: brut = urllib.request.urlopen(urllib.request.Request(r[3] + ("&" if "?" in r[3] else "?") + "action=raw", headers=UA), timeout=30).read().decode(); break
        except urllib.error.HTTPError as e:
            if e.code != 429 or k == 3: raise
            time.sleep(30 * (k + 1))   # Wikipedia cere pauză
    except Exception as e: lipsa += 1; lista.append((-1, r[2], str(e), "")); continue
    a = cuv(t); s = " " + " ".join(cuv(curat(brut))) + " "; g = [a[i:i + 4] for i in range(0, max(1, len(a) - 3))]
    p = sum(" " + " ".join(x) + " " in s for x in g) / len(g)
    if p >= .85: bune += 1
    else: rele += 1; lista.append((round(p, 2), r[2], r[0], t.replace("\n", " | ")[:500]))
    time.sleep(1.5)
print(f"la fel: {bune}  de citit: {rele}  articol negăsit: {lipsa}  din {n}")
for x in sorted(lista, key=str): print(x)
