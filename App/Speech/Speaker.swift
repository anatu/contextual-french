import AVFoundation
import Observation

/// Speaks French with the best voice on the phone.
@MainActor @Observable
final class Speaker {
  private let synthesizer = AVSpeechSynthesizer()
  @ObservationIgnored private lazy var voice: AVSpeechSynthesisVoice? = {
    AVSpeechSynthesisVoice.speechVoices()
      // Eloquence voices are the robotic ones made for screen readers.
      .filter { $0.language == "fr-FR" && !$0.identifier.contains("eloquence") }
      .max { $0.quality.rawValue < $1.quality.rawValue } ?? AVSpeechSynthesisVoice(language: "fr-FR")
  }()

  func say(_ french: String, slowly: Bool) {
    // Playback plays even with the silent switch on. The user asked for sound by tapping.
    try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
    synthesizer.stopSpeaking(at: .immediate)
    let utterance = AVSpeechUtterance(string: Self.spelledOut(french))
    utterance.voice = voice
    utterance.rate = AVSpeechUtteranceDefaultSpeechRate * (slowly ? 0.8 : 1)
    synthesizer.speak(utterance)
  }

  /// "14 h 20" and "4,50 €" as they are said.
  static func spelledOut(_ french: String) -> String {
    french
      .replacing(/(\d+) h\b/) { "\($0.1) \($0.1 == "1" ? "heure" : "heures")" }
      .replacing(/(\d+),(\d\d) €/) { "\($0.1) euros \($0.2)" }
      .replacing(/(\d+) €/) { "\($0.1) euros" }
  }
}
