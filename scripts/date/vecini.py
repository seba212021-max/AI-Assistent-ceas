"""Scrie vecinii de sens ai rădăcinilor din lecții: „rădăcină vecin:asemănare ...”. Vectorii (word2vec, antrenați pe Wikipedia) rămân aici; pe ceas ajung doar listele.
Utilizare: vecini.py <vectori> <pachet lecții.db> <pachet wikipedia.db> <iesire.txt>"""
import sqlite3, sys
from gensim.models import KeyedVectors
import numpy as np
wv = KeyedVectors.load(sys.argv[1]); wv.fill_norms()
c = sqlite3.connect(sys.argv[2]); T = [t for (t,) in c.execute("SELECT termen FROM vocab WHERE nr<250") if t in wv and t.isalpha() and len(t) > 2]
M = np.stack([wv.get_vector(t, norm=True) for t in T])          # ținta trebuie să existe în lecții
Q = [w for w in wv.index_to_key[:45000] if w.isascii() and w.isalpha() and len(w) > 2]; n = 0
with open(sys.argv[4], "w") as o:
    for k in range(0, len(Q), 2000):
        q = Q[k:k + 2000]; s = np.stack([wv.get_vector(t, norm=True) for t in q]) @ M.T
        for w, r in zip(q, s):
            i = np.argsort(-r)[:9]; v = [(T[j], float(r[j])) for j in i if T[j] != w and r[j] >= .56][:6]
            if v: o.write(w + " " + " ".join(f"{a}:{round(b * 100)}" for a, b in v) + "\n"); n += 1
print(len(T), "ținte;", n, "rădăcini cu vecini")
