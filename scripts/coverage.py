"""Scrie COVERAGE.md din lecțiile existente. Starea „complet” se pune doar manual, în COMPLETE, după compararea cu programa."""
import glob, re, collections
ROM = "V VI VII VIII IX X XI XII Facultate".split()
MATERII = ["Limba și literatura română", "Matematică", "Informatică", "Istorie", "Geografie", "Fizică", "Chimie", "Biologie", "Limba engleză", "Limba franceză", "Logică", "Psihologie", "Economie", "Filosofie", "Educație civică", "Arte vizuale", "Muzică", "Educație tehnologică", "Limba latină"]
d = collections.defaultdict(lambda: collections.defaultdict(lambda: collections.OrderedDict()))
cuv, intr = collections.Counter(), collections.Counter()
for f in sorted(glob.glob("Continut/lectii/*/*.txt")):
    m = c = k = ""
    for l in open(f, encoding="utf8"):
        if not l.startswith(("@", "#")): cuv[m, c] += len(re.findall(r"\w+", l)); intr[m, c] += l.startswith("? ")
        if l.startswith("@materie "): m = l[9:].strip()
        elif l.startswith("@clasa "): c = l[7:].strip()
        elif l.startswith("@capitol "): k = l[9:].strip()
        elif l.startswith("# "): d[m][c].setdefault(k, []).append(l[2:].strip())
n = sum(len(x) for a in d.values() for b in a.values() for x in b.values())
o = ["# Acoperirea conținutului", "", "Fișier generat cu `scripts/coverage.py` din lecțiile care există cu adevărat.", "",
     f"**Total: {n} de lecții** la clasele V-XII și facultate (introductiv). O lecție are explicație, definiții, un exemplu rezolvat, greșeli frecvente și 5 întrebări.", "",
     "**Logica, clasa a IX-a, este singura materie acoperită complet după programă.** Lecțiile acoperă toate conținuturile, trunchi comun și specialitate, din [proiectul de programă din 2025](https://www.edu.ro/sites/default/files/_fi%C8%99iere/Minister/2025/programe_scolare_cons_pub/Logica_TC_CS_IX.pdf). Varianta aprobată prin Ordinul 6930/2025 nu a putut fi descărcată, deci nu a fost comparată.", "",
     "",
     "La celelalte materii de clasa a IX-a, lecțiile au fost comparate cu [proiectele de programă din 2025](https://www.edu.ro/cons_pub_programe_scolare_liceu), doar pentru trunchiul comun:", "",
     "| Materie, clasa a IX-a | Ce lipsește din trunchiul comun |", "| --- | --- |",
     "| Istorie | fiecare temă are o lecție; Renașterea și Reforma sunt la clasele a X-a și a VI-a |",
     "| Geografie | fiecare domeniu are o lecție; lipsesc aplicațiile practice și hazardele biologice |",
     "| Biologie | fiecare domeniu are o lecție; partea de specialitate este acoperită parțial |",
     "| Fizică | fiecare domeniu are o lecție; lipsesc lucrările de laborator |",
     "| Chimie | variația caracterului metalic este tratată doar pe scurt; gazul ideal este la fizică, clasa a X-a |",
     "| Matematică | geometria analitică este la clasa a X-a |",
     "| Limba și literatura română | fiecare temă găsită ca lipsă la comparație are acum o lecție |",
     "| Informatică | la mate-info, fiecare domeniu are o lecție, cu Python ca limbaj de bază |", "",
     "**Profilul matematică-informatică, clasele IX-XII**, comparat cu [programa de matematică](https://www.edu.ro/cons_pub_programe_scolare_liceu) și cu proiecțiile curriculare de fizică și informatică, tot în varianta din consultare:", "",
     "| Materie | Stare la mate-info |", "| --- | --- |",
     "| Matematică, IX-XII | fiecare capitol are cel puțin o lecție |",
     "| Informatică, IX | fiecare domeniu are o lecție |",
     "| Informatică, X-XII | proiecția dă doar teme mari; există grafuri, arbori, metode de programare, criptare, SQL, obiecte și o introducere în învățarea automată, plus NumPy și scikit-learn pe scurt |",
     "| Fizică, X-XII | proiecția dă doar teme mari; fiecare domeniu are o lecție și există lecții despre lucrări de laborator |", "",
     "Restul materiilor nu sunt complete. Clasa a IX-a are programe noi din anul școlar 2026-2027, iar lecțiile celorlalte materii urmează structura dinainte. Nicio lecție nu a fost verificată de un profesor.", "",
     "## Lecții pe materii și clase", "", "| Materie | " + " | ".join(ROM) + " |", "| --- |" + " ---: |" * len(ROM)]
extra = [m for m in d if m not in MATERII]
for m in MATERII + extra:
    if m in d and not any(c in d[m] for c in ROM): o.append(f"| {m} (fără clasă: {sum(len(x) for c in d[m].values() for x in c.values())} de lecții) |" + " - |" * len(ROM)); continue
    o.append(f"| {m} | " + " | ".join(str(sum(len(x) for x in d[m][c].values()) or "lipsă") if m in d else "lipsă" for c in ROM) + " |")
