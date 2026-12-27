import Foundation

public enum Verdict: Equatable, Sendable {
  /// `answer` is the accepted sentence it matched. `isExact` is false when a misspelt long word was forgiven.
  case correct(answer: String, isExact: Bool)
  case knownMistake(note: String)
  /// Not on the list. It may still be good French, so it is never called wrong.
  case notRecognised
}

/// Marks typed French against a list of accepted answers. PLAN.md section 6.
/// Prepares the answers once, so grading many attempts is cheap.
public struct Grader: Sendable {
  private struct Candidate {
    var text: String
    var short: [Word]
    var joinedFull, joinedShort: String
  }
  private let candidates: [Candidate]
  private let mistakes: [(pattern: [String], mistake: Mistake)]

  public init(accepted: [String], mistakes: [Mistake] = []) {
    candidates = accepted.map { text in
      let full = Self.words(in: text), short = Self.withoutPoliteness(full)
      return Candidate(text: text, short: short, joinedFull: Self.joined(full), joinedShort: Self.joined(short))
    }
    self.mistakes = mistakes.map { (Self.words(in: $0.match).map(\.plain), $0) }
  }

  public static func grade(_ typed: String, accepted: [String], mistakes: [Mistake] = []) -> Verdict {
    Grader(accepted: accepted, mistakes: mistakes).grade(typed)
  }

  public func grade(_ typed: String) -> Verdict {
    let answer = Self.words(in: typed)
    guard !answer.isEmpty else { return .notRecognised }
    let core = Self.withoutPoliteness(answer)

    // Spaces are ignored, so "sil vous plait" and "aller retour" pass.
    let joinedAnswer = Self.joined(answer), joinedCore = Self.joined(core)
    if let match = candidates.first(where: { $0.joinedFull == joinedAnswer || $0.joinedShort == joinedCore }) {
      return .correct(answer: match.text, isExact: true)
    }
    for (pattern, mistake) in mistakes {
      let found = mistake.whole == true ? core.map(\.plain) == pattern : Self.contains(answer.map(\.plain), pattern)
      if found { return .knownMistake(note: mistake.note) }
    }
    for candidate in candidates {
      if let note = Self.genderNote(core, expected: candidate.short) { return .knownMistake(note: note) }
    }
    for candidate in candidates
    where core.count == candidate.short.count && zip(core, candidate.short).allSatisfy({ Self.isClose($0.plain, to: $1.plain) }) {
      return .correct(answer: candidate.text, isExact: false)
    }
    return .notRecognised
  }

  // MARK: Words

  struct Word: Equatable {
    /// As written, with accents.
    var original: String
    /// Lower case, no accents, numbers as digits.
    var plain: String
  }

  static func words(in text: String) -> [Word] {
    var text = text.lowercased()
    for (from, to) in [("€", " euros "), ("œ", "oe"), ("æ", "ae")] { text = text.replacingOccurrences(of: from, with: to) }
    // Digits and letters split into separate words, so "14h20" and "14 h 20" are the same.
    var raw: [String] = []
    var last: Character?
    for character in text {
      if character.isLetter || character.isNumber {
        if let last, last.isLetter && character.isLetter || last.isNumber && character.isNumber {
          raw[raw.count - 1].append(character)
        } else {
          raw.append(String(character))
        }
      }
      last = character
    }
    var words: [Word] = []
    for original in raw {
      var plain = fold(original)
      if plain == "svp" {
        words += ["s", "il", "vous", "plaît"].map { Word(original: $0, plain: fold($0)) }
        continue
      }
      if let number = numbers[plain] { plain = String(number) }
      if let last = words.last, last.plain == "10", let digit = Int(plain), (7...9).contains(digit), original.first?.isLetter == true {
        words[words.count - 1] = Word(original: "\(last.original)-\(original)", plain: String(10 + digit))  // dix-sept
        continue
      }
      if plain == "heure" || plain == "heures", let last = words.last, Int(last.plain) != nil { plain = "h" }
      words.append(Word(original: original, plain: plain))
    }
    return words
  }

  private static func fold(_ word: String) -> String {
    word.folding(options: .diacriticInsensitive, locale: Locale(identifier: "fr_FR"))
  }

