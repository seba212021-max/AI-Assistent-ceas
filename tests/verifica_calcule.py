"""Recalculează răspunsurile așteptate care sunt numere. Nu rulează aplicația. Utilizare: python3 tests/verifica_calcule.py"""
import math, struct
from datetime import datetime as D, timedelta as T, timezone as Z
from fractions import Fraction as F
from itertools import product

def integrala(f, a, b, n=20000):
    h = (b - a) / n
    return h / 3 * sum(f(a + i * h) * (1 if i in (0, n) else 4 if i % 2 else 2) for i in range(n + 1))
def ora(s, din, ore, la): return (D.fromisoformat(s).replace(tzinfo=Z(T(hours=din))) + T(hours=ore)).astimezone(Z(T(hours=la))).strftime("%d %H:%M")
def det(m): return sum(m[0][i] * (m[1][(i + 1) % 3] * m[2][(i + 2) % 3] - m[1][(i + 2) % 3] * m[2][(i + 1) % 3]) for i in range(3))
def arbori(n):
    # numără direct codurile Prüfer, fiecare corespunde unui singur arbore
    return sum(1 for _ in product(range(n), repeat=n - 2))
def balanta():
    st = {"K": 2, "Mn": 2, "O": 8, "H": 16, "Cl": 16}; dr = {"K": 2, "Mn": 2, "O": 8, "H": 16, "Cl": 2 + 4 + 10}
    return st == dr
def cautare(n): return n.bit_length()
r1, r2 = 2 + math.sqrt(3), 2 - math.sqrt(3)
zar = F(sum(a + b >= 10 for a, b in product(range(1, 7), repeat=2)), 36)
aabb = F(sum(set(x + y) == {0} for x in product((0, 1), repeat=2) for y in product((0, 1), repeat=2)), 16)

V = [  # (id, calculat, așteptat)
    (1, integrala(lambda x: x * math.exp(x), 0, 1), 1), (2, (math.sin(.01) - .01) / .01 ** 3, -1 / 6), (3, sum(len(set(str(n))) == 5 for n in range(10000, 100000)), 27216),
    (4, det([[1, 2, 3], [0, 1, 4], [5, 6, 0]]), 1), (5, r1 ** 3 + r2 ** 3, 52), (6, pow(7, 100, 5), 1), (7, math.log2(4) + math.log2(2), 3), (8, zar, F(1, 6)),
    (9, ((1 + 1e-6) ** (1 + 1e-6) - (1 - 1e-6) ** (1 - 1e-6)) / 2e-6, 1), (10, (1 + 1j) ** 10, 32j), (11, integrala(lambda x: x - x * x, 0, 1), 1 / 6), (12, abs(3 + 8 - 1) / 5, 2),
    (13, cautare(1_000_000), 20), (14, int("2AF", 16), 687), (16, 7 // 2 * 2.0, 6), (19, struct.pack("b", -5) == bytes([0b11111011]), True), (21, arbori(5), 125),
    (23, (math.sqrt(2 * 80 / 10), 10 * math.sqrt(2 * 80 / 10)), (4, 40)), (24, 12 / (1 / (1 / 6 + 1 / 3) + 4), 2), (25, 1 - 300 / 600, .5), (26, math.degrees(math.asin(1 / 1.5)), 41.8),
    (27, 1000 * 20 ** 2 / 100, 4000), (28, 6.62607e-34 * 2.99792e8 / 500e-9 / 1.602177e-19, 2.48), (29, .5 ** (24 / 8), .125), (30, (6371 / (6371 + 410)) ** 2, .885), (31, 2 * math.pi * math.sqrt(.5 / 200), .314),
    (32, (-math.log10(1e-3), -math.log10(1e-4)), (3, 4)), (33, 16 / 16 * 44, 44), (34, balanta(), True), (37, .5 * .082057 * 273.15, 11.2), (40, aabb, F(1, 16)), (72, ora("2027-01-10 14:00", 2, 0, 9), "10 21:00"),
    (74, 4 * 500000 / 100000, 20), (83, 121 / 1.21, 100), (84, 1000 * 1.1 ** 3, 1331), (85, (1.05 / 1.08 - 1) * 100, -2.8), (86, abs(-20 / 10), 2),
    ("S2-1", 300 / 4 * 7, 525), ("S2-2", 250 * .7 * .8, 140), ("S2-3", 390 / 100 * 6.5 * 7.5, 190), ("S2-4", (12 * 115 - 1200, (12 * 115 - 1200) / 1200), (180, .15)), ("S2-5", 2 * (4 + 5) * 2.5 * 2 / 10, 9),
    ("S2-6", ora("2027-01-10 22:45", 2, 7 + 40 / 60, 2), "11 06:25"), ("S2-7", ora("2027-01-10 23:30", 7, 11, 2), "11 05:30"), ("S2-8", 55 / 40 ** 2 < 35 / 30 ** 2, True), ("S2-9", 8.5 * 4 - 24, 10),
    ("S2-10", (2 * 3 * 30, 2 * 3 * 30 * 1.3), (180, 234)), ("S2-11", 20e9 * 8 / 100e6 / 60, 27), ("S2-12", 186 * 1.1 / 3, 68.2), ("S2-25", 7 * 8, 56)]

def egal(a, b):
    if isinstance(b, tuple): return all(map(egal, a, b))
    if isinstance(b, (str, bool)): return a == b
    return abs(a - b) <= .015 * max(1e-9, abs(b))
rele = [v for v in V if not egal(v[1], v[2])]
print(f"{len(V) - len(rele)} din {len(V)} răspunsuri numerice confirmate"); [print("DIFERIT", *v) for v in rele]
raise SystemExit(bool(rele))
