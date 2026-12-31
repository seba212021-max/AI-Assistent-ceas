import Foundation
import MotorLLM
import os

struct EroareMotor: LocalizedError { let mesaj: String; var errorDescription: String? { mesaj } }

/// Modelul de limbă. Toate apelurile trec printr-un singur fir; oprirea poate veni de oriunde.
final class MotorAI: @unchecked Sendable {
    struct Statistica: Sendable { var tokeniPrompt = 0, tokeniRaspuns = 0, secundePrompt = 0.0, secundeRaspuns = 0.0, oprit = false
        var viteza: Double { secundeRaspuns > 0 ? Double(tokeniRaspuns) / secundeRaspuns : 0 }
        var vitezaPrompt: Double { secundePrompt > 0 ? Double(tokeniPrompt) / secundePrompt : 0 } }
    enum Eveniment: Sendable { case text(String), gata(Statistica) }

    /// Sub atâta memorie rămasă generarea se oprește singură: mai bine un răspuns tăiat decât aplicația închisă.
    static let rezerva = 22_000_000

    private let coada = DispatchQueue(label: "motor", qos: .userInitiated)
    private var m: OpaquePointer?
    private let opreste = OSAllocatedUnfairLock(initialState: false)
    private(set) var cale: URL?
    var incarcat: Bool { coada.sync { m != nil } }
    static var versiune: String { String(cString: motor_versiune()) }
    static var procesorPotrivit: Bool { motor_procesor_potrivit() }

    private func peCoada<T: Sendable>(_ f: @escaping @Sendable () throws -> T) async throws -> T {
        try await withCheckedThrowingContinuation { c in coada.async { c.resume(with: Result(catching: f)) } }
    }

    func incarca(_ u: URL, context: Int32 = 768) async throws {
        try await peCoada { [self] in
            if m != nil, cale == u { return }
            inchide()
            var p = motor_param_implicit(); p.context = context
            var eroare = [CChar](repeating: 0, count: 400)
            guard let x = motor_deschide(u.path, p, &eroare, eroare.count) else { throw EroareMotor(mesaj: String(cString: eroare)) }
            m = x; cale = u
        }
    }
    private func inchide() { if let x = m { motor_inchide(x) }; m = nil; cale = nil }

    /// Oprește ce rulează și eliberează memoria.
    func elibereaza() async { cereOprire(); try? await peCoada { [self] in inchide() } }
    func cereOprire() { opreste.withLock { $0 = true } }

    func genereaza(sistem: String, mesaj: String, maxim: Int32) -> AsyncThrowingStream<Eveniment, Error> {
        AsyncThrowingStream { flux in
            opreste.withLock { $0 = false }
            flux.onTermination = { [weak self] r in if case .cancelled = r { self?.cereOprire() } }
            coada.async { [self] in
                guard let m else { return flux.finish(throwing: EroareMotor(mesaj: "The model is not loaded.")) }
                var buf = [CChar](repeating: 0, count: 4 * (sistem.utf8.count + mesaj.utf8.count) + 2048)
                guard motor_format(m, sistem, mesaj, &buf, Int32(buf.count)) > 0 else { return flux.finish(throwing: EroareMotor(mesaj: "The question is too long.")) }
                final class Cutie { let flux: AsyncThrowingStream<Eveniment, Error>.Continuation; let stop: OSAllocatedUnfairLock<Bool>; init(_ f: AsyncThrowingStream<Eveniment, Error>.Continuation, _ s: OSAllocatedUnfairLock<Bool>) { flux = f; stop = s } }
                let cutie = Cutie(flux, opreste)
                var s = motor_stat()
                let cod = withExtendedLifetime(cutie) {
                    motor_genereaza(m, buf, maxim, { t, c in
                        let k = Unmanaged<Cutie>.fromOpaque(c!).takeUnretainedValue()
                        k.flux.yield(.text(String(cString: t!)))
                        let r = os_proc_available_memory()
                        return r == 0 || r > MotorAI.rezerva
                    }, { c in Unmanaged<Cutie>.fromOpaque(c!).takeUnretainedValue().stop.withLock { $0 } }, Unmanaged.passUnretained(cutie).toOpaque(), &s)
                }
                switch cod {
                case 0:
                    flux.yield(.gata(Statistica(tokeniPrompt: Int(s.tokeni_prompt), tokeniRaspuns: Int(s.tokeni_raspuns), secundePrompt: s.secunde_prompt, secundeRaspuns: s.secunde_raspuns, oprit: s.oprit)))
                    flux.finish()
                case 1: flux.finish(throwing: EroareMotor(mesaj: "The text does not fit in the model's memory."))
                default: flux.finish(throwing: EroareMotor(mesaj: "The model stopped with an error."))
                }
            }
        }
    }
}
