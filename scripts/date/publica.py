"""Publică pachete de date în GitHub Releases (eticheta „date”): bucăți mici, SHA-256, manifest pus ultimul.

Utilizare: publica.py <pachete.json> [--uscat folder]
pachete.json: {"pachete": [{"id","nume","fel": "model|date|noutati","versiune","descriere","recomandat","fisier"}], "noutati": [...], "sterge": ["id", ...], "pastreaza": [fișiere puse lângă pachete, pentru rularea următoare]}
Bucățile au numele „id@versiune.NNN”, deci o versiune nouă nu atinge bucățile celei vechi: un ceas aflat la jumătatea descărcării nu e stricat.
Cu --uscat scrie bucățile și manifestul într-un folder, fără să publice (pentru teste).
"""
import datetime, hashlib, json, os, shutil, subprocess, sys, time
DEPOZIT = os.environ.get("GITHUB_REPOSITORY", "seba212021-max/AI-Assistent-ceas"); ETICHETA = "date"; BUCATA = int(os.environ.get("ASISTENT_BUCATA", 32 * 1024 * 1024)); SCHEMA = 1   # Pachet.schema
BAZA = os.environ.get("ASISTENT_BAZA") or f"https://github.com/{DEPOZIT}/releases/download/{ETICHETA}/"

def gh(*a, ok=True):
    for k in range(4):
        r = subprocess.run(["gh", "api", *a], capture_output=True, text=True)
        if r.returncode == 0: return json.loads(r.stdout) if r.stdout.strip() else {}
        if "404" in r.stderr and not ok: return None
        if "already_exists" in r.stdout + r.stderr: return None
        time.sleep(2 ** k)
    sys.exit(f"GitHub: {r.stderr[-400:]} {r.stdout[-400:]}")

def imparte(p, folder):
    """Taie fișierul; întoarce intrarea din manifest și căile bucăților."""
    tot, parti, cai, n = hashlib.sha256(), [], [], 0
    with open(p["fisier"], "rb") as f:
        while d := f.read(BUCATA):
            tot.update(d); nume = f"{p['id']}@{p['versiune']}.{n:03}"; c = os.path.join(folder, nume)
            with open(c, "wb") as o: o.write(d)
            parti.append({"url": BAZA + nume.replace("@", "%40"), "octeti": len(d), "sha256": hashlib.sha256(d).hexdigest()}); cai.append(c); n += 1
    return {"id": p["id"], "nume": p["nume"], "fel": p["fel"], "versiune": p["versiune"], "descriere": p.get("descriere", ""), "octeti": os.path.getsize(p["fisier"]),
            "sha256": tot.hexdigest(), "recomandat": p.get("recomandat", True), "parti": parti, "schema": p.get("schema", SCHEMA)}, cai

def main():
    conf = json.load(open(sys.argv[1], encoding="utf8")); uscat = sys.argv[3] if len(sys.argv) > 3 and sys.argv[2] == "--uscat" else None
    lucru = uscat or "build/parti"; os.makedirs(lucru, exist_ok=True)
    m = {"schema": 1, "data": "", "pachete": [], "noutati": []}; r = None; active = {}
    if not uscat:
        r = gh(f"repos/{DEPOZIT}/releases/tags/{ETICHETA}", ok=False) or gh(f"repos/{DEPOZIT}/releases", "-f", f"tag_name={ETICHETA}", "-f", "name=Date pentru Asistent", "-F", "prerelease=true",
              "-f", "body=Fișiere descărcate de aplicație, pe bucăți. Nu se instalează de mână. Sursele și licențele: DATE.md")
        pag = 1
        while l := gh(f"repos/{DEPOZIT}/releases/{r['id']}/assets?per_page=100&page={pag}"): active.update({a["name"]: a for a in l}); pag += 1
        if "manifest.json" in active: m = json.loads(subprocess.run(["curl", "-sSfL", BAZA + "manifest.json"], capture_output=True, text=True, check=True).stdout)
    nume = lambda s: s.replace("@", ".")   # GitHub schimbă @ în . la încărcare
    vechi = {x["id"]: x for x in m["pachete"]}
    for p in conf.get("pachete", []):
        intrare, cai = imparte(p, lucru)
        for x, c in zip(intrare["parti"], cai):
            n = nume(os.path.basename(c)); x["url"] = BAZA + n
            if uscat: os.rename(c, os.path.join(lucru, n)); continue
            if n in active and active[n]["size"] == x["octeti"] and (active[n].get("digest") or "").endswith(x["sha256"]): os.remove(c); continue
            if n in active: gh("-X", "DELETE", f"repos/{DEPOZIT}/releases/assets/{active[n]['id']}")
            a = gh("-X", "POST", f"https://uploads.github.com/repos/{DEPOZIT}/releases/{r['id']}/assets?name={n}", "-H", "Content-Type: application/octet-stream", "--input", c)
            if not a or a["size"] != x["octeti"] or (a.get("digest") and not a["digest"].endswith(x["sha256"])): sys.exit(f"bucata {n} nu a ajuns întreagă")
            os.remove(c); print(n, x["octeti"], flush=True)
        vechi[p["id"]] = intrare
    for i in conf.get("sterge", []): vechi.pop(i, None)
    m["data"] = datetime.date.today().isoformat(); m["pachete"] = list(vechi.values())
    vz = {(x["data"], x["titlu"]) for x in conf.get("noutati", [])}
    m["noutati"] = (conf.get("noutati", []) + [x for x in m["noutati"] if (x["data"], x["titlu"]) not in vz])[:60]
    c = os.path.join(lucru, "manifest.json")
    json.dump(m, open(c, "w", encoding="utf8"), ensure_ascii=False, separators=(",", ":"))
    if uscat: return print("scris în", uscat)
    for f in conf.get("pastreaza", []):
        n = os.path.basename(f)
        if n in active: gh("-X", "DELETE", f"repos/{DEPOZIT}/releases/assets/{active.pop(n)['id']}")
        gh("-X", "POST", f"https://uploads.github.com/repos/{DEPOZIT}/releases/{r['id']}/assets?name={n}", "-H", "Content-Type: application/octet-stream", "--input", f)
    # manifestul nou se încarcă sub alt nume și e redenumit, ca să lipsească cât mai puțin
    if "manifest.nou.json" in active: gh("-X", "DELETE", f"repos/{DEPOZIT}/releases/assets/{active['manifest.nou.json']['id']}")
    a = gh("-X", "POST", f"https://uploads.github.com/repos/{DEPOZIT}/releases/{r['id']}/assets?name=manifest.nou.json", "-H", "Content-Type: application/json", "--input", c)
    if "manifest.json" in active: gh("-X", "DELETE", f"repos/{DEPOZIT}/releases/assets/{active['manifest.json']['id']}")
    gh("-X", "PATCH", f"repos/{DEPOZIT}/releases/assets/{a['id']}", "-f", "name=manifest.json")
    # bucățile versiunilor scoase din manifest se șterg abia după o săptămână, ca descărcările începute să se poată termina
    folosite = {x["url"].rsplit("/", 1)[1] for p in m["pachete"] for x in p["parti"]}; acum = datetime.datetime.now(datetime.timezone.utc)
    for n, x in active.items():
        if not n.startswith("manifest") and not n.startswith("anterior") and n not in folosite and (acum - datetime.datetime.fromisoformat(x["created_at"].replace("Z", "+00:00"))).days >= 7:
            gh("-X", "DELETE", f"repos/{DEPOZIT}/releases/assets/{x['id']}"); print("șters", n)
    print("publicat", len(m["pachete"]), "pachete")
main()
