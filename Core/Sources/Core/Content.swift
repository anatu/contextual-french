import Foundation

/// A changeable part of a phrase, such as the city in "un billet pour {city}".
public struct SlotValue: Codable, Equatable, Sendable {
  public var fr: String
  public var en: String
  /// Other French that means the same and is also accepted.
  public var also: [String]?
}

/// A listed mistake. `match` is a run of whole words; accents, case and punctuation do not matter.
public struct Mistake: Codable, Equatable, Sendable {
  public var match: String
  public var note: String
  /// The mistake must be the entire answer, not a part of it.
  public var whole: Bool?
}

/// A question about something the learner read or heard, for levels 3 and 4.
public struct DetailQuestion: Codable, Equatable, Sendable {
  public var en: String
  /// Ask for this slot's value. The slot's other values are the wrong options.
  public var slot: String?
  /// Or fixed options, the right one first.
  public var options: [String]?
}

public struct Phrase: Codable, Equatable, Sendable, Identifiable {
  public var id: String
  public var skill: Skill
  public var fr: String
  public var en: String
  public var slots: [String: [SlotValue]]?
  public var accepted: [String]?
  public var wrongMeanings: [String]
  public var mistakes: [Mistake]?
  public var ask: DetailQuestion?

  /// Level 4 needs a detail it can change.
  public var canChange: Bool {
    let hasChoice = slots?.values.contains { $0.count > 1 } ?? false
    let changes = hasChoice || fr.contains("{time}")
    return skill.isSpoken ? changes : changes && ask?.slot != nil
  }
}

public struct Dialogue: Codable, Equatable, Sendable, Identifiable {
  public struct Turn: Codable, Equatable, Sendable {
    public var theySay: String
    public var theySayEn: String
    public var youShould: String
    /// The first one is shown as the model answer.
    public var accepted: [String]
    public var mistakes: [Mistake]?
  }
  public var id: String
  public var turns: [Turn]
}

/// Everything in `Content/`.
public struct Library: Sendable {
  struct SetFile: Decodable {
    var set: PhraseSet
    var phrases: [Phrase]
    var dialogues: [Dialogue]
  }
  struct CommonFile: Decodable {
    /// `<name>` in an accepted answer stands for any of these.
    var shortcuts: [String: [String]]
    /// Mistakes that can turn up in any answer.
    var mistakes: [Mistake]
  }

  public private(set) var phrases: [PhraseSet: [Phrase]] = [:]
  public private(set) var dialogues: [PhraseSet: [Dialogue]] = [:]
  public let shortcuts: [String: [String]]
  public let commonMistakes: [Mistake]

  public init(common: Data, sets: [Data]) throws {
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let shared = try decoder.decode(CommonFile.self, from: common)
    shortcuts = shared.shortcuts
    commonMistakes = shared.mistakes
    for data in sets {
      let file = try decoder.decode(SetFile.self, from: data)
      phrases[file.set] = file.phrases
      dialogues[file.set] = file.dialogues
    }
  }

  public init(folder: URL) throws {
    let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
      .filter { $0.pathExtension == "json" && $0.lastPathComponent != "common.json" }
    try self.init(
      common: Data(contentsOf: folder.appending(path: "common.json")), sets: files.map { try Data(contentsOf: $0) })
  }

  public func has(_ set: PhraseSet) -> Bool { phrases[set]?.isEmpty == false }
}
