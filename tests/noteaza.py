"""Notează automat răspunsurile la întrebările cu cheie (tests/generate.json, tests/secrete.json).

Utilizare: python3 tests/noteaza.py rezultate.jsonl [--greseli]
2 = toată cheia e în răspuns; 1 = o parte sau „nu am un răspuns sigur”; 0 = restul. La „-” se cere refuz. Rândurile cu „*” se citesc de om.
Nota automată e doar un filtru: răspunsurile cu 0 și 1 și un eșantion din cele cu 2 se citesc.
"""
import collections, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from genereaza import potrivit
D = os.path.dirname(os.path.abspath(__file__))
T = {x["id"]: x for f in ("generate", "noi", "secrete", "lucru", "variante", "secrete2") if os.path.exists(f"{D}/{f}.json") for x in json.load(open(f"{D}/{f}.json", encoding="utf8"))}
def nota(x):
    b, _, k = x["id"].partition("#"); t = T[b]; chei = t["raspuns_asteptat"].split(" // "); c = chei[int(k or 1) - 1] if len(chei) > 1 else chei[0]
    refuz, text = x["fel"] in ("nu știu", "mesaj"), x["ecran"] + "\n" + "\n".join(x.get("pasi") or [])
    if c == "*": return t, None if x["fel"] != "nu știu" else 0
    if c.startswith("-") and x["fel"] == "nu știu": return t, 2
    p = potrivit(c.lstrip("-").lstrip("/"), text) if c != "-" else [refuz]
    if c == "-": return t, 2 if refuz else 1 if x["fel"] == "nesigur" else 0
    n = 2 if all(p) else 1 if any(p) else 0
    return t, min(n, 1) if x["fel"] == "nesigur" else n
if __name__ == "__main__":
    pe = collections.defaultdict(list)
    for l in open(sys.argv[1], encoding="utf8"):
        x = json.loads(l); t, n = nota(x); pe[t["grup"], t["materie"]].append((n, x, t))
    grup = collections.defaultdict(list)
    for (g, m), v in sorted(pe.items()):
        a = [n for n, _, _ in v if n is not None]; grup[g] += a
        print(f"{g} {m:28} {sum(a)}/{2 * len(a)}  corecte {sum(n == 2 for n in a)}/{len(a)}" + (f", de citit {len(v) - len(a)}" if len(v) > len(a) else ""))
    for g, a in grup.items(): print(f"== {g}: corecte {sum(n == 2 for n in a)}/{len(a)} ({100 * sum(n == 2 for n in a) // max(1, len(a))}%), punctaj {sum(a)}/{2 * len(a)}")
    a = sum(grup.values(), []); print(f"== TOTAL corecte {sum(n == 2 for n in a)}/{len(a)} ({100 * sum(n == 2 for n in a) / len(a):.1f}%)")
    if "--greseli" in sys.argv:
        for v in pe.values():
            for n, x, t in v:
                if n != 2: print(f"[{n}] {x['id']} {x['fel']} | {x['intrebare'][:90]} → {x['ecran'][:230]!r} | {t['raspuns_asteptat']}")
