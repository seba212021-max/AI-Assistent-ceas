#!/bin/bash
# Pornește aplicația în simulatorul de 46 mm și salvează capturi. Utilizare: capturi.sh <DerivedData> <folder>
set -euo pipefail
DD="$1"; OUT="$2"; mkdir -p "$OUT"; ID=ro.asistent.ceas.watchkitapp; N="Apple Watch Series 10 (46mm)"
T0=$(date +%s); say() { echo "[$(( $(date +%s) - T0 ))s] $*"; }
sim() { local l="${LIM:-60}"; perl -e 'alarm shift; exec @ARGV' "$l" xcrun simctl "$@"; }
W=$(xcrun simctl list devices available -j | python3 -c "
import json,sys
d=json.load(sys.stdin)['devices']; r=sorted((k,x['udid']) for k in d for x in d[k] if x['name']==sys.argv[1]); print(r[-1][1] if r else '')" "$N")
if [ -z "$W" ]; then T=$(xcrun simctl list devicetypes | grep -F "$N" | sed -E 's/.*\((com[^)]*)\).*/\1/' | head -1); W=$(xcrun simctl create "$N" "$T" | tail -1); fi
say "$N $W"; sim boot "$W" || true; LIM=420 sim bootstatus "$W" -b >/dev/null || say "bootstatus a expirat"
LIM=180 sim install "$W" "$DD/Build/Products/Release-watchsimulator/AsistentWatch.app"
for k in 1 2 3; do LIM=200 sim launch "$W" $ID >/dev/null && break; say "prima lansare a expirat ($k)"; done
sleep 12; k=0
for s in ${SCENE:-acasa raspuns calcul nustiu lectie sursa materii clase quiz bac carduri formule cronologie istoric favorite statistici bunvenit nesigur urgenta date setari diagnostic orb-asteapta orb-cauta orb-gandeste orb-raspunde orb-nuStie orb-actualizeaza}; do
  k=$((k+1)); LIM=90 sim launch --terminate-running-process "$W" $ID -ecran "$s" >/dev/null || { say "$s: lansare eșuată"; continue; }
  sleep 5; sim io "$W" screenshot "$OUT/$(printf %02d $k)-$s.png" >/dev/null 2>&1 && say "$s" || say "$s: captură eșuată"
done
# aceleași ecrane cu textul cel mai mare din setările obișnuite
if [ -z "${SCENE:-}" ]; then
  for s in acasa raspuns lectie quiz bunvenit statistici setari; do
    LIM=90 sim launch --terminate-running-process "$W" $ID -ecran "$s" -text mare >/dev/null || { say "mare-$s: lansare eșuată"; continue; }
    sleep 5; sim io "$W" screenshot "$OUT/mare-$s.png" >/dev/null 2>&1 && say "mare-$s" || say "mare-$s: captură eșuată"
  done
fi
# 50 de întrebări la rând, cu memoria și timpii; apoi modelul adevărat, dacă e dat în MODEL_PROBA
proba() {   # proba <nume> [cale model]
  local F; F="$(sim get_app_container "$W" $ID data)/Library/Application Support/proba.json"; [ -f "$F" ] && mv "$F" "$F.vechi"
  LIM=90 sim launch --terminate-running-process "$W" $ID -ecran proba ${2:+-model "$2"} >/dev/null
  for _ in $(seq 160); do grep -q '"gata"' "$F" 2>/dev/null && break; sleep 3; done
  sim io "$W" screenshot "$OUT/proba-$1.png" >/dev/null 2>&1 || true
  python3 - "$F" "$1" "$OUT/proba-$1.txt" <<'PY'
import json, sys
r = json.load(open(sys.argv[1])); t = [f"{x['pas']}: {x['milisecunde']:.0f} ms, memorie {x['amprentaMB']:.1f} MB (cu fișierele mapate {x['rezidentaMB']:.1f} MB) {x['detaliu']}" for x in r]
open(sys.argv[3], "w").write("\n".join(t) + "\n"); print("\n".join(t)); p = {x["pas"]: x for x in r}
rau = [x["pas"] for x in r if "NU" in x["detaliu"]] + ([] if "gata" in p else ["nu s-a terminat"])
if "întrebarea 10" in p and "întrebarea 50" in p and p["întrebarea 50"]["amprentaMB"] > p["întrebarea 10"]["amprentaMB"] + 12: rau.append("memoria crește de la o întrebare la alta")
if sys.argv[2] == "model" and "model: răspuns" not in p: rau.append("modelul nu a răspuns")
sys.exit("PROBLEME: " + "; ".join(rau) if rau else 0)
PY
}
if [ -z "${SCENE:-}" ]; then proba fara; [ -z "${MODEL_PROBA:-}" ] || proba model "$MODEL_PROBA"; fi
# descărcare adevărată în simulator: server local, fișiere adevărate, internet încet, aplicația închisă la jumătate
if [ -n "${DATE_PROBA:-}" ]; then
  A="http://127.0.0.1:8790/manifest.json"; M=$(python3 -c "import json,sys;print(sum(p['octeti'] for p in json.load(open(sys.argv[1]))['pachete']))" "$DATE_PROBA/manifest.json")
  python3 tests/server_date.py "$DATE_PROBA" 8790 --rata $((M / 50)) > "$OUT/server.txt" & SRV=$!
  for _ in $(seq 60); do curl -s -o /dev/null -r 0-0 "$A" && break; sleep 1; done; say "serverul de probă răspunde"
  foto() { sim io "$W" screenshot "$OUT/descarcare-$1.png" >/dev/null 2>&1 && say "descarcare-$1" || say "descarcare-$1: captură eșuată"; }
  LIM=90 sim launch --terminate-running-process "$W" $ID -ecran date-real -adresa "$A" >/dev/null
  CD=$(sim get_app_container "$W" $ID data); AJ="$CD/Library/Application Support/Asistent"
  # se închide aplicația abia după ce a lipit primele bucăți; pe un runner încet, pornirea poate dura minute întregi
  T0=$(date +%s); for _ in $(seq 180); do [ -f "$AJ/manifest.json" ] && break; sleep 1; done; say "lista de pachete a ajuns după $(($(date +%s) - T0)) s"
  for _ in $(seq 120); do grep -qsE '"lipite":([3-9]|1[0-9])' "$AJ"/Descarcari/*/stare.json && break; sleep 1; done; foto 1-in-curs
  [ ! -f "$AJ/activ.json" ] || say "atenție: descărcarea s-a terminat înainte de întrerupere"
  sim terminate "$W" $ID || true; sleep 3
  LIM=90 sim launch "$W" $ID -ecran date -adresa "$A" >/dev/null; sleep 6; foto 2-dupa-repornire
  for _ in $(seq 60); do [ -f "$AJ/activ.json" ] && break; sleep 3; done; sleep 3; foto 3-gata
  kill $SRV; cat "$OUT/server.txt"
  # fără server: datele instalate rămân, iar butonul de actualizare spune ce s-a întâmplat
  LIM=90 sim launch --terminate-running-process "$W" $ID -ecran date-real -adresa "$A" >/dev/null; sleep 6; foto 4-fara-internet
  LIM=90 sim launch --terminate-running-process "$W" $ID -ecran diagnostic >/dev/null; sleep 5; foto 5-diagnostic
  [ -f "$AJ/activ.json" ] || { say "descărcarea nu a instalat nimic"; find "$AJ" -type f | head -20; }
  python3 - "$AJ" "$DATE_PROBA/manifest.json" <<'PY' | tee "$OUT/descarcare.txt"
import hashlib, json, os, sys
c = sys.argv[1] + "/activ.json"; a = json.load(open(c)) if os.path.exists(c) else {}; m = json.load(open(sys.argv[2])); ok = True
for p in m["pachete"]:
    f = os.path.join(sys.argv[1], "Pachete", a.get(p["id"], {}).get("fisier", "-")); s = hashlib.sha256(open(f, "rb").read()).hexdigest() if os.path.exists(f) else "lipsește"
    ok &= s == p["sha256"]; print(p["id"], p["versiune"], p["octeti"], "octeți", len(p["parti"]), "bucăți", s, "CORECT" if s == p["sha256"] else "GREȘIT")
t = [(os.path.getsize(os.path.join(d, x)), os.path.relpath(os.path.join(d, x), sys.argv[1])) for d, _, l in os.walk(sys.argv[1]) for x in l]
print("pe ceas, în Application Support:", sum(n for n, _ in t), "octeți"); [print("  ", n, x) for n, x in sorted(t, reverse=True)]
sys.exit(not ok)
PY
fi
find ~/Library/Logs/DiagnosticReports -name 'AsistentWatch*' 2>/dev/null | head -3 | while read -r f; do cp "$f" "$OUT/"; done
if ls "$OUT"/*.ips >/dev/null 2>&1; then echo "Aplicația s-a închis singură"; python3 - "$OUT"/*.ips <<'PY'
import json, sys
for f in sys.argv[1:]:
    d = json.loads(open(f).read().split("\n", 1)[1]); im = d["usedImages"]
    print(f, d["captureTime"], d.get("exception"), d.get("termination"), d.get("asi"))
    for t in d["threads"]:
        if t.get("triggered"):
            for x in t["frames"][:40]: print("  ", im[x["imageIndex"]].get("name"), x.get("symbol"), x.get("sourceFile", ""), x.get("sourceLine", ""))
PY
  exit 1; fi
[ "$(ls "$OUT"/*.png | wc -l)" -ge 5 ]
