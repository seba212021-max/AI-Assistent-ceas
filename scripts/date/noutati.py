"""Pachetul mic cu diferențe: articolele Wikipedia schimbate de la baza publicată, din fișierele zilnice „adds/changes”.

Utilizare: noutati.py <folder cu rowiki-AAAALLZZ-pages-meta-hist-incr.xml.bz2> <iesire.jsonl> <lista.json> [--vechi anterior.jsonl.gz] [--maxim 3000] [--wikidata wikidata.json.gz]
- se ia ultima revizie care a rezistat cel puțin 24 de ore, ca vandalismele să fi fost deja reparate;
- nu se iau paginile atinse doar de roboți, redirecționările și dezambiguizările;
- se resping textele prea scurte, cele care au pierdut dintr-odată mult text și cele cu semne de vandalism;
- pachetul e cumulativ: articolele din cel anterior rămân, dacă nu au o versiune mai nouă.
Se oprește cu eroare dacă rezultatul pare greșit; atunci nu se publică nimic, iar ceasul păstrează versiunea veche.
"""
import bz2, datetime, glob, gzip, json, multiprocessing as mp, os, re, sys, urllib.parse, xml.etree.ElementTree as ET
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import wiki
from wiki import lucreaza
RAU = re.compile(r"(.)\1{7,}|\b(?:pula|pizda|muie|fraier|prostule|hahaha|asdf\w*|lol)\b", re.I)
ora = lambda s: datetime.datetime.fromisoformat(s.replace("Z", "+00:00"))

def pagini(cale):
    """Paginile din spațiul principal, cu toate reviziile din ziua respectivă: (id, titlu, [(timp, autor, octeți, text)])"""
    ctx = ET.iterparse(bz2.open(cale, "rb"), events=("start", "end")); _, rad = next(ctx); p = rad.tag[:rad.tag.index("}") + 1]
    for ev, el in ctx:
        if ev != "end" or el.tag != p + "page": continue
        if el.findtext(p + "ns") == "0" and el.find(p + "redirect") is None:
            rev = []
            for r in el.iter(p + "revision"):
                t = r.find(p + "text")
                if t is not None and t.text: rev.append((r.findtext(p + "timestamp"), r.findtext(f"{p}contributor/{p}username") or "", int(t.get("bytes") or len(t.text.encode())), t.text))
            yield el.findtext(p + "id"), el.findtext(p + "title"), rev
        el.clear(); rad.clear()

def main():
    a = sys.argv[1:]; opt = {}
    while len(a) > 3: v = a.pop(); opt[a.pop()] = v
    fis = sorted(glob.glob(os.path.join(a[0], "rowiki-*-incr.xml.bz2")))
    if not fis: sys.exit("niciun fișier zilnic")
    toate, titluri = {}, {}
    for f in fis:
        for i, t, rev in pagini(f): titluri[i] = t; toate.setdefault(i, []).extend(rev)
    limita = max(ora(r[0]) for v in toate.values() for r in v) - datetime.timedelta(hours=24)
    alese, respinse = [], {"doar roboți": 0, "prea noi": 0, "text pierdut": 0}
    for i, rev in toate.items():
        rev.sort(); om = [r for r in rev if not re.search(r"bot\b", r[1], re.I)]; coapte = [r for r in rev if ora(r[0]) <= limita]
        if not om: respinse["doar roboți"] += 1; continue
        if not coapte: respinse["prea noi"] += 1; continue
        r = coapte[-1]
        if r[2] < 0.6 * max(x[2] for x in rev): respinse["text pierdut"] += 1; continue
        if re.match(r"\s*#\s*redirec", r[3], re.I): continue
        alese.append((i, r, len(om), r[2] - rev[0][2]))
    if os.path.exists(opt.get("--wikidata", "")): wiki.WD.update(json.load(gzip.open(opt["--wikidata"], "rt", encoding="utf8")))   # datele biografice și etichetele, ca în bază
    docs, scurte, urate = [], 0, 0
    with mp.Pool() as pool:
        for (i, r, n, plus), (_, t, s, dez) in zip(alese, pool.imap(lucreaza, [(titluri[i], i, r[3], "ro") for i, r, *_ in alese], chunksize=32)):
            lung = sum(len(x["text"]) for x in s or [])
            if dez or lung < 400: scurte += 1; continue
            if RAU.search(" ".join(x["text"] for x in s)) or RAU.search(t): urate += 1; continue
            docs.append({"cheie": f"wiki-ro/{i}", "titlu": t, "tip": "articol", "materie": "Cultură generală", "clasa": "", "capitol": t[:1].upper(), "ordine": 0,
                "url": "https://ro.wikipedia.org/wiki/" + urllib.parse.quote(t.replace(" ", "_"), safe="/():,'"), "data": r[0][:10], "cuvinte": "", "sectiuni": s, "intrebari": [],
                "sursa": {"nume": "Wikipedia în română", "licenta": "CC BY-SA 4.0", "url": "https://ro.wikipedia.org", "data": r[0][:10]}, "_n": (min(lung, 30000) / 10000 + min(n, 10) / 3, plus)})
    noi = {d["cheie"] for d in docs}; vechi = []
    if "--vechi" in opt and os.path.exists(opt["--vechi"]):
        vechi = [d for d in map(json.loads, gzip.open(opt["--vechi"], "rt", encoding="utf8")) if d["cheie"] not in noi]
    docs.sort(key=lambda d: -d["_n"][0]); docs = docs[:int(opt.get("--maxim", 3000))]
    lista = [{"titlu": d["titlu"], "materie": d["materie"], "data": d["data"]} for d in sorted(docs, key=lambda d: -d["_n"][1])[:20]]
    if len(docs) < 40: sys.exit(f"doar {len(docs)} articole bune: ceva nu e în regulă cu sursa")
    if len({d["cheie"] for d in docs}) != len(docs) or any(not d["titlu"] or not d["sectiuni"] for d in docs): sys.exit("date nevalide")
    for d in docs: del d["_n"]
    docs += sorted(vechi, key=lambda d: d["data"], reverse=True)[:max(0, 6000 - len(docs))]
    with open(a[1], "w", encoding="utf8") as o:
        for d in docs: o.write(json.dumps(d, ensure_ascii=False) + "\n")
    json.dump(lista, open(a[2], "w", encoding="utf8"), ensure_ascii=False)
    print(len(fis), "zile;", len(toate), "pagini atinse;", len(docs), "articole în pachet, din care", len(docs) - min(len(docs), len(noi)), "de dinainte; respinse:", respinse, "scurte", scurte, "vandalism", urate)
if __name__ == "__main__": main()
