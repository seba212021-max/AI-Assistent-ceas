"""Extragerea din Wikipedia: formule, propoziții cu goluri, coduri Wikidata. Rulează: python3 tests/test_wiki.py"""
import os, sys, unittest
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "scripts", "date")); import wiki as w

class Formule(unittest.TestCase):
    def test_fractii_prescurtate(self):
        for a, b in ((r"\frac32", "3/2"), (r"\frac{a+b}2", "(a+b)/2"), (r"\frac 1x", "1/x"), (r"\frac{x^{2}}2", "(x^2)/2"), (r"\frac\pi2", "π/2"), (r"\frac{1}{2}x", "1/(2)x"), (r"\frac{\frac12}3", "(1/2)/3"), (r"\frac{\sqrt2}{3}", "(√2)/3"), (r"\sqrt\pi", "√π"),
                     (r"\frac{a}{b+\frac{c}{d}}", "a/(b+c/d)"), (r"\frac{x^{n+1}}{n+1}", "(x^(n+1))/(n+1)")): self.assertEqual(w.formula(a), b, a)
    def test_matrice(self): self.assertEqual(w.formula(r"\begin{pmatrix}1&2\\3&4\end{pmatrix}"), "[1 2; 3 4]")

class Goluri(unittest.TestCase):
    def test_propozitii_fara_cuvinte(self):
        for a, b in (("Comuna este administrată de un primar. Primarul,, de la, este în funcție din. Consiliul are componența:", "Comuna este administrată de un primar."), ("A fost descoperită pe 11 martie 1981 la de.", ""),
                     ("Jorge s-a născut în Madrid și a fost educat la.", "Jorge s-a născut în Madrid."), ("• (1994)\n• (2000)\n• Film (2005)", "• Film (2005)"), ("Are cărți,, multe.", "Are cărți, multe.")): self.assertEqual(w.fara_goluri(a), b)
    def test_textul_bun_ramane(self):
        for a in ("La ora 5, s-a ridicat. Este bun de la J. R. Smith. El a plecat.", "Rasa este nemuritoare și, în cazul morții, renaște.", "Ei sunt primii care au studiat-o.", "Vezi:\n• unu\n• doi"): self.assertEqual(w.fara_goluri(a), a)
    def test_coduri(self):
        self.assertEqual(w.fara_coduri([{"titlu": "Date principale", "text": "Regizor: Q116028829.\nDistribuție: Q116455273, Polina Hromova."}])[0]["text"], "Distribuție: Polina Hromova.")
        self.assertEqual(w.fara_coduri([{"titlu": "", "text": "Avionul Q400 a zburat cu Q239652 la bord."}])[0]["text"], "Avionul Q400 a zburat cu … la bord.")

class Legaturi(unittest.TestCase):
    """Găsite la sondajul din pasaje: rămânea doar „en” în locul numelui, iar „este” dispărea."""
    def test_nume_in_alta_limba(self):
        for a, b in (("{{Ill|en|2=Clean Energy|3=Clean Energy}}", "Clean Energy"), ("{{Ill|en|Elta|Elta (river)}}", "Elta"), ("{{ill2|Wear OS|en}}", "Wear OS"), ("{{Interlanguage link|de|Schiefes Haus Ulm|3=Schiefes Haus Ulm}}", "Schiefes Haus Ulm"),
                     ("{{Ill-wd|Q1457886|3=Spitalul Naval Bethesda}}", "Spitalul Naval Bethesda"), ("{{link-interwiki|lang=de|ro=Schilcher}}", "Schilcher"), ("Ea {{este}} poetă", "Ea este poetă"), ("{{nowrap|1=zece mii}}", "zece mii"), ("în {{F1|2012}} din {{SUA}}", "în 2012 din Statele Unite"), ("{{langx|de|Arbeiterpartei}}", "Arbeiterpartei")):
            self.assertEqual(w.SABLON.sub(w.sablon, a), b, a)

class Populatie(unittest.TestCase):
    """18.831 de localități aveau „o populație de de locuitori”; găsit la al doilea sondaj din 100 de pasaje."""
    def rand(self, t, dp=""): return w.fara_coduri([{"titlu": "", "text": t}] + ([{"titlu": "Date principale", "text": dp}] if dp else []))[0]["text"]
    def test_din_caseta(self):
        self.assertEqual(self.rand("X este o comună. În avea o populație de de locuitori.", "Recensământ: 2004.\nPopulație: 509."), "X este o comună. În 2004 avea o populație de 509 locuitori.")
        self.assertEqual(self.rand("X este o comună, cu o populație de locuitori și o suprafață de 28,3 km².", "Populație: 1.972."), "X este o comună, cu o populație de 1.972 de locuitori și o suprafață de 28,3 km².")
    def test_fara_numar(self):
        for a, b in (("X este o comună. În avea o populație de de locuitori.", "X este o comună."), ("X este o comună, cu o populație de locuitori și o suprafață de 28,3 km².", "X este o comună, cu o suprafață de 28,3 km²."),
                     ("X este în Spania, cu o suprafață de km² și o populație de locuitori.", "X este în Spania."), ("Făgăraș este un municipiu.\nAre o populație de locuitori.\nEste pe Olt.", "Făgăraș este un municipiu.\nEste pe Olt."), ("X are o suprafață de 5 km² și o populație de locuitori.", "X are o suprafață de 5 km².")): self.assertEqual(self.rand(a), b)

class Viteza(unittest.TestCase):
    def test_legatura_neinchisa(self):
        """O listă lungă cu o legătură neînchisă a ținut extragerea blocată minute întregi."""
        import time
        t = time.time(); w.curata("[[" + "sat și oraș, " * 6000 + "\n[[Cluj|Clujul]] este [[oraș]].", "ro"); self.assertLess(time.time() - t, 3)
        self.assertEqual(w.curata("[[Cluj-Napoca|Clujul]] este un [[oraș]] mare din România.", "ro")[0]["text"], "Clujul este un oraș mare din România.")
unittest.main()
