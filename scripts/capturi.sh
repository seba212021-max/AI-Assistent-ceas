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
for s in ${SCENE:-acasa raspuns calcul nustiu lectie sursa materii clase quiz bac carduri formule cronologie istoric favorite date date-pachete date-progres setari diagnostic orb-asteapta orb-cauta orb-gandeste orb-raspunde orb-nuStie orb-actualizeaza}; do
  k=$((k+1)); LIM=90 sim launch --terminate-running-process "$W" $ID -ecran "$s" >/dev/null || { say "$s: lansare eșuată"; continue; }
  sleep 5; sim io "$W" screenshot "$OUT/$(printf %02d $k)-$s.png" >/dev/null 2>&1 && say "$s" || say "$s: captură eșuată"
done
# aceleași ecrane cu textul cel mai mare din setările obișnuite
if [ -z "${SCENE:-}" ] && LIM=60 sim ui "$W" content_size extra-extra-extra-large; then
  for s in acasa raspuns lectie quiz date-pachete setari; do
    LIM=90 sim launch --terminate-running-process "$W" $ID -ecran "$s" >/dev/null || { say "mare-$s: lansare eșuată"; continue; }
    sleep 5; sim io "$W" screenshot "$OUT/mare-$s.png" >/dev/null 2>&1 && say "mare-$s" || say "mare-$s: captură eșuată"
  done
  LIM=60 sim ui "$W" content_size large || true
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
