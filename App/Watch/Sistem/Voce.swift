import AVFoundation
import Observation

/// Citirea cu voce tare. Vocea română trebuie să fie instalată pe ceas; altfel butonul nu apare.
/// Lista vocilor se cere de la sistem o singură dată, în afara firului interfeței: apelul poate dura mult.
@MainActor @Observable final class Voce {
    static let comuna = Voce()
    @ObservationIgnored private lazy var s = AVSpeechSynthesizer()
    @ObservationIgnored private var pornita = false
    private var id: String?
    var disponibila: Bool { id != nil }
    func cauta() async {
        id = await Task.detached(priority: .utility) {
            AVSpeechSynthesisVoice.speechVoices().filter { $0.language == "ro-RO" }.max { $0.quality.rawValue < $1.quality.rawValue }?.identifier
        }.value
    }
    func comuta(_ t: String) {
        if pornita, s.isSpeaking { s.stopSpeaking(at: .immediate); return }
        guard let id, let v = AVSpeechSynthesisVoice(identifier: id) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        let u = AVSpeechUtterance(string: t); u.voice = v; u.rate = 0.48
        pornita = true; s.speak(u)
    }
    func opreste() { if pornita, s.isSpeaking { s.stopSpeaking(at: .immediate) } }
}
