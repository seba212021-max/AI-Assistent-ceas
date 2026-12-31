"""Scrie tabelele din RAPORT_TESTE.md din rezultatele păstrate în Evaluare/teste. Utilizare: python3 tests/raport.py"""
import collections, json, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import noteaza
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); D = R + "/Evaluare/teste/"
def set_(n): return [json.loads(l) for l in open(D + n + ".jsonl", encoding="utf8")]
def pct(a, b): return f"{a} din {b} ({100 * a / b:.1f}%)".replace(".", ",") if b else "-"
def tabel(cap, r): return "\n".join(["| " + " | ".join(cap) + " |", "| " + " | ".join("---" if i == 0 else "---:" if c not in ("Întrebare", "Răspuns", "Sursa", "Cauza", "Ce lipsește", "Așteptat") else "---" for i, c in enumerate(cap)) + " |"] + ["| " + " | ".join(str(x).replace("|", "/").replace("\n", " ⏎ ") for x in y) + " |" for y in r])
A = {str(x["id"]): x for f in ("intrebari_dificile", "intrebari_dificile_2") for x in json.load(open(f"{R}/tests/{f}.json", encoding="utf8"))}
note = {}
for l in open(D + "note.tsv", encoding="utf8"):
    if l.strip() and l[0] != "#": p = l.rstrip("\n").split("\t"); note[p[0]] = ([int(x) for x in p[1:5]], p[5], p[6])
def om(i): return note.get(i, ([2, 2, 2, 2], "", ""))
def bloc(t, nume, text):
    a, b = f"<!-- {nume} -->", f"<!-- /{nume} -->"; assert a in t, nume; return t[:t.index(a) + len(a)] + "\n" + text + "\n" + t[t.index(b):]

t = open(R + "/RAPORT_TESTE.md", encoding="utf8").read(); primele = {}
for x in set_("set12"): primele.setdefault(x["id"].split("#")[0], x)
# seturile 1 și 2, notate de om
pe = collections.OrderedDict()
for i, x in A.items(): pe.setdefault(("Setul 2: " if i[0] == "S" else "") + x["materie"], []).append(i)
r = [[m, pct(sum(om(i)[0][0] == 2 for i in v), len(v))] + [f"{sum(om(i)[0][k] for i in v) / len(v):.2f}".replace(".", ",") for k in range(4)] for m, v in pe.items()]
s1, s2 = [i for i in A if i[0] != "S"], [i for i in A if i[0] == "S"]
for n, v in (("**Setul 1**", s1), ("**Setul 2**", s2), ("**Total**", list(A))): r.append([n, "**" + pct(sum(om(i)[0][0] == 2 for i in v), len(v)) + "**"] + [f"{sum(om(i)[0][k] for i in v) / len(v):.2f}".replace(".", ",") for k in range(4)])
t = bloc(t, "materii", tabel(["Materia", "Corecte", "Corectitudine", "Fidelitate", "Română", "Claritate"], r))
t = bloc(t, "sub2", tabel(["Nr.", "Întrebare", "Note", "Cauza", "Ce lipsește"], [[i, A[i]["intrebare"][:110], " / ".join(map(str, n[0])), n[1], n[2]] for i, n in note.items()]))
# seturile cu cheie
def grupe(n, camp):
    g = collections.OrderedDict()
    for x in set_(n):
        q, v = noteaza.nota(x)
        if v is not None: g.setdefault(q[camp], []).append(v)
    return g
NUME = {"S": "Școală și facultate", "V": "Probleme din viața reală", "C": "Conversații (fiecare replică)", "D": "Formulări dificile", "N": "Fără răspuns sau premise false", "R": "Întrebări noi"}
gata = [n for n in ("generate", "noi", "lucru", "variante", "secret", "secret2") if os.path.exists(D + n + ".jsonl")]
TIT = {"generate": "275 scrise pentru audit", "noi": "100 noi, după reparații", "lucru": "160 de lucru (L)", "variante": "308 variante (P)", "secret": "Primul set secret (X), o singură rulare", "secret2": "**Al doilea set secret (Y), o singură rulare**"}
r = []
for n in gata:
    g = grupe(n, "grup"); tot = sum(g.values(), [])
    if len(g) > 1: r += [[TIT[n], NUME[k], pct(sum(x == 2 for x in v), len(v)), sum(x == 1 for x in v), sum(x == 0 for x in v)] for k, v in g.items()]
    r.append([TIT[n], "**total**", "**" + pct(sum(x == 2 for x in tot), len(tot)) + "**", sum(x == 1 for x in tot), sum(x == 0 for x in tot)])
t = bloc(t, "chei", tabel(["Setul", "Felul", "Corecte", "Pe jumătate", "Greșite"], r))
g = collections.OrderedDict()
for n in gata:
    for k, v in grupe(n, "materie").items(): g.setdefault(k, {})[n] = v
t = bloc(t, "materii2", tabel(["Materia"] + [TIT[n].replace("*", "") for n in gata], [[k] + [f"{sum(x == 2 for x in v[n])}/{len(v[n])}" if n in v else "" for n in gata] for k, v in sorted(g.items())]))
# 20 de răspunsuri la întâmplare; sămânța e fixată înainte de a vedea răspunsurile
toate = [("set12", x) for x in set_("set12")] + [(n, x) for n in gata if not n.startswith("secret") for x in set_(n)]
r = []
for n, x in random.Random(20261231).sample(toate, 20):
    if n == "set12": i = x["id"].split("#")[0]; v = f"{om(i)[0][0]} (om)"; a = A[i]["raspuns_asteptat"]
    else: q, v = noteaza.nota(x); a = q["raspuns_asteptat"]; v = "citit de om" if v is None else v
    s = "calcul" if x["fel"] == "calcul" else (x.get("pasaje") or [{}])[0].get("titlu", "") if x["fel"] in ("sursă", "nesigur") else x["fel"]
    r.append([x["id"], x["intrebare"], a, s, x["ecran"][:900], v])
t = bloc(t, "mostre", tabel(["Nr.", "Întrebare", "Așteptat", "Sursa", "Răspuns", "Nota"], r))
open(R + "/RAPORT_TESTE.md", "w", encoding="utf8").write(t)
print(t[:200])
