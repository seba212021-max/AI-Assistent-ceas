#!/bin/bash
# Testele de interfață în simulatorul de 46 mm. Utilizare: butoane.sh <DerivedData> <folder rezultate>
set -euo pipefail
DD="$1"; OUT="$2"; mkdir -p "$OUT"; N="Apple Watch Series 10 (46mm)"
W=$(xcrun simctl list devices available -j | python3 -c "
import json,sys
d=json.load(sys.stdin)['devices']; r=sorted((k,x['udid']) for k in d for x in d[k] if x['name']==sys.argv[1]); print(r[-1][1] if r else '')" "$N")
if [ -z "$W" ]; then T=$(xcrun simctl list devicetypes | grep -F "$N" | sed -E 's/.*\((com[^)]*)\).*/\1/' | head -1); W=$(xcrun simctl create "$N" "$T" | tail -1); fi
xcrun simctl boot "$W" || true
xcodebuild -project App/Asistent.xcodeproj -scheme AsistentWatch -configuration Release -destination "id=$W" -derivedDataPath "$DD" ARCHS=arm64 CODE_SIGN_IDENTITY=- build-for-testing 2>&1 | grep -E "error|warning: unre|BUILD|TEST" | tail -30
# numai în varianta de simulator: adresa locală, fără HTTPS, a serverului de probă
plutil -insert NSAppTransportSecurity -json '{"NSAllowsLocalNetworking":true}' "$DD/Build/Products/Release-watchsimulator/AsistentWatch.app/Info.plist"
M=$(python3 -c "import json;print(sum(p['octeti'] for p in json.load(open('build/proba/manifest.json'))['pachete']))")
python3 tests/server_date.py build/proba 8790 --rata $((M / 90)) > "$OUT/server.txt" & SRV=$!
# FIRE=1, pentru depanare (oprește aplicația câte o clipă, deci nu e pornit de obicei): din 10 în 10 secunde, ce face firul principal al aplicației; așa se vede unde stă, dacă se blochează
PRO=; if [ -n "${FIRE:-}" ]; then mkdir -p "$OUT/fire"
( set +e; while sleep 9; do P=$(pgrep -f 'AsistentWatch.app/AsistentWatch' | head -1); [ -n "$P" ] && sample "$P" 1 -mayDie 2>/dev/null | sed -n '/Call graph/,/Total number/p' | head -260 | cut -c1-260 > "$OUT/fire/$(date +%H%M%S).txt"; done ) & PRO=$!; fi
trap 'kill $SRV $PRO 2>/dev/null || true' EXIT
xcrun simctl bootstatus "$W" -b >/dev/null
set +e
xcodebuild -project App/Asistent.xcodeproj -scheme AsistentWatch -configuration Release -destination "id=$W" -derivedDataPath "$DD" -resultBundlePath "$OUT/teste.xcresult" test-without-building > "$OUT/jurnal.txt" 2>&1; R=$?
set -e
grep -E "Test Case|error:|Executed|\*\*" "$OUT/jurnal.txt" | sed "s|$PWD/||" | tee "$OUT/rezultat.txt" | tail -80
xcrun xcresulttool export attachments --path "$OUT/teste.xcresult" --output-path "$OUT/poze" >/dev/null 2>&1 || true
mv "$OUT/teste.xcresult" "$DD/" 2>/dev/null || true
exit $R
