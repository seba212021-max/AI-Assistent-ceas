"""Transformă un dump Wikipedia (pages-articles.xml.bz2) în JSONL pentru `asistent-tool pachet`.

Utilizare: python3 -I wiki.py <dump.xml.bz2> <iesire.jsonl> <ro|en> <data dump AAAA-LL-ZZ> [--maxim N] [--titluri fisier] [--stiati fisier.jsonl]
Păstrează tot textul articolelor. Scoate: tabele, infocasete, note, galerii, bibliografii. Redirecționările devin cuvinte de căutare.
"""
import bz2, html, json, multiprocessing as mp, re, sys, urllib.parse
import xml.etree.ElementTree as ET

STOP = {"ro": ("note", "referințe", "bibliografie", "legături externe", "vezi și", "note și referințe", "surse", "lectură suplimentară", "galerie", "galerie de imagini", "note bibliografice", "bibliografie suplimentară", "legături interne", "referințe și note", "imagini", "note explicative", "filmografie selectivă"),
        "en": ("references", "notes", "external links", "see also", "further reading", "bibliography", "sources", "gallery", "citations", "notes and references", "footnotes", "works cited")}
RADAC = {"ro": "ro.wikipedia.org", "en": "en.wikipedia.org"}
COMENT = re.compile(r"<!--.*?-->", re.S)
REF = re.compile(r"<ref[^>/]*/>|<ref[^>]*>.*?</ref>", re.S | re.I)
BLOC = re.compile(r"<(gallery|math|timeline|score|syntaxhighlight|source|imagemap|div class=\"references[^>]*|graph|mapframe|templatestyles)\b[^>]*?(?:/>|>.*?</\1>)", re.S | re.I)
ETICH = re.compile(r"</?[a-zA-Z][^<>]{0,400}>")
INTERN = re.compile(r"\[\[([^\[\]|]*)\|?([^\[\]]*)\]\]")
EXTERN = re.compile(r"\[(?:https?:)?//[^\s\]]+\s*([^\]]*)\]")
TITLU = re.compile(r"^(={2,6})\s*(.*?)\s*\1\s*$")
SABLON = re.compile(r"\{\{([^{}]*)\}\}", re.S)
FISIER = re.compile(r"^\s*:?(fișier|fişier|imagine|file|image|categorie|category|media|wikt|commons|s|d)\s*:", re.I)

def sablon(m):
    p = [x.strip() for x in m.group(1).split("|")]; n = p[0].lower().replace("_", " ")
    a = [x for x in p[1:] if not re.match(r"^[a-zA-Z_0-9 ăâîșț-]{1,25}=", x)]
    if n in ("nowrap", "nobr", "small", "mic", "big", "math", "mvar", "var", "smallcaps", "sc", "abbr", "abrev", "formatnum", "ill", "ill-wd", "li", "sort", "nihongo", "unicode", "script", "transl", "transliterație", "ipa", "smaller", "larger", "center", "em", "strong", "nts") or n.startswith("formatnum:"):
        return n[10:] if n.startswith("formatnum:") else (a[-1] if n in ("transl", "sort", "script") and a else a[0] if a else "")
    if n in ("lang", "limbă", "lang-ro") or re.match(r"^(lang|limba|jez)-", n): return a[-1] if a else ""
    if n in ("convert", "conv", "convertește", "cvt", "unitate", "unit", "val", "num"): return " ".join(a[:2])
    if n in ("dn", "d-n", "î.hr.", "î.hr", "îhr", "î.e.n."): return "î.Hr."
    if n in ("d.hr.", "dhr"): return "d.Hr."
    if n in ("e", "exp"): return "·10^" + a[0] if a else ""
    if n in ("frac", "fracție", "sfrac"): return "/".join(a[-2:])
    if n in ("citat", "quote", "cquote", "citat bloc", "blockquote", "quotation"): return "„" + a[0] + "”" if a else ""
    if n in ("ndash", "–", "spaced ndash", "snd"): return " – "
    if n in ("circa", "ca", "cca"): return "c. " + a[0] if a else "c."
    if n in ("·", "•", "dot"): return " · "
    if n in ("data nașterii", "data nașterii și vârsta", "birth date", "birth date and age", "data decesului", "dts", "start date", "data"):
        z = [x for x in a if x.isdigit()][:3]
        return ".".join(reversed(z)) if z else ""
    return ""

