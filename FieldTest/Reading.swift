import Core
import Foundation

/// One open of the app: every raw input, the guess and the truth, so rules can be rescored later.
struct Reading: Codable, Identifiable {
  struct Fix: Codable {
    var seconds, latitude, longitude, accuracy: Double
    /// Metres per second. Negative means iOS does not know.
    var speed: Double
  }

  var id = UUID()
  var openedAt = Date()
  /// The permission prompt was on screen, so timings run from the answer instead of the open.
  var askedPermission = false
  var fixes: [Fix] = []
  /// Index into `fixes` of the one used for the guess.
  var usedFix: Int?
  var places: [MapPlace] = []
  var transit: [MapPlace] = []
  var lookupError: String?
  var secondsToGuess: Double?
  var guesses: [RankedScene] = []
  /// A `Scene` raw value, or "none" for home, a hotel room or anywhere no scene fits.
  var truth: String?
  static let noScene = "none"

  var rankOfTruth: Int? {
    guard let truth, let scene = Scene(rawValue: truth) else { return nil }
    return guesses.prefix(3).firstIndex { Self.same($0.scene, scene, inFrance: isInFrance) }
  }

  /// Outside France the station-name rule does not apply, so the two transit scenes count as one.
  static func same(_ a: Scene, _ b: Scene, inFrance: Bool) -> Bool {
    let transit: Set<Scene> = [.trainStation, .metroOrBus]
    return a == b || (!inFrance && transit.contains(a) && transit.contains(b))
  }

  /// A rough box, good enough for a test tool.
  var isInFrance: Bool {
    guard let fix = usedFix.map({ fixes[$0] }) else { return false }
    return (41.0...51.2).contains(fix.latitude) && (-5.3...9.6).contains(fix.longitude)
  }
}

/// The exported file.
struct FieldLog: Codable {
  var device = ""
  var system = ""
  /// French voices on this phone, to settle an open question in PLAN.md.
  var frenchVoices: [String] = []
  var readings: [Reading] = []
}
