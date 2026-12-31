"""Constituția României (2003) din Wikisource → câte un document pe articol. Se oprește dacă lipsește vreun articol.
Utilizare: python3 -I constitutie.py <pagina.txt> <iesire.jsonl>"""
import json, re, sys
URL = "https://ro.wikisource.org/wiki/Constitu%C8%9Bia_Rom%C3%A2niei_(2003)"
def curat(s):
    s = re.sub(r"\[\[(?:[^\]|]*\|)?([^\]]*)\]\]", r"\1", s); s = re.sub(r"'{2,}|<[^>]+>", "", s)
    return re.sub(r"[ \t]+", " ", s).strip()
titlu = capitol = ""; art = []; cur = None
for l in open(sys.argv[1], encoding="utf8"):
    l = l.strip()
    if l.startswith("[[Categorie") or re.match(r"\[\[\w\w:", l): cur = None; continue
    m = re.match(r"(={2,})\s*(.*?)\s*\1$", l)
    if m:
        n, t = len(m[1]), curat(m[2])
        if n == 2: titlu, capitol = t, ""
        elif n == 3: capitol = t
        cur = None; continue
    m = re.match(r"'''\s*Articolul\s+(\d+)\s*:?\s*'''\s*:?\s*(.*)", l)
    if m: cur = {"nr": int(m[1]), "nume": curat(m[2]), "titlu": titlu, "capitol": capitol, "rand": [], "al": 0}; art.append(cur); continue
    if not cur or not l: continue
    if re.match(r"#[:*#]", l): cur["rand"].append(curat(l.lstrip("#:*")))
    elif l[0] == "#": cur["al"] += 1; cur["rand"].append(f"({cur['al']}) " + curat(l[1:]))
    else: cur["rand"].append(curat(l.lstrip(":*")))
nr = [a["nr"] for a in art]
if nr != list(range(1, 157)): sys.exit(f"articole lipsă sau în plus: {sorted(set(range(1, 157)) ^ set(nr))} {len(nr)}")
if any(not a["rand"] for a in art): sys.exit("articole goale: " + str([a["nr"] for a in art if not a["rand"]]))
sursa = {"nume": "Constituția României, republicată în Monitorul Oficial nr. 767 din 31 octombrie 2003; copie de pe Wikisource", "licenta": "Text oficial, fără drepturi de autor", "url": URL, "data": "2003-10-31"}
with open(sys.argv[2], "w", encoding="utf8") as o:
    for a in art:
        o.write(json.dumps({"cheie": f"lege/constitutie/{a['nr']}", "titlu": f"Constituția României, art. {a['nr']}: {a['nume']}", "tip": "lege", "materie": "Legislație", "clasa": "", "capitol": a["titlu"], "ordine": a["nr"],
            "url": URL, "data": "2003-10-31", "cuvinte": f"articolul {a['nr']}, constituție", "sectiuni": [{"titlu": a["capitol"], "text": "\n".join(a["rand"])}], "intrebari": [], "sursa": sursa}, ensure_ascii=False) + "\n")
print(len(art), "articole;", sum(len("\n".join(a["rand"])) for a in art), "caractere")
