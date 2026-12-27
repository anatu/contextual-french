import AVFoundation
import Core
import CoreLocation
import Observation
import UIKit

@MainActor @Observable
final class FieldTestModel {
  enum Phase: Equatable {
    case locating, lookingUp, ready
    case blocked(String)
  }

  private(set) var phase = Phase.locating
  private(set) var reading = Reading()
  private(set) var log: FieldLog
  /// Set once the user has tapped the truth for the current reading.
  var isSaved: Bool { log.readings.last?.id == reading.id }

  static let file = URL.documentsDirectory.appending(path: "field-test.json")
  private var session: CLServiceSession?
  private var locating: Task<Void, Never>?

  init() {
    log = (try? Self.decoder.decode(FieldLog.self, from: Data(contentsOf: Self.file))) ?? FieldLog()
    log.device = Self.deviceModel
    log.system = UIDevice.current.systemVersion
    log.frenchVoices = AVSpeechSynthesisVoice.speechVoices()
      .filter { $0.language.hasPrefix("fr") }
      .map { "\($0.name) \($0.language) quality \($0.quality.rawValue)" }
  }

  // MARK: One reading

  func start() {
    locating?.cancel()
    session = CLServiceSession(authorization: .whenInUse)
    reading = Reading()
    phase = .locating
    locating = Task { await locate() }
  }

  private func locate() async {
    var clock = ContinuousClock.now
    do {
      for try await update in CLLocationUpdate.liveUpdates() {
        if update.authorizationRequestInProgress {
          reading.askedPermission = true
          clock = .now
          continue
        }
        if update.authorizationDenied || update.authorizationDeniedGlobally {
          phase = .blocked("Location is off for this app. Turn it on in Settings.")
          continue
        }
        if update.accuracyLimited {
          phase = .blocked("Turn on Precise Location for this app in Settings.")
          continue
        }
        guard let location = update.location, abs(location.timestamp.timeIntervalSinceNow) < 15 else { continue }
        let seconds = clock.seconds
        reading.fixes.append(
          .init(
            seconds: seconds, latitude: location.coordinate.latitude, longitude: location.coordinate.longitude,
            accuracy: location.horizontalAccuracy, speed: location.speed))

        if location.horizontalAccuracy <= 100 || seconds > 6 {
          use(location, clock: clock)
        } else {
          // iOS sends no more updates while the phone is still, so do not wait for a better one forever.
          let id = reading.id
          Task {
            try? await Task.sleep(for: .seconds(6))
            if reading.id == id { use(location, clock: clock) }
          }
        }
        // Later fixes are kept to test whether waiting longer would help.
        if seconds > 20 { return }
      }
    } catch {
      if !Task.isCancelled { phase = .blocked("Location failed: \(error.localizedDescription)") }
    }
  }

  private func use(_ location: CLLocation, clock: ContinuousClock.Instant) {
    guard reading.usedFix == nil else { return }
    reading.usedFix = reading.fixes.firstIndex {
      $0.latitude == location.coordinate.latitude && $0.longitude == location.coordinate.longitude
    }
    phase = .lookingUp
    let id = reading.id
    Task { await guess(from: location, clock: clock, id: id) }
  }

  private func guess(from location: CLLocation, clock: ContinuousClock.Instant, id: UUID) async {
    var places: [MapPlace] = []
    var transit: [MapPlace] = []
    var failure: String?
    do {
      async let a = NearbyPlaces.everything(near: location)
      async let b = NearbyPlaces.transit(near: location)
      (places, transit) = try await (a, b)
    } catch {
      failure = error.localizedDescription
    }
    guard reading.id == id else { return }  // A newer reading has started.
    reading.places = places
    reading.transit = transit
    reading.lookupError = failure
    // A failed lookup makes no guess. "Street or park" would look like a real answer.
    if failure == nil {
      reading.guesses = SceneRanker.rank(
        places: NearbyPlaces.forRanking(places), transit: NearbyPlaces.forRanking(transit), speed: location.speed)
    }
    reading.secondsToGuess = clock.seconds
    phase = .ready
  }

  // MARK: Truth

  func save(truth: Scene?) {
    guard phase == .ready, !isSaved else { return }
    locating?.cancel()
    reading.truth = truth?.rawValue ?? Reading.noScene
    log.readings.append(reading)
    write()
  }

  func undo() {
    guard isSaved else { return }
    log.readings.removeLast()
    reading.truth = nil
    write()
  }

  private func write() {
    do { try Self.encoder.encode(log).write(to: Self.file, options: .atomic) } catch {
      phase = .blocked("Could not save: \(error.localizedDescription)")
    }
  }

  // MARK: Tally

  struct Tally: Equatable {
    var opens = 0, places = 0, scored = 0, first = 0, topThree = 0
  }

  var tally: Tally {
    var tally = Tally(opens: log.readings.count)
    var seen: [(truth: String, spot: CLLocation)] = []
    for reading in log.readings {
      if let truth = reading.truth, let fix = reading.usedFix.map({ reading.fixes[$0] }) {
        let spot = CLLocation(latitude: fix.latitude, longitude: fix.longitude)
        if !seen.contains(where: { $0.truth == truth && $0.spot.distance(from: spot) < 75 }) { seen.append((truth, spot)) }
      }
      guard reading.truth != Reading.noScene, reading.lookupError == nil else { continue }
      tally.scored += 1
      if let rank = reading.rankOfTruth {
        tally.topThree += 1
        if rank == 0 { tally.first += 1 }
      }
    }
    tally.places = seen.count
    return tally
  }

  // MARK: Helpers

  private static let encoder: JSONEncoder = {
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    return encoder
  }()
  private static let decoder: JSONDecoder = {
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    return decoder
  }()
  private static var deviceModel: String {
    var info = utsname()
    uname(&info)
    return withUnsafeBytes(of: &info.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
  }
}

extension ContinuousClock.Instant {
  fileprivate var seconds: Double { duration(to: .now) / .seconds(1) }
}
