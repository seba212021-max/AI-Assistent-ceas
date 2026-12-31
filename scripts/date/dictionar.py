"""Transformă dumpul Wikționarului în română în JSONL pentru `asistent-tool pachet`: înțelesuri, plural, sinonime, antonime și traduceri pentru cuvintele românești.

Utilizare: python3 -I dictionar.py <rowiktionary-pages-articles.xml.bz2> <iesire.jsonl> <data dump AAAA-LL-ZZ>
"""
import json, os, re, sys, urllib.parse
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wiki import pagini, COMENT, REF, INTERN, legatura
FEL = {"substantiv": "substantiv", "verb": "verb", "adjectiv": "adjectiv", "adverb": "adverb", "pronume": "pronume", "prepoziție": "prepoziție", "conjuncție": "conjuncție", "interjecție": "interjecție", "numeral": "numeral",
       "articol": "articol", "locuțiune": "locuțiune", "expresie": "expresie", "cuvânt compus": "cuvânt compus", "nume propriu": "nume propriu", "abreviere": "abreviere", "prefix": "prefix", "sufix": "sufix"}
GEN = {"m": "masculin", "f": "feminin", "n": "neutru"}
LIMBI = {"eng": "engleză", "fra": "franceză", "deu": "germană", "spa": "spaniolă", "ita": "italiană", "lat": "latină"}

def curat(l):
    l = re.sub(r"\{\{(?:(?:m|f|n|p)\}\}/?)", "", l) if l.startswith("|") else l
    l = re.sub(r"\{\{trad\|[^|{}]*\|([^|{}]*)[^{}]*\}\}", r"\1", l)
    for _ in range(3): l = INTERN.sub(legatura, l)
    l = re.sub(r"\{\{(?:n|expl|context|registru)\|([^{}|]*)[^{}]*\}\}", r"(\1)", l)
    l = re.sub(r"\{\{[^{}]*\}\}", "", l); l = re.sub(r"'{2,}", "", l); l = re.sub(r"<[^>]+>", "", l)
    return re.sub(r"\s+", " ", l.replace("ş", "ș").replace("ţ", "ț").replace("&nbsp;", " ")).strip(" ;,")

def cuvant(text):
    m = re.search(r"==\s*\{\{limba\|ron\}\}\s*==(.*?)(?=\n==\s*\{\{(?:limba|cuv)|\Z)", REF.sub("", COMENT.sub("", text)), re.S)
    if not m: return None
    intelesuri, extra, fel, sect, sab, n = [], {"sin": [], "ant": [], "trans": {}}, "", "", None, 0
    for l in m[1].split("\n"):
        l = l.strip()
        if h := re.fullmatch(r"\{\{-([^{}|]+?)-(?:\|[^{}]*)?\}\}.*", l):
            sect = h[1].strip(); sab = None
            if sect in FEL: fel = FEL[sect]; intelesuri.append([fel, {}, []])
            continue
        if re.match(r"\{\{(?:substantiv|verb|adjectiv)-ron", l): sab = {}; continue
        if sab is not None and l.startswith("|"):
            k, _, v = l[1:].partition("="); g = re.findall(r"\{\{([mfn])\}\}", v); sab[k.strip()] = "/".join(GEN[x] for x in g) if k.strip() == "gen" else curat(v); continue
        if sab is not None and l.startswith("}}"):
            if intelesuri: intelesuri[-1][1] = sab
            sab = None; continue
        if sect in FEL and re.match(r"#+\s*[^#:*\s]", l) and intelesuri:
            d = curat(re.sub(r"^#+\s*", "", l))
            if len(d) > 2: intelesuri[-1][2].append(d)
        elif sect in ("sin", "ant") and l and not l.startswith("{{"):
            d = curat(re.sub(r"^[*#:]+\s*", "", l))
            if d: extra[sect].append(d)
        elif sect == "trans" and (t := re.match(r"\*\s*\{\{(\w+)\}\}\s*:\s*(.+)", l)) and t[1] in LIMBI:
            d = curat(t[2])
            if d and t[1] not in extra["trans"]: extra["trans"][t[1]] = ", ".join(dict.fromkeys(x.strip() for x in d.split(",")[:3]))
    s = []
    for fel, f, d in intelesuri:
        if not d: continue
        cap = [fel + (" " + f["gen"] if f.get("gen") else "")]
        if fel == "substantiv" and f.get("nom-pl"): cap.append("plural: " + f["nom-pl"])
        if fel == "adjectiv" and f.get("f-sg"): cap.append("feminin: " + f["f-sg"] + (", plural: " + ", ".join(x for x in (f.get("m-pl"), f.get("f-pl")) if x) if f.get("m-pl") or f.get("f-pl") else ""))
        if fel == "verb" and f.get("ind"): cap.append("eu " + f["ind"] + (", să " + f["conj"] if f.get("conj") else "") + (", am " + f["part"] if f.get("part") else ""))
        s.append("; ".join(cap) + ".\n" + "\n".join(f"{i}. {x}" for i, x in enumerate(d[:8], 1)))
    if not s: return None
    r = [{"titlu": "", "text": "\n".join(s[:4])}]
    for k, t in (("sin", "Sinonime"), ("ant", "Antonime")):
        if extra[k]: r.append({"titlu": t, "text": "; ".join(extra[k][:6])})
    if extra["trans"]: r.append({"titlu": "Traduceri", "text": "\n".join(f"{LIMBI[k]}: {v}" for k, v in sorted(extra["trans"].items(), key=lambda x: list(LIMBI).index(x[0])))})
    return r

if __name__ == "__main__":
    cale, ies, data = sys.argv[1:]; n = {"cuvinte": 0, "Sinonime": 0, "Antonime": 0, "Traduceri": 0}
    with open(ies, "w", encoding="utf8") as o:
        for titlu, ns, idp, red, text in pagini(cale):
            if ns != "0" or red or not (s := cuvant(text)): continue
            n["cuvinte"] += 1
            for x in s[1:]: n[x["titlu"]] += 1
            o.write(json.dumps({"cheie": "dex/" + titlu.replace("ş", "ș").replace("ţ", "ț"), "titlu": titlu.replace("ş", "ș").replace("ţ", "ț"), "tip": "articol", "materie": "Dicționar", "clasa": "", "capitol": titlu[:1].upper(), "ordine": 0,
                "url": "https://ro.wiktionary.org/wiki/" + urllib.parse.quote(titlu.replace(" ", "_")), "data": data, "cuvinte": "", "sectiuni": s, "intrebari": [],
                "sursa": {"nume": "Wikționar în română", "licenta": "CC BY-SA 4.0", "url": "https://ro.wiktionary.org", "data": data}}, ensure_ascii=False) + "\n")
    print(n)
