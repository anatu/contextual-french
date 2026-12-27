import Foundation

/// A short run of questions: five, or at level 5 one dialogue between two phrases.
public struct Session: Sendable {
  public enum Item: Sendable, Identifiable {
    case phrase(Exercise)
    case dialogue(DialogueExercise)

    public var id: UUID {
      switch self {
      case .phrase(let exercise): exercise.id
      case .dialogue(let dialogue): dialogue.id
      }
    }
    public var set: PhraseSet {
      switch self {
      case .phrase(let exercise): exercise.set
      case .dialogue(let dialogue): dialogue.set
      }
    }
    var contentID: String {
      switch self {
      case .phrase(let exercise): exercise.phraseID
      case .dialogue(let dialogue): dialogue.dialogueID
      }
    }
  }

  public private(set) var items: [Item]
  public private(set) var position = 0

  public var current: Item? { position < items.count ? items[position] : nil }
  public mutating func advance() { position += 1 }

  /// - Parameter opener: the set for the first question, when it differs. Used while the scene is unsure.
  public init(
    set: PhraseSet, opener: PhraseSet? = nil, level: Int, timesPractised: [String: Int], maker: ExerciseMaker,
    using random: inout some RandomNumberGenerator
  ) {
    items = []
    if let opener, opener != set {
      items = Self.items(from: opener, slots: 0..<1, level: level, used: [], timesPractised, maker, &random)
    }
    items += Self.items(
      from: set, slots: items.count..<Self.length(level), level: level, used: items.map(\.contentID), timesPractised, maker, &random)
  }

  /// Switches the questions not yet answered to another set. Answered ones stay.
  /// - Parameter keepingCurrent: true leaves the question on screen alone.
  public mutating func switchRemaining(
    to set: PhraseSet, keepingCurrent: Bool, level: Int, timesPractised: [String: Int], maker: ExerciseMaker,
    using random: inout some RandomNumberGenerator
  ) {
    let start = min(position + (keepingCurrent ? 1 : 0), items.count)
    guard items[start...].contains(where: { $0.set != set }) else { return }
    let kept = Array(items[..<start])
    items = kept + Self.items(
      from: set, slots: start..<max(start, items.count), level: level, used: kept.map(\.contentID), timesPractised, maker, &random)
  }

  static func length(_ level: Int) -> Int { level == 5 ? 3 : 5 }

  private static func items(
    from set: PhraseSet, slots: Range<Int>, level: Int, used: [String], _ timesPractised: [String: Int], _ maker: ExerciseMaker,
    _ random: inout some RandomNumberGenerator
  ) -> [Item] {
    var used = used
    var skills: Set<Skill> = []
    var result: [Item] = []
    for slot in slots {
      if level == 5, slot == 1 {
        let dialogues = (maker.library.dialogues[set] ?? []).enumerated()
        if let next = dialogues.min(by: { (timesPractised[$0.element.id] ?? 0, $0.offset) < (timesPractised[$1.element.id] ?? 0, $1.offset) }) {
          result.append(.dialogue(maker.exercise(for: next.element, in: set)))
          continue
        }
      }
      // Least practised first, then the order in the file, taking each skill once before repeating one.
      let open = (maker.library.phrases[set] ?? []).enumerated()
        .filter { !used.contains($0.element.id) && (level < 4 || $0.element.canChange) }
        .sorted { (timesPractised[$0.element.id] ?? 0, $0.offset) < (timesPractised[$1.element.id] ?? 0, $1.offset) }
        .map(\.element)
      if !open.contains(where: { !skills.contains($0.skill) }) { skills = [] }
      guard let phrase = open.first(where: { !skills.contains($0.skill) }) else { break }
      used.append(phrase.id)
      skills.insert(phrase.skill)
      result.append(.phrase(maker.exercise(for: phrase, in: set, level: min(level, 4), using: &random)))
    }
    return result
  }
}