def tabele(t):   # {| ... |}, și imbricate
    r, i, n = [], 0, 0
    for m in re.finditer(r"\{\||\|\}(?!\})", t):
        if m.group() == "{|":
            if n == 0: r.append(t[i:m.start()])
            n += 1
        elif n:
            n -= 1
            if n == 0: i = m.end()
    if n == 0: r.append(t[i:])
    return "".join(r)

def curata(t, limba):
    t = COMENT.sub("", t); t = REF.sub("", t)
    t = re.sub(r"<math[^>]*>(.*?)</math>", lambda m: " " + formula(m.group(1)) + " ", t, flags=re.S | re.I)
    t = BLOC.sub("", t)
    for _ in range(8):
        u = SABLON.sub(sablon, t)
        if u == t: break
        t = u
    t = tabele(t); t = re.sub(r"\{\{.*?\}\}", "", t, flags=re.S)
    for _ in range(4):
        u = INTERN.sub(lambda m: "" if FISIER.match(m.group(1)) or re.match(r"^[a-z]{2,3}(-[a-z]+)?:", m.group(1)) else (m.group(2).split("|")[-1] or m.group(1).split("#")[0]), t)
        if u == t: break
        t = u
    t = EXTERN.sub(r"\1", t); t = re.sub(r"</?(p|br|div|li|tr)[^>]*>", "\n", t, flags=re.I); t = ETICH.sub("", t)
    t = html.unescape(html.unescape(t)).replace("\u00a0", " ").replace("\u200b", "")
    t = re.sub(r"'{2,5}", "", t); t = re.sub(r"__[A-Z]+__", "", t)
    sect, titlu, corp, opreste = [], "", [], 0
    def gata():
        s = "\n".join(corp).strip(); s = re.sub(r"\n{2,}", "\n", s)
        s = re.sub(r"\(\s*(?:în|in|n\.)?\s*[,;:\s–-]*\)", "", s); s = re.sub(r"\(\s*[,;]\s*", "(", s); s = re.sub(r" +([,.;:)])", r"\1", s); s = re.sub(r"[ \t]{2,}", " ", s)
        s = s.replace("ş", "ș").replace("ţ", "ț").replace("Ş", "Ș").replace("Ţ", "Ț") if limba == "ro" else s
        if len(s) > 25: sect.append({"titlu": titlu, "text": s})
    for l in t.split("\n"):
        m = TITLU.match(l.strip())
        if m:
            gata(); corp = []; titlu = m.group(2).strip()
            niv = len(m.group(1))
            if opreste and niv <= opreste: opreste = 0
            if not opreste and titlu.lower().strip(" :.") in STOP[limba]: opreste = niv
            continue
        if opreste: continue
        l = re.sub(r"^[*#:;]+\s*", lambda m: "• " if m.group()[0] in "*#" else "", l.strip())
        if l and not re.fullmatch(r"-{4,}", l) and l not in ("•", "|", "|-", "|}", "}}", "]]") and not l.startswith("|"): corp.append(l)
    gata()
    return sect

GREC = dict(alpha="α", beta="β", gamma="γ", delta="δ", Delta="Δ", epsilon="ε", varepsilon="ε", theta="θ", lambda_="λ", mu="μ", nu="ν", pi="π", rho="ρ", sigma="σ", Sigma="Σ", tau="τ", phi="φ", varphi="φ", omega="ω", Omega="Ω", infty="∞", times="×", cdot="·", pm="±", leq="≤", le="≤", geq="≥", ge="≥", neq="≠", ne="≠", approx="≈", to="→", rightarrow="→", Rightarrow="⇒", sum="Σ", prod="Π", int="∫", partial="∂", nabla="∇", ldots="...", dots="...", cdots="...", quad=" ", in_="∈", equiv="≡", sim="~", hbar="ħ", ell="l", cup="∪", cap="∩", subset="⊂", forall="∀", exists="∃", circ="°", prime="'")
def formula(s):
    s = html.unescape(s)
    for _ in range(4):
        u = re.sub(r"\\d?t?frac\s*\{([^{}]*)\}\s*\{([^{}]*)\}", r"(\1)/(\2)", s); u = re.sub(r"\\sqrt\s*\{([^{}]*)\}", r"√(\1)", u); u = re.sub(r"\\(?:mathrm|mathbf|text|mathit|operatorname|vec|bar|hat|overline|mathbb|mathcal|boldsymbol|textrm)\s*\{([^{}]*)\}", r"\1", u)
        if u == s: break
        s = u
    s = re.sub(r"\\([A-Za-z]+)", lambda m: GREC.get(m.group(1)) or GREC.get(m.group(1) + "_") or (m.group(1) if m.group(1) in ("sin", "cos", "tan", "log", "ln", "exp", "lim", "max", "min", "det") else ""), s)
    s = re.sub(r"\{([A-Za-z0-9+\-]{1,3})\}", r"\1", s)
    return re.sub(r"\s+", " ", s.replace("\\,", " ").replace("\\;", " ").replace("\\!", "").replace("\\", "").replace("{", "(").replace("}", ")").replace("&", "")).strip()

