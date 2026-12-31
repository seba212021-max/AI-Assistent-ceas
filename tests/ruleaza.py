"""Trece întrebări din tests/*.json prin același lanț ca aplicația: căutare → pasaje → model → răspuns. Rulează pe Linux, nu pe ceas.

Utilizare: python3 tests/ruleaza.py --id 87,94-97 --baze build/start.db[,wiki.db] --motor <evalueaza> --model <model.gguf> --iesire build/teste.jsonl
Notele se dau separat, citind răspunsurile; aici nu se compară nimic cu răspunsul așteptat.
"""
import argparse, json, os, re, resource, shutil, subprocess, sys
RAD = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
p = argparse.ArgumentParser(); [p.add_argument("--" + x) for x in ("baze", "motor", "model", "iesire")]; p.add_argument("--id", required=True); a = p.parse_args()
toate = {str(x["id"]): x for f in ("intrebari_dificile", "intrebari_dificile_2", "generate", "noi", "secrete", "lucru", "variante", "secrete2") if os.path.exists(f"{RAD}/tests/{f}.json") for x in json.load(open(f"{RAD}/tests/{f}.json", encoding="utf8"))}
if a.id in ("G", "R", "X", "L", "P", "Y"): a.id = ",".join(i for i in toate if i.startswith(a.id + "-"))   # tot setul generat sau cel secret
ales = []
for b in a.id.split(","):
    m = re.fullmatch(r"(\d+)-(\d+)", b); ales += [str(i) for i in range(int(m[1]), int(m[2]) + 1)] if m else [b]
def replici(x):
    """Dialogurile se despart în replici; o întrebare care doar conține un citat rămâne întreagă."""
    q = x["intrebare"]; g = re.findall(r"„([^”]+)”", q); rest = re.sub(r"„[^”]+”", "", q)
    return x.get("replici") or (g if g and not re.search(r"\?", rest) and (q.startswith(("„", "Dialog:"))) else [q])
baza = os.path.splitext(os.path.abspath(a.iesire))[0]; baze = ",".join(os.path.abspath(x) for x in a.baze.split(","))
with open(baza + ".intrari", "w", encoding="utf8") as f: [f.write(json.dumps({"id": i, "replici": replici(toate[i])}, ensure_ascii=False) + "\n") for i in ales]
def lant(*mai):
    c = [f"{RAD}/Packages/AsistentKit/.build/release/asistent-tool", "lant", baze, baza + ".intrari", *mai]
    if not shutil.which("swift"):
        v = sorted({RAD, *(os.path.dirname(x) for x in baze.split(","))}); c = ["docker", "run", "--rm", "--network", "none", *sum((["-v", f"{x}:{x}"] for x in v), []), "swift:6.2-noble", *c]
    return [json.loads(l) for l in subprocess.run(c, check=True, capture_output=True, text=True).stdout.splitlines()]
r = lant(); cap = {}
if a.model and any("mesaj" in x for x in r):
    esc = lambda s: s.replace("\\", "\\\\").replace("\n", "\\n").replace("\t", " ")
    with open(baza + ".tsv", "w", encoding="utf8") as f: [f.write("\t".join((x["id"], esc(x["sistem"]), esc(x["mesaj"]))) + "\n") for x in r if "mesaj" in x]
    s = subprocess.run([a.motor, a.model, baza + ".tsv", "768", "1", "120"], check=True, capture_output=True, text=True).stdout
    open(baza + ".model", "w", encoding="utf8").write(s); cap = {y["id"]: y for y in map(json.loads, s.splitlines()) if "id" in y}
    varf = next((y["varf_total_kb"] for y in map(json.loads, s.splitlines()) if "varf_total_kb" in y), None); r = lant(baza + ".model")
    for x in r:
        if y := cap.get(x["id"]): x.update(model_s=round(y["sp"] + y["sr"], 1), tokeni=y["tr"], memorie_model_mb=round(y["anon_kb"] / 1024), varf_cu_fisier_mb=round(varf / 1024) if varf else None)
with open(a.iesire, "w", encoding="utf8") as f:
    for x in r: x["asteptat"] = toate[x["id"].split("#")[0]]["raspuns_asteptat"]; f.write(json.dumps(x, ensure_ascii=False) + "\n")
print(len(r), "răspunsuri în", a.iesire)
