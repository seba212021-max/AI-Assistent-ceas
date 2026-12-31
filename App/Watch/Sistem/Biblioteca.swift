import AsistentCore
import Foundation

/// Toate citirile din bazele de date trec pe aici, în afara firului interfeței.
actor Biblioteca {
    private var cautare = Cautare()
    private(set) var versiuni: [(nume: String, versiune: String, pasaje: Int)] = []

    /// Pachete instalate care nu s-au putut deschide; utilizatorul trebuie să afle, nu doar să primească mai puține răspunsuri.
    private(set) var nedeschise: [String] = []

    /// Pachetul de start din aplicație se folosește dacă nu există unul descărcat cu același nume sau dacă acela e mai vechi.
    func deschide(_ cai: [URL]) {
        var p: [Pachet] = []; nedeschise = []
        for u in cai { if let x = try? Pachet(cale: u.path) { p.append(x) } else { nedeschise.append(u.lastPathComponent.components(separatedBy: "@")[0]) } }
        if let s = Bundle.main.url(forResource: "start", withExtension: "db"), let x = try? Pachet(cale: s.path), !p.contains(where: { $0.id == x.id && $0.versiune >= x.versiune }) { p.removeAll { $0.id == x.id }; p.append(x) }
        cautare.pune(p)
        versiuni = p.map { ($0.nume, $0.versiune, $0.pasaje) }
    }

    func raspunde(_ q: String, dupa inainte: [String]) -> (Raspuns, String) { Dialog.raspunde(q, dupa: inainte, in: cautare) }

    func materii() -> [(materie: String, documente: Int)] {
        var r: [String: Int] = [:]
        for p in cautare.pachete { for m in (try? p.materii()) ?? [] { r[m.materie, default: 0] += m.documente } }
        return r.sorted { $0.key.localizedCompare($1.key) == .orderedAscending }.map { ($0.key, $0.value) }
    }
    private func unice<T: Hashable>(_ f: (Pachet) throws -> [T]) -> [T] { var v = Set<T>(), r: [T] = []; for p in cautare.pachete { for x in (try? f(p)) ?? [] where v.insert(x).inserted { r.append(x) } }; return r }
    func clase(_ m: String) -> [String] { unice { try $0.clase(materie: m) } }
    func capitole(_ m: String, _ c: String) -> [String] { unice { try $0.capitole(materie: m, clasa: c) } }
    func documente(_ m: String, _ c: String, _ cap: String) -> [FisaDocument] { cautare.pachete.flatMap { (try? $0.documente(materie: m, clasa: c, capitol: cap)) ?? [] } }
    func numar(_ m: String, _ c: String, _ cap: String) -> Int { cautare.pachete.reduce(0) { $0 + ((try? $1.numar(materie: m, clasa: c, capitol: cap)) ?? 0) } }
    func citeste(_ f: FisaDocument) -> (pasaje: [Pasaj], intrebari: Int) {
        guard let p = cautare.pachete.first(where: { $0.id == f.pachet }) else { return ([], 0) }
        return ((try? p.pasaje(doc: f.doc)) ?? [], ((try? p.intrebari(doc: f.doc)) ?? []).count)
    }
    func fisa(_ cheie: String) -> FisaDocument? { for p in cautare.pachete.reversed() { if let f = try? p.fisa(cheie: cheie) { return f } }; return nil }
    func sectiuni(_ titlu: String) -> [Pasaj] { cautare.pachete.flatMap { (try? $0.sectiuni(titlu: titlu)) ?? [] } }
    func quiz(_ m: String?, clase: [String] = [], limita: Int = 10) -> [IntrebareQuiz] { Array(cautare.pachete.flatMap { (try? $0.quiz(materie: m, clase: clase, limita: limita)) ?? [] }.shuffled().prefix(limita)) }
    /// Amestec egal din mai multe materii; fără listă, din toată baza.
    func quiz(din m: [String], clase: [String] = [], limita: Int = 10) -> [IntrebareQuiz] {
        guard !m.isEmpty else { return quiz(nil, clase: clase, limita: limita) }
        let cate = (limita + m.count - 1) / m.count
        var r = m.flatMap { quiz($0, clase: clase, limita: cate) }
        // o materie numai de gimnaziu sau de facultate nu are nimic în clasele de liceu
        if r.isEmpty { r = m.flatMap { quiz($0, limita: cate) } }
        return Array((r.isEmpty ? quiz(nil, limita: limita) : r).shuffled().prefix(limita))
    }
    func quizLectie(_ f: FisaDocument) -> [IntrebareQuiz] {
        guard let p = cautare.pachete.first(where: { $0.id == f.pachet }) else { return [] }
        return ((try? p.intrebari(doc: f.doc)) ?? []).enumerated().map { IntrebareQuiz(id: "\(f.cheie)#\($0.offset)", intrebare: $0.element, fisa: f) }
    }
    func quiz(id: String) -> IntrebareQuiz? { for p in cautare.pachete { if let q = try? p.quiz(id: id) { return q } }; return nil }
    func materiiQuiz() -> [(materie: String, intrebari: Int)] {
        var r: [String: Int] = [:]
        for p in cautare.pachete { for m in (try? p.materiiCuQuiz()) ?? [] { r[m.materie, default: 0] += m.intrebari } }
        return r.sorted { $0.key.localizedCompare($1.key) == .orderedAscending }.map { ($0.key, $0.value) }
    }
    /// Același fapt toată ziua, altul mâine.
    func faptulZilei(_ zi: Int) -> Pasaj? {
        for p in cautare.pachete { if let f = try? p.alTip(.fapt, index: zi &* 7919), let x = try? p.pasaje(doc: f.doc).first { return x } }
        return nil
    }
}
