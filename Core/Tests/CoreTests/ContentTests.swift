import Foundation
import Testing

@testable import Core

/// Checks every phrase and dialogue in `Content/`, so a typo in the JSON fails here and not on a phone.
@Suite struct ContentTests {
  static let sets = library.phrases.keys.sorted { $0.rawValue < $1.rawValue }
  static let phrases = sets.flatMap { set in library.phrases[set]!.map { (set, $0) } }

  @Test(arguments: sets) func setIsComplete(set: PhraseSet) {
    let phrases = library.phrases[set]!, dialogues = library.dialogues[set]!
    #expect(phrases.count == 20)
    #expect(dialogues.count == 3)
    let ids = phrases.map(\.id) + dialogues.map(\.id)
    #expect(Set(ids).count == ids.count)
    #expect(ids.allSatisfy { $0.hasPrefix(set.rawValue + ".") })
    #expect(phrases.allSatisfy { $0.id.contains(".\($0.skill.rawValue).") })
    let signs = phrases.filter { $0.skill == .signs }.count
    #expect(signs == 0 || signs >= 3, "a sign question needs two other signs")
    let changeable = phrases.filter(\.canChange)
    #expect(changeable.count >= 5 && Set(changeable.map(\.skill)).count >= 3, "level 4 needs a varied session")
  }

  /// Every phrase, every level, many random draws.
  @Test(arguments: phrases) func phraseWorksAtEveryLevel(set: PhraseSet, phrase: Phrase) {
    for level in 1...4 where level < 4 || phrase.canChange {
      var graded: Set<String> = []  // Draws often repeat a sentence. Marking it once is enough.
      for seed in 0..<30 {
        var random = Seeded(state: UInt64(seed))
        let item = maker.exercise(for: phrase, in: set, level: level, using: &random)
        let where_ = "\(phrase.id) level \(level) seed \(seed)"
        let text = [item.fr, item.en, item.answer] + item.options + item.accepted + item.mistakes.flatMap { [$0.match, $0.note] }
        #expect(!text.contains { $0.contains(/[{}\[\]<>|]/) }, "unfilled template in \(where_)")

        switch item.task {
        case .pickMeaning, .pickSign, .pickDetail:
          #expect(item.options.count == 3 && Set(item.options).count == 3, "options in \(where_)")
          #expect(item.options.contains(item.answer), "\(where_)")
        case .arrange(let tiles):
          let own = ExerciseMaker.tiles(in: item.fr)
          #expect(tiles.count == own.count + 2, "\(where_)")
          #expect(item.grade(own.joined(separator: " ")).isCorrect, "\(where_)")
        case .type:
          #expect(phrase.skill.isSpoken, "\(where_)")
          guard graded.insert(item.fr).inserted else { continue }
          let grader = Grader(accepted: item.accepted, mistakes: item.mistakes)
          for answer in item.accepted { #expect(grader.grade(answer).isCorrect, "\(answer) in \(where_)") }
          for mistake in item.mistakes {
            #expect(grader.grade(mistake.match).note != nil, "\(mistake.match) is accepted in \(where_)")
          }
        }
        #expect((item.introFr == item.fr) == (level < 4), "the intro must not give away a level 4 answer in \(where_)")
      }
    }
  }

  @Test(arguments: sets) func dialoguesWork(set: PhraseSet) {
    for dialogue in library.dialogues[set]! {
      let item = maker.exercise(for: dialogue, in: set)
      #expect(item.turns.count == 3)
      for turn in item.turns {
        let text = turn.accepted + turn.mistakes.flatMap { [$0.match, $0.note] } + [turn.theySay, turn.theySayEn, turn.youShould]
        #expect(!text.contains { $0.contains(/[{}\[\]<>|]/) || $0.isEmpty }, "\(dialogue.id)")
        let grader = Grader(accepted: turn.accepted, mistakes: turn.mistakes)
        for answer in turn.accepted { #expect(grader.grade(answer).isCorrect, "\(dialogue.id): \(answer)") }
        for mistake in turn.mistakes { #expect(grader.grade(mistake.match).note != nil, "\(dialogue.id): \(mistake.match) is accepted") }
      }
    }
  }

  /// PLAN.md section 8: staff never promise food is free of an allergen and never give doses.
  @Test func staffLinesMakeNoSafetyPromises() {
    let lines = Self.phrases.filter { !$0.1.skill.isSpoken }.map(\.1.fr) + library.dialogues.values.joined().flatMap(\.turns).map(\.theySay)
    #expect(!lines.contains { $0.contains(/(?i)sans (gluten|lait|noix|arachide)|allerg|comprimé|\bmg\b/) })
  }
}
