import Foundation

@testable import Core

let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized
let library = try! Library(folder: root.appending(path: "Content"))

/// Repeatable randomness (SplitMix64).
struct Seeded: RandomNumberGenerator {
  var state: UInt64
  mutating func next() -> UInt64 {
    state &+= 0x9E37_79B9_7F4A_7C15
    var z = state
    z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
    z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
    return z ^ (z >> 31)
  }
}

/// 26 December 2026, 13:58 in Paris.
let maker: ExerciseMaker = {
  var maker = ExerciseMaker(library: library, now: Date(timeIntervalSince1970: 1_798_289_880))
  maker.calendar.timeZone = TimeZone(identifier: "Europe/Paris")!
  return maker
}()

func phrase(_ id: String) -> (Phrase, PhraseSet) {
  for (set, phrases) in library.phrases {
    if let phrase = phrases.first(where: { $0.id == id }) { return (phrase, set) }
  }
  fatalError("no phrase \(id)")
}

func exercise(_ id: String, level: Int, seed: UInt64 = 1) -> Exercise {
  var random = Seeded(state: seed)
  let (phrase, set) = phrase(id)
  return maker.exercise(for: phrase, in: set, level: level, using: &random)
}