  /// "un" and "une" stay words, because their gender matters.
  static let numbers: [String: Int] = [
    "deux": 2, "trois": 3, "quatre": 4, "cinq": 5, "six": 6, "sept": 7, "huit": 8, "neuf": 9, "dix": 10, "onze": 11,
    "douze": 12, "treize": 13, "quatorze": 14, "quinze": 15, "seize": 16, "vingt": 20, "trente": 30, "quarante": 40,
    "cinquante": 50, "soixante": 60, "cent": 100,
  ]

  private static func joined(_ words: [Word]) -> String { words.map(\.plain).joined() }

  private static func contains(_ words: [String], _ pattern: [String]) -> Bool {
    guard !pattern.isEmpty, words.count >= pattern.count else { return false }
    return (0...(words.count - pattern.count)).contains { Array(words[$0..<($0 + pattern.count)]) == pattern }
  }

  // MARK: Politeness

  private static let openers = [["bonjour"], ["bonsoir"], ["excusez", "moi"], ["pardon"], ["madame"], ["monsieur"]]
  private static let closers = [["merci"], ["madame"], ["monsieur"]]

  /// Greetings and "please" are welcome but never required, unless they are the whole answer.
  static func withoutPoliteness(_ words: [Word]) -> [Word] {
    var rest = words
    func matches(_ slice: ArraySlice<Word>, _ pattern: [String]) -> Bool { slice.map(\.plain) == pattern }

    // "s'il vous plaît", also written "sil vous plait" or "s'il vous plais".
    var index = 0
    while index < rest.count {
      let length = rest[index...].prefix(2).map(\.plain) == ["s", "il"] ? 2 : rest[index].plain == "sil" ? 1 : 0
      if length > 0, index + length + 1 < rest.count, rest[index + length].plain == "vous",
        rest[index + length + 1].plain.hasPrefix("pl")
      {
        rest.removeSubrange(index...(index + length + 1))
      } else {
        index += 1
      }
    }
    while let opener = openers.first(where: { matches(rest.prefix($0.count), $0) }) { rest.removeFirst(opener.count) }
    while let closer = closers.first(where: { matches(rest.suffix($0.count), $0) }) { rest.removeLast(closer.count) }
    return rest.isEmpty ? words : rest
  }

  // MARK: Near misses

  private static let genderPairs = [
    ["un", "une"], ["le", "la"], ["mon", "ma"], ["ce", "cette"], ["quel", "quelle"], ["bon", "bonne"],
  ]

  /// A note when the only thing wrong is the gender of a small word, such as "une billet".
  private static func genderNote(_ typed: [Word], expected: [Word]) -> String? {
    guard typed.count == expected.count else { return nil }
    var note: String?
    for (index, (mine, right)) in zip(typed, expected).enumerated() where mine.plain != right.plain {
      if genderPairs.contains(where: { $0.contains(mine.plain) && $0.contains(right.plain) }) {
        let next = index + 1 < expected.count ? " " + expected[index + 1].original : ""
        note = note ?? "It's “\(right.original)\(next)”, not “\(mine.original)\(next)”."
      } else if !isClose(mine.plain, to: right.plain) {
        return nil
      }
    }
    return note
  }

  /// One wrong letter is forgiven in words of 6 or more letters, never in numbers.
  static func isClose(_ typed: String, to expected: String) -> Bool {
    if typed == expected { return true }
    guard expected.count >= 6, Int(expected) == nil, Int(typed) == nil else { return false }
    return isOneEditApart(Array(typed), Array(expected))
  }

  private static func isOneEditApart(_ a: [Character], _ b: [Character]) -> Bool {
    guard abs(a.count - b.count) <= 1 else { return false }
    let start = zip(a, b).prefix { $0 == $1 }.count
    let restA = Array(a[start...]), restB = Array(b[start...])
    if a.count == b.count {
      if restA.dropFirst() == restB.dropFirst() { return true }
      // Two neighbouring letters swapped.
      return restA.count >= 2 && restA[0] == restB[1] && restA[1] == restB[0] && restA.dropFirst(2) == restB.dropFirst(2)
    }
    return a.count > b.count ? Array(restA.dropFirst()) == restB : restA == Array(restB.dropFirst())
  }
}
