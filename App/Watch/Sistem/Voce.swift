import AVFoundation

/// Citirea cu voce tare. Vocea română trebuie să fie instalată pe ceas; altfel butonul nu apare.
@MainActor final class Voce {
    static let comuna = Voce()
    private let s = AVSpeechSynthesizer()
    var disponibila: Bool { AVSpeechSynthesisVoice.speechVoices().contains { $0.language == "ro-RO" } }
    var vorbeste: Bool { s.isSpeaking }
    func comuta(_ t: String) {
        if s.isSpeaking { s.stopSpeaking(at: .immediate); return }
        guard let v = AVSpeechSynthesisVoice.speechVoices().filter({ $0.language == "ro-RO" }).max(by: { $0.quality.rawValue < $1.quality.rawValue }) else { return }
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
        let u = AVSpeechUtterance(string: t); u.voice = v; u.rate = 0.48
        s.speak(u)
    }
    func opreste() { if s.isSpeaking { s.stopSpeaking(at: .immediate) } }
}