def pagini(cale):
    ns = None; f = bz2.open(cale, "rb") if cale.endswith(".bz2") else sys.stdin.buffer if cale == "-" else open(cale, "rb")
    ctx = ET.iterparse(f, events=("start", "end")); _, rad = next(ctx); p = rad.tag[:rad.tag.index("}") + 1]
    for ev, el in ctx:
        if ev == "end" and el.tag == p + "page":
            r = el.find(p + "redirect"); t = el.find(f"{p}revision/{p}text")
            yield el.findtext(p + "title"), el.findtext(p + "ns"), el.findtext(p + "id"), (r.get("title") if r is not None else None), (t.text or "") if t is not None else ""
            el.clear(); rad.clear()

def lucreaza(x):
    titlu, idp, text, limba = x
    try: s = curata(text, limba)
    except Exception as e: return idp, titlu, None, 0
    dez = bool(re.search(r"\{\{\s*(dezambiguizare|disambig|dezamb)", text, re.I))
    return idp, titlu, s, dez

if __name__ == "__main__":
    a = sys.argv[1:]; opt = {}
    while len(a) > 4: v = a.pop(); opt[a.pop()] = v
    cale, ies, limba, data = a; maxim = int(opt.get("--maxim", 0)); vrute = set(open(opt["--titluri"], encoding="utf8").read().split("\n")) if "--titluri" in opt else None
    red, n, gol, stiati = {}, 0, 0, open(opt["--stiati"], "w", encoding="utf8") if "--stiati" in opt else None
    sursa = {"nume": "Wikipedia în română" if limba == "ro" else "Wikipedia în engleză", "licenta": "CC BY-SA 4.0", "url": f"https://{RADAC[limba]}", "data": data}
    def flux():
        k = 0
        for titlu, ns, idp, r, text in pagini(cale):
            if ns == "4" and stiati and "tia" in titlu: stiati.write(json.dumps({"titlu": titlu, "text": text}, ensure_ascii=False) + "\n")
            if ns != "0": continue
            if r: red.setdefault(r.split("#")[0], []).append(titlu); continue
            if vrute is not None and titlu not in vrute: continue
            k += 1
            if maxim and k > maxim: return
            yield titlu, idp, text, limba
    with mp.Pool(int(opt.get("--procese", 4))) as pool, open(ies + ".tmp", "w", encoding="utf8") as o:
        for idp, titlu, s, dez in pool.imap(lucreaza, flux(), chunksize=64):
            if not s or sum(len(x["text"]) for x in s) < 60: gol += 1; continue
            n += 1
            o.write(json.dumps([idp, titlu, s, dez], ensure_ascii=False) + "\n")
    # a doua trecere: redirecționările se știu abia la sfârșit
    with open(ies + ".tmp", encoding="utf8") as i, open(ies, "w", encoding="utf8") as o:
        for l in i:
            idp, titlu, s, dez = json.loads(l); alt = [x for x in red.get(titlu, []) if x.lower() != titlu.lower()][:12]
            o.write(json.dumps({"cheie": f"wiki-{limba}/{idp}", "titlu": titlu, "tip": "articol", "materie": "Cultură generală" if limba == "ro" else "Cultură generală (engleză)", "clasa": "", "capitol": titlu[:1].upper(), "ordine": 1 if dez else 0,
                                "url": f"https://{RADAC[limba]}/wiki/" + urllib.parse.quote(titlu.replace(" ", "_"), safe="/():,'"), "data": data, "cuvinte": ", ".join(alt), "sectiuni": s, "intrebari": [], "sursa": sursa}, ensure_ascii=False) + "\n")
    import os; os.remove(ies + ".tmp")
    print(n, "articole;", gol, "goale;", sum(map(len, red.values())), "redirecționări")
