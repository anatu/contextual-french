import Core
import CoreLocation
import Foundation
import SwiftData

/// A scene the user was in, saved only after a tap or a sure guess.
@Model final class Visit {
  var scene: String
  var startedAt: Date
  var lastSessionAt: Date
  var latitude: Double?
  var longitude: Double?

  init(scene: Core.Scene, at date: Date, location: CLLocation?) {
    self.scene = scene.rawValue
    startedAt = date
    lastSessionAt = date
    latitude = location?.coordinate.latitude
    longitude = location?.coordinate.longitude
  }
}

/// The user said "I am in this scene" at this spot. Feeds rule 4 (memory).
@Model final class SceneTap {
  var scene: String
  var date: Date
  var latitude: Double
  var longitude: Double

  init(scene: Core.Scene, at date: Date, location: CLLocation) {
    self.scene = scene.rawValue
    self.date = date
    latitude = location.coordinate.latitude
    longitude = location.coordinate.longitude
  }
}

@Model final class Answer {
  enum Result: String { case correct, mistake, notRecognised }

  /// A phrase or dialogue id.
  var itemID: String
  /// 1 to 3 in a dialogue.
  var turn: Int?
  var set: String
  var level: Int
  var result: String
  /// Kept when the answer was not recognised, so the accepted list can grow.
  var typed: String?
  var date: Date

  init(itemID: String, turn: Int?, set: PhraseSet, level: Int, result: Result, typed: String?, at date: Date) {
    self.itemID = itemID
    self.turn = turn
    self.set = set.rawValue
    self.level = level
    self.result = result.rawValue
    self.typed = typed
    self.date = date
  }
}

/// Reads and writes the records.
@MainActor
struct Store {
  static let models: [any PersistentModel.Type] = [Visit.self, SceneTap.self, Answer.self]
  /// The context does not keep its container alive, so hold the container.
  let container: ModelContainer
  private var context: ModelContext { container.mainContext }

  /// How often each phrase or dialogue has been answered.
  func timesPractised() -> [String: Int] {
    let answers = (try? context.fetch(FetchDescriptor<Answer>())) ?? []
    return Dictionary(grouping: answers.filter { ($0.turn ?? 1) == 1 }, by: \.itemID).mapValues(\.count)
  }

  func save(_ answer: Answer) {
    context.insert(answer)
    try? context.save()
  }

  /// A return within 2 hours is the same visit.
  func recordVisit(_ scene: Core.Scene, at location: CLLocation?) {
    let name = scene.rawValue
    var latest = FetchDescriptor<Visit>(predicate: #Predicate { $0.scene == name }, sortBy: [.init(\.lastSessionAt, order: .reverse)])
    latest.fetchLimit = 1
    let now = Date.now
    if let visit = try? context.fetch(latest).first, now.timeIntervalSince(visit.lastSessionAt) < 2 * 3600 {
      visit.lastSessionAt = now
    } else {
      context.insert(Visit(scene: scene, at: now, location: location))
    }
    try? context.save()
  }

  func recordTap(_ scene: Core.Scene, at location: CLLocation) {
    context.insert(SceneTap(scene: scene, at: .now, location: location))
    try? context.save()
  }

  /// The latest scene tapped at this spot: within the reported error, held between 25 and 50 m.
  func rememberedScene(at location: CLLocation) -> Core.Scene? {
    let reach = min(max(location.horizontalAccuracy, 25), 50)
    let taps = (try? context.fetch(FetchDescriptor<SceneTap>(sortBy: [.init(\.date, order: .reverse)]))) ?? []
    return taps.first { CLLocation(latitude: $0.latitude, longitude: $0.longitude).distance(from: location) <= reach }
      .flatMap { Core.Scene(rawValue: $0.scene) }
  }
}
