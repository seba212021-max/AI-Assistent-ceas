"""Leagă articolele din Wikipedia în română de faptele din Wikidata (CC0): date biografice, autori, etichete pentru codurile Q rămase în texte.

Utilizare: python3 -I wikidata.py --pagini <page_props.sql.gz> > pagini.tsv
           python3 -I wikidata.py <fapte.tsv> <pagini.tsv> <coduri.txt> <iesire.json>
fapte.tsv: Q<TAB>proprietate<TAB>valoare, din „latest-truthy.nt.bz2”; pagini.tsv: id-ul paginii<TAB>Q, din „page_props”; coduri.txt: codurile Q care apar în textele articolelor.
Ieșirea o citește wiki.py cu --wikidata.
"""
import collections, gzip, json, re, sys

LUNI = "ianuarie februarie martie aprilie mai iunie iulie august septembrie octombrie noiembrie decembrie".split()

def data(v):
    """Datele „truthy” nu mai spun cât sunt de exacte: 1 ianuarie înseamnă de obicei doar anul, ziua 1 înseamnă de obicei doar luna."""
    m = re.match(r'"([+-]?)(\d{4,})-(\d\d)-(\d\d)T', v)
    if not m: return ""
    an, luna, zi = int(m[2]), int(m[3]), int(m[4])
    if m[1] == "-": return f"{an + 1} î.Hr."
    if not an: return "1 î.Hr."
    if an < 1583 or luna == 0 or (luna, zi) == (1, 1): return "" if an % 100 == 0 else (f"c. {an}" if an < 1583 and an % 10 == 0 else str(an))
    return (f"{zi} " if zi > 1 else "") + f"{LUNI[luna - 1]} {an}"

def eticheta(v):   # „"Pașcani"@ro .”
    m = re.match(r'"((?:[^"\\]|\\.)*)"@', v)
    if not m: return ""
    s = m[1]
    if "\\" in s: s = re.sub(r"\\u([0-9A-Fa-f]{4})|\\U([0-9A-Fa-f]{8})", lambda k: chr(int(k[1] or k[2], 16)), s).replace('\\"', '"').replace("\\\\", "\\")
    return s.replace("ş", "ș").replace("ţ", "ț").replace("Ş", "Ș").replace("Ţ", "Ț")

NUME = {"P571": "Fondat", "P577": "Data apariției", "P57": "Regizor", "P50": "Autor", "P86": "Compozitor", "P170": "Creat de", "P61": "Descoperitor sau inventator", "P36": "Capitala", "P2044": "Altitudine (m)"}

def leaga(fapte, pagini):
    ro, en, f = {}, {}, collections.defaultdict(lambda: collections.defaultdict(list))
    for l in fapte:
        z = l.rstrip("\n").split("\t", 2)
        if len(z) != 3: continue
        q, p, v = int(z[0]), z[1], z[2]
        if p == "Lro": ro[q] = eticheta(v)
        elif p == "Len": en[q] = eticheta(v)
        elif len(f[q][p]) < 6 and v not in f[q][p]: f[q][p].append(v)
    def nume(v):
        m = re.search(r"/entity/Q(\d+)>", v); return ro.get(int(m[1]), "") if m else ""
    def unul(z, cum):   # două valori diferite: nu alegem noi
        r = {cum(v) for v in z} - {""}; return r.pop() if len(r) == 1 else ""
    om, date = {}, {}
    for l in pagini:
        idp, q = l.split("\t"); q = int(q); x = f.get(q)
        if not x: continue
        n, ln, d, ld = unul(x["P569"], data), unul(x["P19"], nume), unul(x["P570"], data), unul(x["P20"], nume)
        if n or d:
            om[idp] = [n, ln, d, ld]
        r = {k: v for k, v in (("Data nașterii", n), ("Locul nașterii", ln), ("Data decesului", d), ("Locul decesului", ld)) if v}
        if not n and not d:
            for p, k in NUME.items():
                if p not in x: continue
                if p in ("P571", "P577"): v = min((data(y) for y in x[p]), key=len, default="") if len(x[p]) == 1 else ""
                elif p == "P2044": v = unul(x[p], lambda y: (m := re.match(r'"\+?(-?\d+)(?:\.\d+)?"', y)) and m[1] or "")
                else: v = ", ".join(y for y in map(nume, x[p]) if y) if len(x[p]) <= 3 and all(map(nume, x[p])) else ""
                if v: r[k] = v
        if r: date[idp] = r
    return om, date, ro, en

if __name__ == "__main__":
    if sys.argv[1] == "--pagini":   # din „page_props.sql.gz”: id-ul paginii și codul Q
        for l in gzip.open(sys.argv[2], "rt", encoding="utf8", errors="replace"):
            for p, q in re.findall(r"\((\d+), *'wikibase_item', *'Q(\d+)'", l): print(p, q, sep="\t")
        sys.exit()
    fapte, pagini, coduri, ies = sys.argv[1:]
    om, date, ro, en = leaga(open(fapte, encoding="utf8"), open(pagini, encoding="utf8"))
    cod = {str(q): ro.get(q) or en.get(q) for q in map(int, open(coduri)) if ro.get(q) or en.get(q)}
    json.dump({"om": om, "date": date, "cod": cod}, open(ies, "w", encoding="utf8"), ensure_ascii=False)
    print(len(om), "biografii;", len(date), "articole cu fapte;", len(cod), "etichete")
