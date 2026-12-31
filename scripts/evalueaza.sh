#!/bin/sh
# Construiește lecțiile și rulează seturile de întrebări, în paralel. Utilizare: scripts/evalueaza.sh [alte.db,...]
cd "$(dirname "$0")/.." && mkdir -p build && T=Packages/AsistentKit/.build/release/asistent-tool; X=${1:-}
D=$PWD; [ -z "$X" ] || D=$(cd "$(dirname "${X%%,*}")" && pwd)
r() { if command -v swift >/dev/null 2>&1; then "$@"; else docker run --rm --network none -v "$PWD":"$PWD" ${X:+-v "$D":"$D"} -w "$PWD" swift:6.2-noble "$@"; fi; }
python3 scripts/ev.py > build/intrebari.tsv && python3 scripts/ev.py separat > build/separat.tsv && python3 scripts/ev.py enciclopedie > build/enciclopedie.tsv || exit 1
r $T verifica Continut/lectii && r $T lectii Continut/lectii build/start.db "$(date +%Y.%m.%d)" || exit 1
e() { r $T evalueaza "build/start.db$2" "build/$1.tsv" > "build/r_$3" 2>&1 || echo "EVALUAREA A EȘUAT: $3" >> "build/r_$3"; }
e intrebari "" intrebari & e separat "" separat &
if [ -n "$X" ]; then e separat ",$X" separat-ro & e enciclopedie ",$X" enciclopedie-ro & fi
wait
if [ -n "$X" ]; then e intrebari ",$X" intrebari-ro; fi
for x in intrebari separat ${X:+intrebari-ro separat-ro enciclopedie-ro}; do echo "== $x"; grep -v "^GREȘIT" "build/r_$x"; done
echo "Greșelile, pe rânduri: build/r_*. „separat” este setul după care nu se reglează."
! grep -l "A EȘUAT" build/r_* 2>/dev/null
