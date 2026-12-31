"""Descărcarea cap-coadă, cu fișiere adevărate, prin HTTP adevărat, cu codul din aplicație (`asistent-tool descarca`).

descarcare_reala.py <baza.db> [altă.db ...]   Prima bază este publicată în două versiuni.
Încearcă: 404, internet căzut la 10%, 50% și 99%, aplicație închisă în timpul descărcării, bucată stricată, spațiu insuficient,
bază pentru o aplicație mai nouă, actualizare, a doua verificare fără nimic de adus. La fiecare eșec datele vechi trebuie să rămână bune.
"""
import json, os, shutil, sqlite3, subprocess, sys, tempfile, time, urllib.request
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); L = tempfile.mkdtemp(prefix="descarcare-", dir=os.path.join(R, "build")); PORT = 8791; bune = rele = 0
UNEALTA = "Packages/AsistentKit/.build/release/asistent-tool"
CMD = [UNEALTA] if shutil.which("swift") else ["docker", "run", "--rm", "--name", "asistent-descarcare", "--network", "host", "-v", f"{R}:{R}", "-w", R, "swift:6.2-noble", UNEALTA]
def zi(ok, ce):
    global bune, rele
    bune += ok; rele += not ok; print("✓" if ok else "✗ GREȘIT:", ce, flush=True)
def publica(folder, pachete, bucata):
    c = os.path.join(L, "conf.json"); json.dump({"pachete": pachete}, open(c, "w"))
    subprocess.run([sys.executable, "scripts/date/publica.py", c, "--uscat", folder], cwd=R, check=True, stdout=subprocess.DEVNULL, env={**os.environ, "ASISTENT_BAZA": f"http://127.0.0.1:{PORT}/", "ASISTENT_BUCATA": str(bucata)})
class Server:
    def __init__(s, folder, *a): s.log = open(os.path.join(L, "server.log"), "w+"); s.p = subprocess.Popen([sys.executable, os.path.join(R, "tests/server_date.py"), folder, str(PORT), *map(str, a)], stdout=s.log)
    def __enter__(s):
        for _ in range(100):
            try: urllib.request.urlopen(f"http://127.0.0.1:{PORT}/manifest.json").read(); break
            except urllib.error.HTTPError: break
            except OSError: time.sleep(0.05)
        return s
    def __exit__(s, *x): s.p.kill(); s.p.wait()
    def cereri(s): return [l.split()[1] for l in open(s.log.name) if l.startswith("GET") and not l.startswith("GET manifest")]
def descarca(dosar, *extra, limita=None):
    try: r = subprocess.run([*CMD, "descarca", f"http://127.0.0.1:{PORT}/manifest.json", dosar, *map(str, extra)], cwd=R, capture_output=True, text=True, timeout=limita); return r.returncode, r.stdout + r.stderr
    except subprocess.TimeoutExpired:
        if CMD[0] == "docker": subprocess.run(["docker", "kill", "asistent-descarcare"], capture_output=True); time.sleep(0.5)
        return None, ""
def activ(dosar, id="proba0"):
    f = os.path.join(dosar, "activ.json"); return json.load(open(f)).get(id, {}).get("versiune") if os.path.exists(f) else None

baze = [os.path.abspath(x) for x in sys.argv[1:]]; pach = lambda v, **k: [{"id": f"proba{i}", "nume": f"Baza {i}", "fel": "date", "versiune": v, "fisier": b, **k} for i, b in enumerate(baze)]
marime = sum(map(os.path.getsize, baze)); bucata = max(200_000, marime // 40)
v1, v2, v3 = (os.path.join(L, x) for x in ("v1", "v2", "v3")); publica(v1, pach("1"), bucata); d = os.path.join(L, "Date"); os.makedirs(d)
b2 = os.path.join(L, "nou.db"); shutil.copy(baze[0], b2); q = sqlite3.connect(b2); q.execute("PRAGMA journal_mode=DELETE"); q.execute("UPDATE meta SET val='2' WHERE cheie='versiune'"); q.commit(); q.close()
b3 = os.path.join(L, "viitor.db"); shutil.copy(b2, b3); q = sqlite3.connect(b3); q.execute("UPDATE meta SET val='99' WHERE cheie='schema'"); q.commit(); q.close()
publica(v2, [{**pach("2")[0], "fisier": b2}, *pach("1")[1:]], bucata); publica(v3, [{**pach("3")[0], "fisier": b3}, *pach("1")[1:]], bucata)
gol = os.path.join(L, "gol"); os.makedirs(gol)
with Server(gol): c, t = descarca(d); zi(c not in (0, None) and activ(d) is None, "lista lipsește (404): eroare, nimic instalat")
with Server(v1) as s: c, t = descarca(d, 1000); zi(c == 3 and "Not enough space" in t and not s.cereri(), "spațiu insuficient: spune cât lipsește și nu descarcă nimic")
tot = sum(len(x["parti"]) for x in json.load(open(os.path.join(v1, "manifest.json")))["pachete"])
for p in (10, 50, 99):
    d = os.path.join(L, f"Date{p}"); os.makedirs(d)
    with Server(v1, "--pica", p) as s: c, t = descarca(d); prima = len(s.cereri()); zi(c == 3 and "interrupted" in t and activ(d, f"proba{len(baze) - 1}") is None, f"internet căzut la {p}%: {prima} din {tot} bucăți ajunse, eroare clară")
    with Server(v1) as s: c, t = descarca(d); n = len(s.cereri()); zi(c == 0 and t.count("sumă corectă") == len(baze) and n == tot - prima, f"  reluare: doar celelalte {n} bucăți, sumele corecte")
with Server(v1) as s: c, t = descarca(d); zi(c == 0 and not s.cereri(), "a doua verificare: nimic de adus")
with Server(v2, "--strica", "003") as s: c, t = descarca(d); zi(c == 3 and "damaged" in t and activ(d) == "1", "bucată stricată: refuzată de 3 ori, versiunea 1 rămâne activă")
with Server(v2, "--rata", os.path.getsize(b2) / 20) as s: c, t = descarca(d, limita=6); print("  ", c, len(s.cereri()), "bucăți ajunse", t[-200:]); zi(c is None and activ(d) == "1", "aplicație închisă în timpul actualizării: versiunea 1 rămâne activă")
with Server(v2) as s: c, t = descarca(d); zi(c == 0 and activ(d) == "2" and t.count("sumă corectă") == len(baze) and len(os.listdir(os.path.join(d, "Pachete"))) == len(baze), f"actualizare terminată cu {len(s.cereri())} bucăți; versiunea veche a dispărut")
with Server(v3) as s: c, t = descarca(d); zi(c == 3 and "newer version of the app" in t and activ(d) == "2", "bază pentru o aplicație mai nouă: mesaj clar, versiunea 2 rămâne activă")
antete = {l.split("antete:")[1].strip() for l in open(os.path.join(L, "server.log")) if "antete:" in l}; print("antetele trimise de aplicație:", antete)
print(f"{bune} bune, {rele} greșite; {marime} octeți în {len(baze)} baze"); shutil.rmtree(L); sys.exit(rele > 0)
