import Foundation
import Testing

@testable import Core

@Suite struct ExerciseTests {
  @Test func planExamplesAtEachLevel() {
    let first = exercise("train_station.ask_for.01", level: 3)
    #expect(first.en == "I'd like a one-way ticket to Lyon, please.")
    #expect(first.grade("Je voudrais un aller simple pour Lyon, s'il vous plaît").isCorrect)
    #expect(first.grade("un billet aller simple pour Lyon").isCorrect)
    #expect(first.grade("Je voudrais une aller simple pour Lyon").note?.contains("masculine") == true)

    let changed = exercise("train_station.ask_for.01", level: 4)
    #expect(!changed.fr.contains("Lyon") && !changed.fr.contains("simple pour Lyon"))
    #expect(!changed.grade(first.fr).isCorrect, "the old details no longer pass")

    #expect(exercise("cafe.replies.01", level: 2).task == .pickMeaning(isAudioOnly: true))
    #expect(exercise("train_station.signs.01", level: 2).task == .pickSign)
    #expect(exercise("train_station.signs.01", level: 3).answer == "3")
  }

  @Test func timesFollowTheClock() {
    // 13:58 plus 25 minutes, rounded up to 5.
    #expect(exercise("train_station.ask_for.02", level: 3).fr.contains("14 h 25"))
    #expect(exercise("train_station.replies.01", level: 3).answer == "14:25")
    #expect(ExerciseMaker.time(hour: 9, minute: 5).fr == "9 h 05")
    #expect(ExerciseMaker.time(hour: 15, minute: 0).fr == "15 h")
  }

  @Test func pleaseIsOneTileAndTheFirstTileHasNoCapital() {
    let tiles = ExerciseMaker.tiles(in: "Je voudrais un billet, s'il vous plaît.")
    #expect(tiles == ["je", "voudrais", "un", "billet", "s'il\u{A0}vous\u{A0}plaît"])
    #expect(ExerciseMaker.tiles(in: "C'est loin, la gare ?") == ["c'est", "loin", "la", "gare"])
  }
}

@Suite struct SessionTests {
  func session(_ set: PhraseSet, opener: PhraseSet? = nil, level: Int, practised: [String: Int] = [:]) -> Session {
    var random = Seeded(state: 7)
    return Session(set: set, opener: opener, level: level, timesPractised: practised, maker: maker, using: &random)
  }
  func ids(_ session: Session) -> [String] { session.items.map(\.contentID) }

  @Test(arguments: ContentTests.sets, 1...5) func everySetFillsASessionAtEveryLevel(set: PhraseSet, level: Int) {
    let session = session(set, level: level)
    #expect(session.items.count == (level == 5 ? 3 : 5))
    #expect(Set(ids(session)).count == session.items.count, "no phrase twice")
    let hasDialogue = session.items.contains { if case .dialogue = $0 { true } else { false } }
    #expect(hasDialogue == (level == 5))
  }

  @Test func leastPractisedComeFirstAndSkillsVary() {
    let first = session(.scene(.cafe), level: 1)
    let second = session(.scene(.cafe), level: 1, practised: Dictionary(uniqueKeysWithValues: ids(first).map { ($0, 1) }))
    #expect(Set(ids(first)).isDisjoint(with: ids(second)))
    #expect(Set(ids(first).map { $0.split(separator: ".")[1] }).count == 5)
  }

  @Test func unsureSessionOpensWithAnAnywhereQuestion() {
    for level in [1, 5] {
      let sets = session(.scene(.cafe), opener: .anywhere, level: level).items.map(\.set)
      #expect(sets.first == .anywhere)
      #expect(sets.dropFirst().allSatisfy { $0 == .scene(.cafe) })
    }
  }

  @Test func switchingKeepsAnsweredQuestions() {
    var random = Seeded(state: 1)
    var session = session(.scene(.cafe), level: 1)
    let before = session.items.map(\.id)
    session.advance()
    session.advance()
    session.switchRemaining(to: .scene(.trainStation), keepingCurrent: false, level: 1, timesPractised: [:], maker: maker, using: &random)
    #expect(session.items.count == 5)
    #expect(Array(session.items.map(\.id).prefix(2)) == Array(before.prefix(2)))
    #expect(session.items[2...].allSatisfy { $0.set == .scene(.trainStation) })

    let after = session.items.map(\.id)
    session.switchRemaining(to: .scene(.trainStation), keepingCurrent: false, level: 1, timesPractised: [:], maker: maker, using: &random)
    #expect(session.items.map(\.id) == after, "tapping the same scene changes nothing")
  }

  @Test func lateGuessLeavesTheQuestionOnScreen() {
    var random = Seeded(state: 1)
    var session = session(.anywhere, level: 1)
    let first = session.items[0].id
    session.switchRemaining(to: .scene(.cafe), keepingCurrent: true, level: 1, timesPractised: [:], maker: maker, using: &random)
    #expect(session.items[0].id == first)
    #expect(session.items.dropFirst().allSatisfy { $0.set == .scene(.cafe) })
  }

  @Test func switchingAFinishedSessionIsSafe() {
    var random = Seeded(state: 1)
    var session = session(.anywhere, level: 5)
    for _ in 0..<3 { session.advance() }
    session.switchRemaining(to: .scene(.cafe), keepingCurrent: true, level: 5, timesPractised: [:], maker: maker, using: &random)
    #expect(session.current == nil && session.items.count == 3)
  }
}
