"""Frecvența rădăcinilor în Wikipedia română, ca fundal pentru lecții: un verb comun nu trebuie să cântărească precum un termen rar.
Utilizare: frecvente.py <pachet wikipedia.db> <iesire.txt> [câte=20000]"""
import sqlite3, sys
c = sqlite3.connect(f"file:{sys.argv[1]}?mode=ro", uri=True); k = int(sys.argv[3]) if len(sys.argv) > 3 else 20000
n = int(c.execute("SELECT val FROM meta WHERE cheie='pasaje'").fetchone()[0])
r = [(t, x) for t, x in c.execute("SELECT termen, nr FROM vocab ORDER BY nr DESC LIMIT ?", (k * 2,)) if t.isalpha() and t.isascii() and len(t) > 1][:k]
open(sys.argv[2], "w").write(f"{n}\n" + "\n".join(f"{t} {x}" for t, x in sorted(r)) + "\n"); print(n, len(r))
