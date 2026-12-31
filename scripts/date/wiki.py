"""Transformă un dump Wikipedia (pages-articles.xml.bz2) în JSONL pentru `asistent-tool pachet`.

Utilizare: python3 -I wiki.py <dump.xml.bz2> <iesire.jsonl> <ro|en> <data dump AAAA-LL-ZZ> [--maxim N] [--titluri fisier] [--stiati fisier.jsonl] [--wikidata fisier.json]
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
INTERN = re.compile(r"\[\[([^\[\]|]*)(?:\|([^\[\]]*))?\]\]")   # liniar: fără bara opțională, care făcea milioane de încercări la o legătură neînchisă
EXTERN = re.compile(r"\[(?:https?:)?//[^\s\]]+\s*([^\]]*)\]")
TITLU = re.compile(r"^(={2,6})\s*(.*?)\s*\1\s*$")
SABLON = re.compile(r"\{\{([^{}]*)\}\}", re.S)
FISIER = re.compile(r"^\s*:?(fișier|fişier|imagine|file|image|categorie|category|media|wikt|commons|s|d)\s*:", re.I)

LUNI = "ianuarie februarie martie aprilie mai iunie iulie august septembrie octombrie noiembrie decembrie".split()
LIMBI = set("de hu fr en it la pl es eu uk sr-latn sr sv pt ru bg tr el gr he ar cs sk hr sl sq nl da no fi et lv lt ja zh ko fa hy ka ga cy ca gl ro rum tk uz az be mk bs af eo sw vi th id ms mn kk is mt lb br fo ur bn ta yi ku ps tt ab os rmy lat grc".split())
NUME_LIMBI = dict(x.split(":") for x in "en:engleză fr:franceză de:germană hu:maghiară it:italiană la:latină es:spaniolă pl:poloneză eu:bască uk:ucraineană sr:sârbă sr-latn:sârbă sv:suedeză pt:portugheză ru:rusă bg:bulgară tr:turcă el:greacă gr:greacă he:ebraică ar:arabă cs:cehă sk:slovacă hr:croată sl:slovenă sq:albaneză nl:olandeză da:daneză no:norvegiană fi:finlandeză et:estonă lv:letonă lt:lituaniană ja:japoneză zh:chineză ko:coreeană fa:persană hy:armeană ka:georgiană ga:irlandeză cy:galeză ca:catalană gl:galiciană ro:română yi:idiș be:belarusă mk:macedoneană uz:uzbecă tk:turkmenă kk:kazahă mn:mongolă is:islandeză vi:vietnameză".split())
MASURI = {"km2": "km²", "km²": "km²", "m2": "m²", "m3": "m³", "km3": "km³", "sqmi": "mile pătrate", "oilbbl": "barili de petrol", "ft": "ft", "c": "°C", "f": "°F", "km/h": "km/h", "ha": "ha"}

TARI = dict(x.split(":") for x in "ROM:România ROU:România MDA:Moldova FRA:Franța DEU:Germania GER:Germania ITA:Italia ESP:Spania PRT:Portugalia GBR:Regatul_Unit ENG:Anglia SCO:Scoția IRL:Irlanda USA:Statele_Unite CAN:Canada MEX:Mexic BRA:Brazilia ARG:Argentina RUS:Rusia UKR:Ucraina POL:Polonia CZE:Cehia SVK:Slovacia HUN:Ungaria AUT:Austria CHE:Elveția SUI:Elveția BEL:Belgia NLD:Olanda NED:Olanda DNK:Danemarca SWE:Suedia NOR:Norvegia FIN:Finlanda GRC:Grecia GRE:Grecia TUR:Turcia BGR:Bulgaria BUL:Bulgaria SRB:Serbia HRV:Croația CRO:Croația SVN:Slovenia CHN:China JPN:Japonia KOR:Coreea_de_Sud IND:India AUS:Australia NZL:Noua_Zeelandă EGY:Egipt ISR:Israel ZAF:Africa_de_Sud KAZ:Kazahstan MNG:Mongolia".replace(" ", "\n").split("\n"))
TARI = {k: v.replace("_", " ") for k, v in TARI.items()}

ENGLEZA = False   # pus de curata(): în engleză numerele și lunile rămân cum sunt scrise
MONTHS = "January February March April May June July August September October November December".split()

def numar(x):   # în șabloane numerele sunt scrise englezește: 4000000, 12.5
    x = x.replace("\u2212", "-")
    if ENGLEZA: return x
    if re.fullmatch(r"-?\d{5,}", x): return f"{int(x):,}".replace(",", ".")
    if re.fullmatch(r"-?\d+\.\d{1,2}", x): return x.replace(".", ",")
    if re.fullmatch(r"\d{1,3}(,\d{3})+(\.\d+)?", x): return x.replace(",", "§").replace(".", ",").replace("§", ".")
    return x

def data_text(z):
    z = [int(x) for x in z]
    if len(z) >= 2 and 1 <= z[1] <= 12: return (f"{z[2]} " if len(z) > 2 and 1 <= z[2] <= 31 else "") + f"{(MONTHS if ENGLEZA else LUNI)[z[1] - 1]} {z[0]}"
    return str(z[0]) if z else ""

WD, PAGINA = {}, ""   # fapte din Wikidata (wikidata.py) și pagina care se curăță acum

def biografie(p):   # {{date biografice}} ia datele din Wikidata; parametrii scriși de mână au întâietate
    z = list(WD.get("om", {}).get(PAGINA, ["", "", "", ""])); k = 0
    for x in p:
        c, e, v = x.partition("=")
        if e and c.strip().isdigit(): i, v = int(c) - 1, v.strip()
        elif e: continue
        else: i, v = k, x; k += 1
        if i < 4 and v: z[i] = v
    n, ln, d, ld = z
    a = [y for y in ("n. " + ", ".join(filter(None, (n, ln))) if n else "", "d. " + ", ".join(filter(None, (d, ld))) if d else "") if y]
    return "(" + " – ".join(a) + ")" if a else ""

def fara_coduri(s):
    """Codurile Wikidata fără etichetă („tradus de Q239652”) nu spun nimic: ies din liste, iar în propoziții rămân „…”."""
    r = []; dp = dict(l.rstrip(".").split(": ", 1) for x in s if x.get("titlu") == "Date principale" for l in x["text"].split("\n") if ": " in l)
    for x in s:
        t = x["text"] if x.get("titlu") == "Date principale" else populatie(x["text"], dp)
        if re.search(r"\bQ\d{5,}\b", t):
            if x.get("titlu") == "Date principale":
                l = []
                for rand in t.split("\n"):
                    k, sep, v = rand.partition(": ")
                    if sep and re.search(r"\bQ\d{5,}\b", v):
                        v = ", ".join(y for y in v.rstrip(".").split(", ") if not re.search(r"\bQ\d{5,}\b", y)); rand = f"{k}: {v}." if v else ""
                    if rand: l.append(rand)
                t = "\n".join(l)
            else: t = re.sub(r"\bQ\d{5,}\b", "…", "\n".join(y for y in t.split("\n") if not re.fullmatch(r"\W*Q\d{5,}\W*", y)))
        if x.get("titlu") != "Date principale": t = fara_goluri(t)
        if t.strip(): r.append({**x, "text": t})
    return r

def populatie(t, dp):
    """„În avea o populație de de locuitori.”: numerele vin din Wikidata la afișare. Se iau din caseta articolului; dacă nu sunt nici acolo, partea ruptă iese."""
    if not re.search(r"populație de (?:de )?locuitori|suprafață de km²", t): return t
    n, an, km = dp.get("Populație", ""), dp.get("Recensământ", ""), dp.get("Suprafață (km²)", "")
    if re.fullmatch(r"[\d.]+", n):
        k = int(n.replace(".", "")); loc = f"{n} {'' if 1 <= k % 100 <= 19 or k == 0 else 'de '}locuitori"
        t = re.sub(r"\bÎn avea o populație de (?:de )?locuitori", f"În {an} avea o populație de {loc}" if re.fullmatch(r"\d{4}", an) else f"Are o populație de {loc}", t)
        t = re.sub(r"populație de (?:de )?locuitori", f"populație de {loc}", t)
    if re.fullmatch(r"[\d.,]+", km): t = t.replace("suprafață de km²", f"suprafață de {km} km²")
    t = re.sub(r"\bÎn avea o populație de (?:de )?locuitori\.\s*", "", t); o = r"o (?:populație de (?:de )?locuitori|suprafață de km²)"
    t = re.sub(rf"\bcu {o} și {o}", "cu", re.sub(rf"\bcu {o} și o\b", "cu o", re.sub(rf"(?<!cu) și {o}", "", t)))
    t = re.sub(rf",? cu(?: {o})?(?=[.,])", "", t)
    return "\n".join(y for y in (" ".join(p for p in re.split(r"(?<=[.!?…])\s+(?=[A-ZĂÂÎȘȚ])", l) if not re.search(o, p)).strip() for l in t.split("\n")) if y)

GOL = re.compile(r"(?:^|[\s,(])(?:în|din|de|la|pe|cu|al|ale|prin|pentru|despre|către|spre|între|sub)\s*(?:[.,;)](?=\s|$)|$)")
def fara_goluri(t):
    """Propozițiile rămase fără cuvinte („Primarul,, de la, este în funcție din.”) vin din șabloane care nu se pot citi: mai bine lipsesc."""
    l = []
    for rand in t.split("\n"):
        if re.fullmatch(r"\W*\(\d{4}[^)]*\)\W*", rand): continue   # „• (1994)”: titlul lipsește
        rand = re.sub(r",(?:\s*,)+", ",", re.sub(r" și a fost educată? la\.", ".", re.sub(r"\(în,\s*", "(", rand)))
        p = [y for y in re.split(r"(?<=[.!?…])(?<!\b\w\.)\s+(?=[A-ZĂÂÎȘȚ„\"(•])", rand) if not GOL.search(y)]
        if p: l.append(" ".join(p))
    while l and l[-1].rstrip().endswith(":"):   # „Componența este următoarea:” fără nimic după
        l[-1] = re.sub(r"(?:^|(?<=[.!?…])\s+)[^.!?…]*:\s*$", "", l[-1])
        if l[-1].strip(): break
        l.pop()
    return "\n".join(l)

def sablon(m):
    p = [x.strip() for x in m.group(1).split("|")]; n = p[0].lower().replace("_", " ")
    if n in ("date biografice", "dbio"): return biografie(p[1:])
    poz, k = {}, 0   # parametrii după loc; „3=text” este chiar al treilea
    for x in p[1:]:
        z = re.match(r"^(\d{1,2})\s*=\s*(.*)$", x, re.S)
        if z and 0 < int(z[1]) < 30: poz[int(z[1])] = z[2]
        elif not re.match(r"^[a-zA-Z_0-9 ăâîșț-]{1,25}=", x): k += 1; poz[k] = x
    a = [poz.get(i, "") for i in range(1, max(poz, default=0) + 1)]
    if n == "ill-wd":   # legătură spre un articol care nu există încă în română: textul dat sau eticheta din Wikidata
        t = a[2] if len(a) > 2 and a[2] else a[1] if len(a) > 1 and a[1] and not re.fullmatch(r"[a-z]{2,3}(-[a-z]+)?", a[1]) else ""; q = a[0][1:] if a and re.fullmatch(r"Q\d+", a[0]) else ""
        return t or (WD.get("cod", {}).get(q, "") if q else a[0] if a else "")
    if n in ("nowrap", "nobr", "small", "mic", "big", "math", "mvar", "var", "smallcaps", "sc", "abbr", "abrev", "formatnum", "li", "sort", "nihongo", "unicode", "script", "transl", "transliterație", "ipa", "smaller", "larger", "center", "em", "strong", "nts") or n.startswith("formatnum:"):
        return numar(n[10:]) if n.startswith("formatnum:") else (a[-1] if n in ("transl", "sort", "script") and a else a[0] if a else "")
    if n in ("ill", "ill2", "interlanguage link", "link-interwiki"):   # {{ill|en|Clean Energy}}: limba, apoi numele; uneori invers
        if n == "link-interwiki": return next((x.split("=", 1)[1].strip() for x in p[1:] if x.startswith("ro=")), "")
        return next((x for x in a if x and x.lower() not in LIMBI and not re.fullmatch(r"[a-z]{2,3}(-[a-z]+)?", x)), "")
    if n in ("f1", "clubfotbal"): return a[0] if a else ""   # {{F1|2012}}: sezonul
    if n == "sua": return "United States" if ENGLEZA else "Statele Unite"
    if n == ",": return ","
    if n == "este": return "is" if ENGLEZA else "a fost" if WD.get("om", {}).get(PAGINA, ["", "", "", ""])[2] else "este"
    if n in ("lang", "langx", "limbă", "lang-ro", "oc") or re.match(r"^(lang|limba|jez)-", n): return a[-1] if a else ""
    if n in ("convert", "conv", "convertește", "cvt", "conversie", "unitate", "unități", "unit", "val", "num", "dim"):
        if n == "val":
            z = dict(x.split("=", 1) for x in p[1:] if "=" in x); return ((numar(a[0]) if a else "") + (f"·10^{z['e'].strip()}" if "e" in z else "") + " " + z.get("u", z.get("ul", "")).strip()).strip()
        if len(a) > 2 and re.fullmatch(r"[\d.,]+", a[1]): return f"{numar(a[0])}–{numar(a[1])} {MASURI.get(a[2].lower(), a[2])}"
        if len(a) > 2 and a[1] in ("-", "–", "to", "și", "x", "by"): return f"{numar(a[0])}{'–' if a[1] in ('-', '–', 'to') else ' ' + a[1] + ' '}{numar(a[2])} " + (MASURI.get(a[3].lower(), a[3]) if len(a) > 3 else "")
        return " ".join([numar(a[0])] + [MASURI.get(x.lower(), x) for x in a[1:2]]) if a else ""
    if n == "plural" and a and len(a) >= 3:
        try: k = int(re.sub(r"\D", "", a[0]))
        except ValueError: return ""
        return numar(a[0]) + " " + (a[1] if k == 1 else a[2] if len(a) < 4 or 1 <= k % 100 <= 19 else a[3])
    if n in LIMBI and a: return ((NUME_LIMBI.get(n, "") + " ").lstrip() if not ENGLEZA else "") + a[0]   # „din {{fr|menhir}}” se citește „din franceză menhir”
    if n in LIMBI or n in ("nc", "sic", "jud", "partid", "grafem", "afi", "sms", "hms", "uss", "legend"): return a[-1] if n == "legend" and a else a[0] if a else ""
    if n in ("unbulleted list", "ubl", "ublist", "plainlist", "flatlist", "hlist", "listă simplă"): return ", ".join(x.strip(" *\n").replace("\n*", ", ") for x in a if x.strip(" *\n"))
    if n.upper() in TARI and len(n) == 3: return TARI[n.upper()]
    if n == "com": return a[0] if a else ""
    if n in ("dn", "d-n", "î.hr.", "î.hr", "îhr", "î.e.n."): return "î.Hr."
    if n in ("d.hr.", "dhr"): return "d.Hr."
    if n in ("e", "exp"): return "·10^" + a[0] if a else ""
    if n in ("frac", "fracție", "sfrac"): return "/".join(a[-2:])
    if n in ("citat", "quote", "cquote", "citat bloc", "blockquote", "quotation"): return "„" + a[0] + "”" if a else ""
    if n in ("ndash", "–", "spaced ndash", "snd"): return " – "
    if n in ("circa", "ca", "cca"): return "c. " + a[0] if a else "c."
    if n in ("·", "•", "dot"): return " · "
    if n in ("data nașterii", "data nașterii și vârsta", "birth date", "birth date and age", "data decesului", "dts", "start date", "start date and age", "data", "dată", "data decesului și vârsta", "death date", "death date and age", "film date"):
        z = [x for x in a if x.isdigit()][:3]
        return data_text(z)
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

def legatura(m):
    if FISIER.match(m.group(1)) or re.match(r"^[a-z]{2,3}(-[a-z]+)?:", m.group(1)): return ""
    return (m.group(2) or "").split("|")[-1] or m.group(1).split("#")[0]

def rest(l):
    """Curăță un rând de marcajele rămase din pagini scrise greșit: legături neînchise, antete de tabel, acolade."""
    if re.match(r"!|\|", l): return ""   # rând de tabel fără început
    l = re.sub(r"\[\[\s*:?(?:fișier|fişier|imagine|file|image)\s*:.*?(?:\]\]|$)", "", l, flags=re.I)
    l = re.sub(r"\[\[[^\[\]|]{0,80}\|", "", l)
    l = re.sub(r"\[\[|\]\]|\{\{+|\}\}+|\{\||\|\}", "", l)
    l = re.sub(r"\b(?:style|colspan|rowspan|align|bgcolor|valign|width|class|scope)\s*=\s*(?:\"[^\"]*\"|[\w#%-]+)\s*\|?", "", l) if re.search(r"\b(?:style|colspan|rowspan|bgcolor)\s*=", l) else l
    return l.strip()

def curata(t, limba):
    global ENGLEZA; ENGLEZA = limba == "en"
    t = COMENT.sub("", t); t = REF.sub("", t)
    t = re.sub(r"<math[^>]*>(.*?)</math>", lambda m: " " + formula(m.group(1)) + " ", t, flags=re.S | re.I)
    t = BLOC.sub("", t)
    # legăturile întâi: bara din [[a|b]] ar tăia parametrii șabloanelor și, cu ei, citatele
    for _ in range(3): t = INTERN.sub(lambda m: m.group() if "{" in m.group() else legatura(m), t)
    for _ in range(8):
        u = SABLON.sub(sablon, t)
        if u == t: break
        t = u
    t = re.sub(r"\((\((?:n|d)\. [^()]*\))\)", r"\1", t); t = re.sub(r"([;,]\s*)\(((?:n|d)\. [^()]*)\)(?=\s*\))", r"\1\2", t)
    t = tabele(t); t = re.sub(r"\{\{.*?\}\}", "", t, flags=re.S)
    for _ in range(4):
        u = INTERN.sub(legatura, t)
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
        if "[[" in l or "]]" in l or "{" in l or "}" in l or "=" in l or l[:1] in "!|": l = rest(l)
        if l and not re.fullmatch(r"-{4,}", l) and l not in ("•", "|", "|-", "|}", "}}", "]]") and not l.startswith("|"): corp.append(l)
    gata()
    return sect

GREC = dict(alpha="α", beta="β", gamma="γ", delta="δ", Delta="Δ", epsilon="ε", varepsilon="ε", theta="θ", lambda_="λ", mu="μ", nu="ν", pi="π", rho="ρ", sigma="σ", Sigma="Σ", tau="τ", phi="φ", varphi="φ", omega="ω", Omega="Ω", infty="∞", times="×", cdot="·", pm="±", leq="≤", le="≤", geq="≥", ge="≥", neq="≠", ne="≠", approx="≈", to="→", rightarrow="→", Rightarrow="⇒", sum="Σ", prod="Π", int="∫", partial="∂", nabla="∇", ldots="...", dots="...", cdots="...", quad=" ", in_="∈", equiv="≡", sim="~", hbar="ħ", ell="l", cup="∪", cap="∩", subset="⊂", forall="∀", exists="∃", circ="°", prime="'")
def formula(s):
    s = html.unescape(s)
    # \\frac32, \\frac{a}2, \\frac ab, \\sqrt2: argumentele de un singur semn se pot scrie fără acolade
    for _ in range(3):
        u = re.sub(r"(\\d?t?frac)\s*(\{(?:[^{}]|\{[^{}]*\})*\})\s*([A-Za-z0-9]|\\[A-Za-z]+)", r"\1\2{\3}", re.sub(r"(\\d?t?frac)\s*(?:([0-9])|(?<=frac)\s+([A-Za-z])|(?<=frac)\s*(\\(?!d?t?frac)[A-Za-z]+))", lambda m: m.group(1) + "{" + (m.group(2) or m.group(3) or m.group(4)) + "}", s))
        u = re.sub(r"\\sqrt\s*(?:([0-9])|\s([A-Za-z]))", lambda m: "\\sqrt{" + (m.group(1) or m.group(2)) + "}", u)
        if u == s: break
        s = u
    # matricele și sistemele: rândurile despărțite prin „;”, elementele prin spațiu
    s = re.sub(r"\\begin\s*\{(\w*matrix|cases|array|aligned|align|gathered|split)\*?\}(?:\{[clr| ]*\})?(.*?)\\end\s*\{\1\*?\}", lambda m: ("[" if "matrix" in m.group(1) or m.group(1) == "array" else "") + re.sub(r"\s*;\s*$", "", re.sub(r"\s*\\\\(?:\[[^\]]*\])?\s*", "; ", m.group(2)).replace("&", " ")).strip() + ("]" if "matrix" in m.group(1) or m.group(1) == "array" else ""), s, flags=re.S)
    s = re.sub(r"\\(?:left|right|[bB]igg?[lr]?)\s*\.?", "", s); s = re.sub(r"\\sqrt\s*(\\[A-Za-z]+)", r"\\sqrt{\1}", s)
    for _ in range(3): s = re.sub(r"([\^_])\s*\{([^{}]*)\}", lambda m: m.group(1) + (m.group(2) if re.fullmatch(r"[+-]?\w{1,2}", m.group(2)) else "(" + m.group(2) + ")"), s)
    for _ in range(4):
        u = re.sub(r"\\d?t?frac\s*\{([^{}]*)\}\s*\{([^{}]*)\}", r"(\1)/(\2)", s); u = re.sub(r"\\sqrt\s*\{([^{}]*)\}", r"√(\1)", u); u = re.sub(r"\\(?:mathrm|mathbf|text|mathit|operatorname|vec|bar|hat|overline|mathbb|mathcal|boldsymbol|textrm)\s*\{([^{}]*)\}", r"\1", u)
        if u == s: break
        s = u
    s = re.sub(r"\\([A-Za-z]+)", lambda m: GREC.get(m.group(1)) or GREC.get(m.group(1) + "_") or (m.group(1) if m.group(1) in ("sin", "cos", "tan", "log", "ln", "exp", "lim", "max", "min", "det") else ""), s)
    s = re.sub(r"\{([A-Za-z0-9+\-]{1,3})\}", r"\1", s)
    s = re.sub(r"\((\d+|[^\W\d])\)/", r"\1/", s); s = re.sub(r"/\((\d+|[^\W\d])\)(?![\w(√^])", r"/\1", s); s = re.sub(r"√\((\d+|[^\W\d])\)(?![\w(^])", r"√\1", s)
    return re.sub(r"\s+", " ", s.replace("\\,", " ").replace("\\;", " ").replace("\\!", "").replace("\\", "").replace("{", "(").replace("}", ")").replace("&", "")).strip()

# Câmpurile păstrate din infocasete, cu numele afișat. Funcțiile de moment (primar, președinte) lipsesc intenționat: se învechesc.
CAMPURI = {}
for nume, chei in {
    "Data nașterii": "data_nașterii datanașterii data_nasterii dată_naștere birth_date nascut născut", "Locul nașterii": "locul_nașterii loculnașterii loc_naștere birth_place",
    "Data decesului": "data_decesului datadecesului dată_deces death_date decedat", "Locul decesului": "locul_decesului loculdecesului loc_deces death_place", "Naționalitate": "naționalitate",
    "Ocupație": "ocupație profesiune ocupatie occupation", "Domnie": "domnie reign", "Predecesor": "predecesor", "Succesor": "succesor", "Părinți": "părinți",
    "Capitala": "capitala capitală capital", "Limbi oficiale": "limbi_oficiale limba_oficială limbă_oficială official_languages", "Moneda": "moneda monedă currency", "Continent": "continent",
    "Populație": "populație populatie populație_totală populație_recensământ population pop einwohner population_total populația", "Recensământ": "recensământ recensamant recensământ_an populație_recensământ_an an_recensământ population_as_of",
    "Populație (estimare)": "populație_estimare", "Anul estimării": "populație_estimare_an",
    "Suprafață (km²)": "suprafață_totală_km2 suprafață_km2 area_total_km2 fläche", "Suprafață": "suprafață suprafața", "Densitate": "densitate densitate_populație_km2", "Cel mai mare oraș": "cel_mai_mare_oraș", "Fus orar": "fus_orar", "Deviză": "deviză", "Imn": "imn imn_național", "PIB nominal": "pib_nominal", "Prefix telefonic": "prefix_telefonic", "Suprafața bazinului (km²)": "supr-bazin", "Debit mediu (m³/s)": "debit-mediu", "Altitudinea izvorului (m)": "cotă-izvor", "Volum": "volum", "Țară": "țara țară country", "Altitudine (m)": "altitudine elevation_m höhe altitudine_m", "Prima atestare": "atestare",
    "Înălțime": "înălțime inaltime altitudine_maximă înălțimea height elevation", "Lungime (km)": "lungime length_km", "Izvor": "izvor zonă-izvor zona-izvor", "Vărsare": "vărsare punct-vărsare", "Țări străbătute": "țări-traversate țări-bazin", "Adâncime maximă": "adâncime-max adâncime_maximă adâncime_max depth_max",
    "Autor": "autor", "Regizor": "regizor director", "Scenarist": "scenarist", "Compozitor": "compozitor muzica", "Distribuție": "rolurile_principale", "Buget": "buget", "Încasări": "încasări", "Editură": "editură", "Limba originală": "limba_originală", "Premieră": "premiera premieră", "Data apariției": "data_apariției data_publicării lansat lansare", "Gen": "gen", "Durată": "durată", "Creat de": "creator designer dezvoltator",
    "Fondat": "fondat fondată data_fondării înființat înființare fondare foundation founded", "Fondatori": "fondator fondatori founder founders", "Sediu": "sediu", "Stadion": "stadion ground", "Capacitate": "capacity capacitate", "Arhitect": "arhitect", "Construit": "construit an_construcție", "Început": "data_start_constructie", "Terminat": "data_terminare", "Deschis": "data_deschidere",
    "Clasă": "classis", "Ordin": "ordo", "Familie": "familia", "Simbol": "simbol_chimic", "Număr atomic": "număr_atomic număratomic", "Masă atomică": "masă_atomică masăatomică", "Formula chimică": "formula_chimică formulă_chimică formula", "Punct de topire": "punct_de_topire", "Punct de fierbere": "punct_de_fierbere", "Densitatea substanței": "densitatea",
    "Rază": "rază rază_medie raza_ecuatorială raza_medie mean_radius", "Diametru": "diametru diametru_ecuatorial", "Masă": "masă masa mass", "Accelerație gravitațională": "surface_grav gravitație", "Viteză de evadare": "escape_velocity", "Perioadă orbitală": "perioadă_orbitală per_orbitală perioada_orbitală period", "Sateliți": "sateliți satellites", "Dată eveniment": "data dată_luptă", "Rezultat": "rezultat",
}.items():
    for k in chei.split(): CAMPURI[k] = nume

ELEMENT = {"simbol": "Simbol", "număr": "Număr atomic", "grupă": "Grupă", "perioadă": "Perioadă"}

def simplu(v):
    v = REF.sub("", COMENT.sub("", v))
    v = re.sub(r"10\s*<sup>\s*([−-]?\d+)\s*</sup>", r"10^\1", v, flags=re.I)
    v = re.sub(r"(?<=[a-zA-Z])<sup>\s*([23])\s*</sup>", lambda m: "²" if m.group(1) == "2" else "³", v, flags=re.I)
    v = re.sub(r"<br[^>]*>", ", ", re.sub(r"<sup>.*?</sup>", " ", v, flags=re.I | re.S), flags=re.I)
    for _ in range(5):
        u = SABLON.sub(sablon, v)
        if u == v: break
        v = u
    for _ in range(3): v = INTERN.sub(legatura, v)
    v = html.unescape(html.unescape(ETICH.sub("", EXTERN.sub(r"\1", v)))).replace("\u00a0", " ")
    v = re.sub(r"'{2,5}|\([\s,;–-]*\)", "", v); v = re.sub(r"\s+", " ", v); v = re.sub(r"\s+([,;.)])", r"\1", v)
    return re.sub(r"(,\s*){2,}", ", ", v).strip(" ,;*")

def infocaseta(t):
    """„Populație: 1.716.961. Altitudine (m): 70.” din primul șablon din introducere care are măcar două câmpuri cunoscute, sau gol."""
    t = REF.sub("", COMENT.sub("", t[:60000])); m = re.search(r"\n==[^=]", t); t = t[:m.start()] if m else t
    i = 0
    for _ in range(8):
        i = t.find("{{", i)
        if i < 0: return ""
        campuri, i = parametri(t, i)
        if len(campuri) > 3 and (d := principale(campuri)): return d
    return ""

def parametri(t, i):   # desparte șablonul de la poziția i la „|” doar pe primul nivel
    n, r, start = 0, [], None
    while i < len(t):
        d = t[i:i + 2]
        if d in ("{{", "[["): n += 1; i += 2; continue
        if d in ("}}", "]]"):
            n -= 1
            if n == 0:
                if start is not None: r.append(t[start:i])
                return r, i + 2
            i += 2; continue
        if t[i] == "|" and n == 1:
            if start is not None: r.append(t[start:i])
            start = i + 1
        i += 1
    return [], len(t)

def principale(r):
    gasite, subd, cond = {}, {}, {}; element = any(x.strip().startswith("serie_chimică") for x in r)
    for x in r:
        k, e, v = x.partition("=")
        cheie = re.sub(r"\s+", "_", k.strip().lower().replace("ş", "ș").replace("ţ", "ț")); nume = CAMPURI.get(cheie) or (ELEMENT.get(cheie) if element else None)
        if e and (z := re.fullmatch(r"(tip|nume)_subdiviziune(\d?)", cheie)): subd.setdefault(z.group(2), {})[z.group(1)] = simplu(v)
        if e and (z := re.fullmatch(r"(titlu|nume)_(?:conducător|lider)(\d?)", cheie)): cond.setdefault(z.group(2), {})[z.group(1)] = simplu(v)
        if not e or not nume or nume in gasite or not v.strip() or len(v) > 1500: continue
        v = simplu(v)
        if not v or len(v) > 160 or "{{" in v or "|" in v or "http" in v or not re.search(r"\w", v): continue
        if re.fullmatch(r"\d{1,3}(,\d{3})+", v):   # „1,808”: mii scrise englezește sau zecimale? doar la populație e sigur
            if nume != "Populație": continue
            v = v.replace(",", ".")
        gasite[nume] = numar(v)
    for x in subd.values():   # „Țară: România”, „Județ: Cluj”
        a, b = x.get("tip", ""), x.get("nume", "")
        if 2 < len(a) < 30 and 1 < len(b) < 60 and "|" not in a + b and "{" not in a + b: gasite.setdefault(a[0].upper() + a[1:], b)
    for x in cond.values():   # „Președinte: Maia Sandu”
        a, b = x.get("titlu", ""), x.get("nume", "")
        if 2 < len(a) < 40 and 2 < len(b) < 60 and not re.search(r"[|{}<]", a + b): a = a.replace("-Ministru", "-ministru").replace("Prim ministru", "Prim-ministru"); gasite.setdefault(a[0].upper() + a[1:], b)
    om = "Data nașterii" in gasite or "Ocupație" in gasite
    for nume, u in {"Înălțime": "cm" if om else "m", "Adâncime maximă": "m", "Suprafață": "km²", "Volum": "km³", "Densitate": "kg/m³" if element else "loc./km²"}.items():
        v = gasite.get(nume, "")   # numere fără unitate în infocasetă
        if re.fullmatch(r"[\d.,]+", v): gasite[nume] = v + " " + ("m" if u == "cm" and re.match(r"[12][.,]", v) else u)
    for nume in ("Punct de topire", "Punct de fierbere"):
        if re.search(r"(?:^|, )[\d.,]+$", gasite.get(nume, "")): gasite[nume] += " K"
    if len(gasite) < 2: return ""
    return "\n".join(f"{k}: {v}{'' if v.endswith('.') else '.'}" for k, v in gasite.items())

def pagini(cale):
    ns = None; f = bz2.open(cale, "rb") if cale.endswith(".bz2") else sys.stdin.buffer if cale == "-" else open(cale, "rb")
    ctx = ET.iterparse(f, events=("start", "end")); _, rad = next(ctx); p = rad.tag[:rad.tag.index("}") + 1]
    for ev, el in ctx:
        if ev == "end" and el.tag == p + "page":
            r = el.find(p + "redirect"); t = el.find(f"{p}revision/{p}text")
            yield el.findtext(p + "title"), el.findtext(p + "ns"), el.findtext(p + "id"), (r.get("title") if r is not None else None), (t.text or "") if t is not None else ""
            el.clear(); rad.clear()

def intregeste(d, idp):   # ce lipsește din infocasetă vine din Wikidata
    are = {l.split(":")[0] for l in d.split("\n")}; w = WD.get("date", {}).get(idp, {})
    if {"Fondat", "Construit", "Data apariției", "Premieră", "Prima atestare", "Dată eveniment"} & are: w = {k: v for k, v in w.items() if k not in ("Fondat", "Data apariției")}
    if {"Înălțime", "Altitudine (m)"} & are: w = {k: v for k, v in w.items() if k != "Altitudine (m)"}
    nou = [f"{k}: {v}{'' if v.endswith('.') else '.'}" for k, v in w.items() if k not in are]
    return "\n".join(([d] if d else []) + nou) if d or len(nou) > 1 else ""

def lucreaza(x):
    global PAGINA
    titlu, idp, text, limba = x; PAGINA = idp if limba == "ro" else ""
    try: s = curata(text, limba)
    except Exception as e: return idp, titlu, None, 0
    if s and limba == "ro" and (d := intregeste(infocaseta(text), idp)): s.insert(1, {"titlu": "Date principale", "text": d})
    dez = bool(re.search(r"\{\{\s*(dezambiguizare|disambig|dezamb)", text, re.I))
    return idp, titlu, s, dez

if __name__ == "__main__":
    a = sys.argv[1:]; opt = {}
    while len(a) > 4: v = a.pop(); opt[a.pop()] = v
    cale, ies, limba, data = a; maxim = int(opt.get("--maxim", 0)); vrute = set(open(opt["--titluri"], encoding="utf8").read().split("\n")) if "--titluri" in opt else None
    if "--wikidata" in opt: WD.update(json.load(open(opt["--wikidata"], encoding="utf8")))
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
            idp, titlu, s, dez = json.loads(l); alt = [x for x in red.get(titlu, []) if x.lower() != titlu.lower() and "," not in x][:12]
            o.write(json.dumps({"cheie": f"wiki-{limba}/{idp}", "titlu": titlu, "tip": "articol", "materie": "Cultură generală" if limba == "ro" else "Cultură generală (engleză)", "clasa": "", "capitol": titlu[:1].upper(), "ordine": 1 if dez else 0,
                                "url": f"https://{RADAC[limba]}/wiki/" + urllib.parse.quote(titlu.replace(" ", "_"), safe="/():,'"), "data": data, "cuvinte": ", ".join(alt), "sectiuni": fara_coduri(s), "intrebari": [], "sursa": sursa}, ensure_ascii=False) + "\n")
    import os; os.remove(ies + ".tmp")
    print(n, "articole;", gol, "goale;", sum(map(len, red.values())), "redirecționări")
