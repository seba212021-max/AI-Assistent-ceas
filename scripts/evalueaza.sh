#!/bin/sh
# Construiește lecțiile și rulează setul de întrebări. Utilizare: scripts/evalueaza.sh [alte.db,...]
cd "$(dirname "$0")/.." && mkdir -p build && T=Packages/AsistentKit/.build/release/asistent-tool
r() { if command -v swift >/dev/null 2>&1; then "$@"; else docker run --rm --network none -v "$PWD":"$PWD" -w "$PWD" swift:6.2-noble "$@"; fi; }
python3 scripts/ev.py > build/intrebari.tsv
python3 scripts/ev.py separat > build/separat.tsv
r $T verifica Continut/lectii && r $T lectii Continut/lectii build/start.db "$(date +%Y.%m.%d)" && r $T evalueaza "build/start.db${1:+,$1}" build/intrebari.tsv
echo "Setul separat, după care nu se reglează:"
r $T evalueaza "build/start.db${1:+,$1}" build/separat.tsv
# întrebări de cultură generală, doar când există și pachetul enciclopediei
if [ -n "$1" ]; then python3 scripts/ev.py enciclopedie > build/enciclopedie.tsv; r $T evalueaza "build/start.db,$1" build/enciclopedie.tsv; fi
