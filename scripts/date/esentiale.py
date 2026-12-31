"""Extrage din dumpul Wikipedia în engleză doar articolele esențiale (lista „Vital articles”, nivelul 3), fără să descarce tot dumpul.

Dumpul „multistream” e format din bucăți bz2 independente, iar indexul spune în ce bucată e fiecare titlu; se cer doar bucățile necesare.
Utilizare: python3 -I esentiale.py <index.txt.bz2> <iesire.xml.bz2> <AAAALLZZ> [--maxim N] [--fire N]
Rezultatul se dă apoi lui wiki.py, cu limba „en”.
"""
import bisect, bz2, concurrent.futures as cf, html, re, sys, time, urllib.request

LISTA = ("Wikipedia:Vital articles/Level/3", "Wikipedia:Vital articles/Level 3", "Wikipedia:Vital articles")
PAGINA = re.compile(r"  <page>.*?</page>\n?", re.S)
TITLU, TEXT, REDIR = re.compile(r"<title>(.*?)</title>"), re.compile(r"<text[^>]*>(.*?)</text>", re.S), re.compile(r'<redirect title="(.*?)"')
LEGATURA = re.compile(r"\[\[([^\[\]|#]+)(?:#[^\[\]|]*)?(?:\|[^\[\]]*)?\]\]")

ALTELE = re.compile(r"^:?(?:Wikipedia|User|Template|File|Image|Category|Portal|Module|Draft|Help|MediaWiki|Special|Talk|WP|TimedText)(?: talk)?:", re.I)

def argument(n, implicit): return int(sys.argv[sys.argv.index(n) + 1]) if n in sys.argv else implicit

def titluri_din(text):
    """Titlurile din listă, în ordine: legăturile simple și cele din șabloane de forma {{icon|FA}} [[Titlu]]."""
    vazute, r = set(), []
    for m in LEGATURA.finditer(html.unescape(text)):
        t = m.group(1).strip().replace("_", " ")
        if not t or t.startswith("/") or ALTELE.match(t): continue
        t = t[0].upper() + t[1:]
        if t not in vazute: vazute.add(t); r.append(t)
    return r

class Dump:
    def __init__(self, index, data):
        self.url = f"https://dumps.wikimedia.org/enwiki/{data}/enwiki-{data}-pages-articles-multistream.xml.bz2"
        self.unde, self.starturi = {}, []
        with bz2.open(index, "rt", encoding="utf8") as f:
            for l in f:
                o, _, t = l.rstrip("\n").split(":", 2); o = int(o)
                if not self.starturi or self.starturi[-1] != o: self.starturi.append(o)
                if t in LISTA or not ALTELE.match(t): self.unde[html.unescape(t)] = o
        self.pagini = {}
    def bucata(self, o):
        i = bisect.bisect_right(self.starturi, o)
        capat = str(self.starturi[i] - 1) if i < len(self.starturi) else ""
        for incercare in range(5):
            try:
                c = urllib.request.Request(self.url, headers={"Range": f"bytes={o}-{capat}", "User-Agent": "asistent-offline-build/1.0"})
                with urllib.request.urlopen(c, timeout=120) as r:
                    if r.status != 206: raise OSError(f"serverul nu acceptă cereri parțiale ({r.status})")
                    return bz2.BZ2Decompressor().decompress(r.read()).decode("utf8")
            except OSError as e:
                if incercare == 4: raise
                time.sleep(2 ** incercare * 2)
    def adu(self, titluri, fire):
        vreau = {t for t in titluri if t in self.unde and t not in self.pagini}
        with cf.ThreadPoolExecutor(fire) as ex:
            for x in ex.map(self.bucata, sorted({self.unde[t] for t in vreau})):
                for p in PAGINA.findall(x):
                    t = html.unescape(TITLU.search(p).group(1))
                    if t in vreau: self.pagini[t] = p

def main():
    index, iesire, data = sys.argv[1:4]; fire = argument("--fire", 2)   # Wikimedia cere puține conexiuni deodată
    d = Dump(index, data)
    lista = next((t for t in LISTA if t in d.unde), None)
    if not lista: sys.exit("Lista de articole esențiale nu e în dump.")
    d.adu([lista], 1); r = REDIR.search(d.pagini[lista])
    if r: lista = html.unescape(r.group(1)); d.adu([lista], 1)
    titluri = titluri_din(TEXT.search(d.pagini.pop(lista)).group(1))[:argument("--maxim", 10 ** 9)]
    print(f"listă: „{lista}”, {len(titluri)} titluri", file=sys.stderr)
    d.adu(titluri, fire)
    # un titlu din listă poate fi o redirecționare: se ia articolul spre care duce, iar numele vechi rămâne cuvânt de căutare
    d.adu([html.unescape(m.group(1)) for t in titluri if t in d.pagini and (m := REDIR.search(d.pagini[t]))], fire)
    pagini = [p for p in d.pagini.values()]
    articole = sum(not REDIR.search(p) for p in pagini)
    lipsa = [t for t in titluri if t not in d.pagini]
    if lipsa: print("negăsite:", ", ".join(lipsa[:20]), file=sys.stderr)
    if len(lipsa) > .05 * len(titluri): sys.exit("Lipsesc prea multe articole.")
    with bz2.open(iesire, "wt", encoding="utf8") as f:
        f.write('<mediawiki xmlns="http://www.mediawiki.org/xml/export-0.11/" xml:lang="en">\n' + "".join(pagini) + "</mediawiki>\n")
    print(f"{articole} articole", file=sys.stderr)

if __name__ == "__main__": main()
