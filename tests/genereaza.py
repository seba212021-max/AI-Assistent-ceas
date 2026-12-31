"""Face tests/generate.json din tests/surse/generate.tsv și verifică răspunsurile așteptate.

Utilizare: python3 -I tests/genereaza.py [ro.jsonl]
Calculele se rulează aici, iar faptele se caută în articolul Wikipedia numit la sursă. Ce nu se confirmă se tipărește.
"""
import datetime, json, math, os, re, statistics, sys, unicodedata
D = os.path.dirname(os.path.abspath(__file__))
def simplu(s): return "".join(c for c in unicodedata.normalize("NFD", s.lower().replace("−", "-")) if not unicodedata.combining(c))
def potrivit(cheie, text):
    """Toate grupurile (&) trebuie găsite; într-un grup ajunge o variantă (/). Fracțiile din cheie se scriu cu „⁄”."""
    t = re.sub(r"(?<=\d)[ \u00a0\u202f](?=\d{3}(?!\d))", "", simplu(text)).replace("⁄", "/").translate(str.maketrans("₀₁₂₃₄₅₆₇₈₉", "0123456789"))
    t = re.sub(r"(,\d*?[1-9])0+(?!\d)", r"\1", t)   # „175,50 lei” = „175,5”
    def are(v):
        v = re.sub(r"(?<=\d) (?=\d{3}(?!\d))", "", simplu(v.strip())).replace("⁄", "/"); return v == "*" or (bool(re.search(r"(?<![\d.,])" + re.escape(v) + r"(?![\d]|[.,]\d)", t)) if re.fullmatch(r"[\d.,:/ ]+", v) else v in t)
    return [any(are(v) for v in g.split("/")) for g in cheie.split(" & ")]
if __name__ == "__main__":
    r = [l.rstrip("\n").split("|") for l in open(D + "/surse/generate.tsv", encoding="utf8") if l.strip() and l[0] != "#"]
    fapte = {}
    if len(sys.argv) > 1:
        vrute = {x[4] for x in r if not x[4].startswith("=")}
        for l in open(sys.argv[1], encoding="utf8"):
            t = re.search(r'"titlu": "((?:[^"\\]|\\.)*)"', l[:400])
            if t and t[1] in vrute: d = json.loads(l); fapte[t[1]] = " ".join(s["titlu"] + " " + s["text"] for s in d["sectiuni"]) + d["titlu"]
    ies = []
    for i, (g, m, q, c, s) in enumerate(r, 1):
        rep, chei = q.split(" // "), c.split(" // "); assert len(rep) == len(chei), q
        if s.startswith("="):
            v = eval(s[1:], {"math": math, "statistics": statistics, "datetime": datetime}); sursa = "calcul: " + s[1:]
            if s != "=1": print(f"G-{i} {q[:70]} → {v}   cheie: {c}")
        else:
            sursa = "Wikipedia: " + s
            if fapte or len(sys.argv) > 1:
                t = fapte.get(s)
                if t is None: print(f"G-{i} FĂRĂ ARTICOL {s}"); sursa = "scris de om, neconfirmat automat"
                elif c != "-" and not all(all(potrivit(k, t)) for k in chei[-1:]): sursa = "scris de om, neconfirmat automat"; print(f"G-{i} NECONFIRMAT {q[:60]} | {c} | {s}")
        x = {"id": f"G-{i}", "grup": g, "materie": m, "intrebare": q, "raspuns_asteptat": c, "sursa": sursa if s != "=1" else "verificat de om"}
        if len(rep) > 1: x["replici"] = rep
        ies.append(x)
    json.dump(ies, open(D + "/generate.json", "w", encoding="utf8"), ensure_ascii=False, indent=0); print(len(ies), "întrebări")
