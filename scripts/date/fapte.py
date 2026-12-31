"""Alege fapte scurte și interesante din articolele extrase de wiki.py. Fiecare păstrează titlul, adresa și licența articolului.
Utilizare: python3 -I fapte.py <ro.jsonl> <iesire.jsonl> [câte=6000]"""
import collections, hashlib, json, re, sys
CEL = re.compile(r"\b(cel mai|cea mai|cei mai|cele mai|singurul|singura|primul|prima|cel mai mult|recordul)\b", re.I)
LOC = re.compile(r"\b(din lume|din toate timpurile|din Europa|din România|de pe Pământ|din sistemul solar|din Sistemul Solar|din istorie|din univers|vreodată|la nivel mondial|din istoria|mondial[ăe]?|de pe planetă|din America de Sud|din Asia|din Africa)\b")
ALT = re.compile(r"\b(?:pot|poate) (?:atinge|ajunge|trăi|cântări|supraviețui|sări|alerga|rezista|zbura|înota|mânca|parcurge|crește)\b.*\d|\bde (?:aproximativ |circa |peste )?\d[\d.,]* (?:de )?ori mai\b|\b(?:numele|cuvântul|termenul|denumirea)\b.{0,60}\b(?:provine|vine|derivă|înseamnă)\b|\bsinguru?l?a? (?:animal|mamifer|pasăre|planetă|metal|element|țară|stat|oraș|continent|insect|pește|reptil|plant|număr|mare|râu|fluviu)|\ba fost (?:inventat|descoperit)ă? (?:de|în)\b", re.I)
RAU = re.compile(r"\b(sindica|cotidian|ziar|site|articole|lei|venituri|clasament|Metacritic|PIB|hotel|expedi|joc|compani|firm[ăae]|S\.?R\.?L|S\.A\.|producător|bancă|bursă|cifr[ăa] de afaceri|afaceri|corup|televiziune|radio|TV|festival|club|echip|jucător|cântăre|melodi|trup[ăa]|formați|telenovel|serial|film|manga|anime|personaj|comun[ăa]|satul?|localita|aceast[ăa]|acest|acestui|acestei|acestor|respectiv|de asemenea|astfel|potrivit|conform|specialiști|se spune|dictat|execut|omorâ|crim[ăe]|decedat|sezon|episod|single|album|fotbal|campionat|meci|clubul|liga|turneu|gol(?:uri)?|YouTube|Billboard|recenzi|critici|consider(?:at|ată)|probabil|unii|posibil|se pare|se crede|astăzi|recent|în prezent|actual|acum|momentan|urmează|va fi|viol|ucis|genocid|sex|porn|suicid|sinucid|partid|alegeri|războ|nazi|masacr|atentat|WWE|UFC|bax|tenis)", re.I)
INC = re.compile(r"^(El|Ea|Ei|Ele|Acest|Aceast|Aceșt|Aceste|Acesta|Aceasta|De asemenea|Totuși|Astfel|Însă|Dar|Și|Iar|Deși|Apoi|Ulterior|Cu toate|Conform|Potrivit|În plus|Printre|Unul|Una|Tot|Aici|Acolo|Atunci|•|–|-|„)")
plat = lambda s: s.lower().translate(str.maketrans("ăâîșțşţ", "aaistst"))
def prop(t): return re.split(r"(?<=[a-zăâîșț0-9\)”][.!?])\s+(?=[A-ZĂÂÎȘȚ])", t)
lung0 = lambda d: sum(len(s["text"]) for s in d["sectiuni"])
def main():
    cate = int(sys.argv[3]) if len(sys.argv) > 3 else 6000; r = []; vaz = set()
    for l in open(sys.argv[1], encoding="utf8"):
        d = json.loads(l); t = d["titlu"]
        if d["ordine"] or t[:1].isdigit() or re.search(r"\(|list[ăa]|sezon|album|film|clasament", t, re.I): continue
        if re.search(r"\bn\. \d|născut", d["sectiuni"][0]["text"][:160]) or lung0(d) < 900: continue
        cap = [w for w in re.findall(r"\w+", plat(t)) if len(w) > 3]
        lung = sum(len(s["text"]) for s in d["sectiuni"]); pe = 0
        for i, s in enumerate(d["sectiuni"][:12]):
            for p in s["text"].split("\n"):
                for q in prop(p):
                    q = q.strip()
                    if not 60 <= len(q) <= 230 or not (CEL.search(q) and LOC.search(q) or ALT.search(q)) or RAU.search(q) or INC.match(q): continue
                    if q[-1] != "." or q.count("(") != q.count(")") or "()" in q or q.count("„") != q.count("”") or re.search(r"[\[\]{}|=<>]|Q\d{4}|\bde\s*,|,\s*,|\bde\s*\.|\b(?:de|la|în|circa|aproximativ|cu|are)\s*(?:;|\.$)|\(în\s*[;)]|;\s*în\s*[;)]|,\s*în\)|\bde (?:și|deasupra)\b|\b(?:aproximativ|circa)\s*,", q): continue
                    u = plat(q)
                    if not cap or not any(w[:6] in u for w in cap): continue      # subiectul trebuie numit în propoziție
                    k = hashlib.md5(u.encode()).hexdigest()
                    if k in vaz or pe >= 5: continue
                    vaz.add(k); pe += 1
                    r.append((len(LOC.findall(q)) + (i == 0) + min(lung, 60000) / 20000 + min(len(d["cuvinte"].split(",")), 12) / 4 - 0.4 * pe + (0.7 if re.search(r"\d", q) else 0) + (1 if "din lume" in q or "Pământ" in q or "solar" in q else 0), d, q))
    r.sort(key=lambda x: -x[0]); print(len(r), "candidați"); r = r[:cate]
    with open(sys.argv[2], "w", encoding="utf8") as o:
        for i, (_, d, q) in enumerate(r):
            o.write(json.dumps({"cheie": "fapt/" + hashlib.md5(q.encode()).hexdigest()[:12], "titlu": d["titlu"], "tip": "fapt", "materie": "Fapte interesante", "clasa": "", "capitol": d["titlu"][:1].upper(), "ordine": i, "url": d["url"], "data": d["data"],
                "cuvinte": "", "sectiuni": [{"titlu": "", "text": q}], "intrebari": [], "sursa": d["sursa"]}, ensure_ascii=False) + "\n")
main()
