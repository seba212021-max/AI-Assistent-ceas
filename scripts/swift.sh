#!/bin/sh
# Rulează Swift Package Manager; folosește Docker dacă nu există swift local.
R="$(cd "$(dirname "$0")/.." && pwd)"
if command -v swift >/dev/null 2>&1; then cd "$R/Packages/AsistentKit" && exec swift "$@"; fi
exec docker run --rm --network none -v "$R":"$R" -w "$R/Packages/AsistentKit" swift:6.2-noble swift "$@"