# Cât ar trebui: 10 lecții pentru fiecare oră pe săptămână din planul-cadru obișnuit (profil real). Este o măsură de volum, nu o comparație cu programa.
ORE = {"Limba și literatura română": "4 4 4 4 4 3 3 3", "Matematică": "4 4 4 4 4 4 4 4", "Informatică": "1 1 1 1 4 4 4 4", "Istorie": "2 1 1 2 2 1 1 1", "Geografie": "1 1 1 2 1 1 1 1", "Fizică": "0 2 2 2 3 3 3 3", "Chimie": "0 0 2 2 2 2 2 1", "Biologie": "1 2 2 1 2 2 1 1",
       "Limba engleză": "2 2 2 2 2 2 2 2", "Limba franceză": "2 2 2 2 2 1 1 1", "Logică": "0 0 0 0 1 0 0 0", "Psihologie": "0 0 0 0 0 1 0 0", "Economie": "0 0 0 0 0 0 1 0", "Filosofie": "0 0 0 0 0 0 0 1", "Educație civică": "1 1 1 1 0 0 0 0", "Arte vizuale": "1 1 1 1 0 0 0 0", "Muzică": "1 1 1 1 0 0 0 0", "Educație tehnologică": "1 1 1 1 0 0 0 0", "Limba latină": "0 0 0 1 0 0 0 0"}
def nl(m, c): return sum(len(x) for x in d[m][c].values()) if m in d else 0
o += ["", "## Cuvinte și întrebări de quiz", "", "În fiecare căsuță: cuvinte / întrebări.", "", "| Materie | " + " | ".join(ROM) + " |", "| --- |" + " ---: |" * len(ROM)]
for m in MATERII + extra:
    if m in d and not any(c in d[m] for c in ROM): continue
    o.append(f"| {m} | " + " | ".join(f"{cuv[m, c]:,}".replace(",", ".") + f" / {intr[m, c]}" if cuv[m, c] else "lipsă" for c in ROM) + " |")
o += ["", "## Cât la sută este acoperit, estimat", "", "Metoda: pentru o oră pe săptămână din planul-cadru obișnuit (profil real) am socotit 10 lecții pe an. Procentul este numărul de lecții împărțit la cât ar trebui, cel mult 100. **Este o estimare a volumului, nu o comparație cu programa, capitol cu capitol.**", "",
      "| Materie | " + " | ".join(ROM[:8]) + " |", "| --- |" + " ---: |" * 8]
tot = collections.defaultdict(lambda: [0, 0])
for m in MATERII:
    r = []
    for c, h in zip(ROM, map(int, ORE[m].split())):
        if not h: r.append("nu se predă"); continue
        n0, t = min(nl(m, c), h * 10), h * 10; r.append(f"{100 * n0 // t}%"); z = tot["V-VIII" if ROM.index(c) < 4 else "IX-XII"]; z[0] += n0; z[1] += t
    o.append(f"| {m} | " + " | ".join(r) + " |")
fac = sum(nl(m, "Facultate") for m in d)
o += ["", "| Nivel | Lecții socotite / necesare | Acoperit |", "| --- | --- | ---: |"] + [f"| {k} | {a} / {b} | {100 * a // b}% |" for k, (a, b) in tot.items()] + [
    f"| Facultate, introductiv: 10 domenii, câte 30 de lecții | {fac} / 300 | {100 * fac // 300}% |", "| Legislație: articole din Constituție față de cele circa 6.300 de articole din actele cerute | 156 / 6.300 | 2% |"]
v = [nl(m, "Facultate") for m in d if d[m]["Facultate"]]
o += ["", "Unele materii nu se predau în toate clasele (de exemplu Logica, doar în a IX-a), deci „lipsă” nu înseamnă mereu o restanță.", "", "## Restul bazei de date", "",
      "| Parte | Stare |", "| --- | --- |", "| Facultate, introductiv | început: " + str(sum(sum(len(x) for x in d[m]["Facultate"].values()) for m in d)) + " de lecții la " + str(sum(1 for m in d if d[m]["Facultate"])) + " materii (cele 10 domenii cerute), între " + str(min(v)) + " și " + str(max(v)) + " pe materie |", "| Legislație: Constituția | toate cele 156 de articole (republicarea din 2003), copie de pe Wikisource, necomparată cu Monitorul Oficial |", "| Legislație: Codul civil, penal, de procedură, al muncii, rutier, fiscal, legile educației | lipsesc: portalul oficial legislatie.just.ro nu permite accesul automat |", "| Wikipedia în română, integral | extrasă (541.653 de articole din 01.12.2026; 9.349 pagini fără text au fost sărite); pachetul nu este publicat încă |", "| Wikipedia în engleză, articole esențiale | extrasă: 999 de articole din lista „Vital articles” nivelul 3 (48 MB); nepublicată |", "| Wikidata | inclusă în pachetul Wikipedia: date de naștere și deces, capitale, populații, autori etc. la 302.612 articole; licență CC0 |", "| Fun facts cu sursă (minimum 5.000) | 5.724 în aplicație, propoziții din Wikipedia în română cu linkul articolului; alese automat și verificate doar prin sondaj |", "| Evaluarea Națională | două lecții despre structura probelor și materia de gimnaziu de mai jos; fără subiecte rezolvate |", "| Bacalaureat | doar ce acoperă lecțiile IX-XII |", "", "## Lecțiile, pe capitole"]
for m in MATERII + extra:
    if m not in d: continue
    o += ["", f"### {m}", "", "| Clasa | Capitol | Lecții |", "| --- | --- | --- |"]
    for c in sorted(d[m], key=lambda x: ROM.index(x) if x in ROM else 99):
        for k, l in d[m][c].items(): o.append(f"| {c} | {k} | {'; '.join(l)} |")
open("COVERAGE.md", "w", encoding="utf8").write("\n".join(o) + "\n")
print(n, "lecții")
