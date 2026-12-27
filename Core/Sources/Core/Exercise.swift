import Foundation

/// One question on screen.
public struct Exercise: Equatable, Sendable, Identifiable {
  public enum Task: Equatable, Sendable {
    /// Pick the English for a phrase. `isAudioOnly` hides the French text.
    case pickMeaning(isAudioOnly: Bool)
    /// Pick the French sign for an English meaning.
    case pickSign
    /// Pick a detail from something read or heard: which platform, what time, what price.
    case pickDetail(question: String)
    /// Put word tiles in order. Two tiles do not belong.
    case arrange(tiles: [String])
    /// Type the French from the English.
    case type
  }

  public var id = UUID()
  public var phraseID: String
  public var set: PhraseSet
  public var skill: Skill
  public var level: Int
  public var task: Task
  public var fr: String
  public var en: String
  /// The phrase with its usual details, shown before a new phrase is asked. Differs from `fr` at level 4.
  public var introFr: String
  public var introEn: String
  /// For the pick tasks.
  public var options: [String] = []
  public var answer = ""
  /// For arrange and type. The model answer comes first.
  public var accepted: [String] = []
  public var mistakes: [Mistake] = []

  /// Spoken slowly until level 4.
  public var isSlow: Bool { level < 4 }

  public func grade(_ typed: String) -> Verdict { Grader.grade(typed, accepted: accepted, mistakes: mistakes) }
}

public struct DialogueExercise: Equatable, Sendable, Identifiable {
  public struct Turn: Equatable, Sendable {
    public var theySay, theySayEn, youShould: String
    public var accepted: [String]
    public var mistakes: [Mistake]

    public func grade(_ typed: String) -> Verdict { Grader.grade(typed, accepted: accepted, mistakes: mistakes) }
  }
  public var id = UUID()
  public var dialogueID: String
  public var set: PhraseSet
  public var turns: [Turn]
}

/// Turns phrases into questions. PLAN.md section 6.
public struct ExerciseMaker: Sendable {
  public var library: Library
  public var now: Date
  public var calendar = Calendar.current

  public init(library: Library, now: Date) {
    self.library = library
    self.now = now
  }

  public func exercise(for phrase: Phrase, in set: PhraseSet, level: Int, using random: inout some RandomNumberGenerator) -> Exercise {
    let values = pickValues(for: phrase, changed: level >= 4, using: &random)
    func fr(_ text: String) -> String { Template.fill(text, with: values.mapValues(\.fr)) }
    func en(_ text: String) -> String { Template.fill(text, with: values.mapValues(\.en)) }

    let usual = pickValues(for: phrase, changed: false, using: &random)
    var exercise = Exercise(
      phraseID: phrase.id, set: set, skill: phrase.skill, level: level, task: .type, fr: fr(phrase.fr), en: en(phrase.en),
      introFr: Template.fill(phrase.fr, with: usual.mapValues(\.fr)), introEn: Template.fill(phrase.en, with: usual.mapValues(\.en)))
    func pick(_ task: Exercise.Task, answer: String, others: [String]) {
      exercise.task = task
      exercise.answer = answer
      exercise.options = ([answer] + others.prefix(2)).shuffled(using: &random)
    }

    let isListeningAtTwo = level == 2 && phrase.skill == .replies
    if level == 1 || isListeningAtTwo {
      pick(.pickMeaning(isAudioOnly: isListeningAtTwo), answer: exercise.en, others: phrase.wrongMeanings.map(en))
    } else if !phrase.skill.isSpoken, level == 2 {
      let others = (library.phrases[set] ?? []).filter { $0.skill == .signs && $0.id != phrase.id }.shuffled(using: &random)
      let signs = others.map { other in
        Template.fill(other.fr, with: pickValues(for: other, changed: false, using: &random).mapValues(\.fr))
      }
      pick(.pickSign, answer: exercise.fr, others: signs)
    } else if !phrase.skill.isSpoken, let ask = phrase.ask {
      if let slot = ask.slot, let value = values[slot] {
        let others = slot == "time" ? otherTimes(than: value) : (phrase.slots?[slot] ?? []).filter { $0 != value }
        pick(.pickDetail(question: ask.en), answer: value.en, others: others.shuffled(using: &random).map(\.en))
      } else if let options = ask.options {
        pick(.pickDetail(question: ask.en), answer: options[0], others: Array(options.dropFirst()))
      }
    } else {
      exercise.accepted = [exercise.fr]
      for template in phrase.accepted ?? [] {
        exercise.accepted += Template.expand(template, slots: values, shortcuts: library.shortcuts)
      }
      exercise.mistakes = (phrase.mistakes ?? []).map {
        Mistake(match: fr($0.match), note: fr($0.note), whole: $0.whole)
      } + library.commonMistakes
      if level == 2 { exercise.task = .arrange(tiles: tiles(for: exercise, in: set, using: &random)) }
    }
    return exercise
  }

  public func exercise(for dialogue: Dialogue, in set: PhraseSet) -> DialogueExercise {
    DialogueExercise(
      dialogueID: dialogue.id, set: set,
      turns: dialogue.turns.map { turn in
        .init(
          theySay: turn.theySay, theySayEn: turn.theySayEn, youShould: turn.youShould,
          accepted: turn.accepted.flatMap { Template.expand($0, slots: [:], shortcuts: library.shortcuts) },
          mistakes: (turn.mistakes ?? []) + library.commonMistakes)
      })
  }

  // MARK: Slots

  /// Levels 1 to 3 use the first value of each slot. Level 4 changes every slot that can change.
  private func pickValues(for phrase: Phrase, changed: Bool, using random: inout some RandomNumberGenerator) -> [String: SlotValue] {
    var values: [String: SlotValue] = [:]
    for (name, options) in (phrase.slots ?? [:]).sorted(by: { $0.key < $1.key }) {
      values[name] = changed ? options.dropFirst().randomElement(using: &random) ?? options[0] : options[0]
    }
    if phrase.fr.contains("{time}") {
      values["time"] = time(minutesAhead: changed ? Int.random(in: 8...30, using: &random) * 5 : 25)
    }
    return values
  }

  /// Rounded to 5 minutes and written the French way.
  func time(minutesAhead: Int) -> SlotValue {
    let step = 300.0
    let date = Date(timeIntervalSince1970: ((now.timeIntervalSince1970 + Double(minutesAhead) * 60) / step).rounded(.up) * step)
    return Self.time(hour: calendar.component(.hour, from: date), minute: calendar.component(.minute, from: date))
  }

  static func time(hour: Int, minute: Int) -> SlotValue {
    let two = minute < 10 ? "0\(minute)" : "\(minute)"
    return SlotValue(fr: minute == 0 ? "\(hour) h" : "\(hour) h \(two)", en: "\(hour):\(two)")
  }

  private func otherTimes(than value: SlotValue) -> [SlotValue] {
    let parts = value.en.split(separator: ":").compactMap { Int($0) }
    let minutes = parts[0] * 60 + parts[1]
    return [-60, -10, 10, 60].map { shift in
      let other = (minutes + shift + 1440) % 1440
      return Self.time(hour: other / 60, minute: other % 60)
    }
  }

  // MARK: Tiles

  private func tiles(for exercise: Exercise, in set: PhraseSet, using random: inout some RandomNumberGenerator) -> [String] {
    let own = Self.tiles(in: exercise.fr)
    let used = Set(own.map { $0.lowercased() })
    var extras: [String] = []
    for phrase in (library.phrases[set] ?? []).filter({ $0.skill.isSpoken && $0.id != exercise.phraseID }).shuffled(using: &random) {
      let filled = Template.fill(phrase.fr, with: pickValues(for: phrase, changed: false, using: &random).mapValues(\.fr))
      let new = Self.tiles(in: filled).filter { tile in
        tile.count > 2 && !used.contains(tile.lowercased()) && !extras.contains { $0.lowercased() == tile.lowercased() }
      }
      if let tile = new.randomElement(using: &random) { extras.append(tile) }
      if extras.count == 2 { break }
    }
    return (own + extras).shuffled(using: &random)
  }

  /// Lower-case words without punctuation, so a capital does not give away the first one. "S'il vous plaît" is one tile.
  static func tiles(in sentence: String) -> [String] {
    let joined = sentence.replacingOccurrences(of: "s'il vous plaît", with: "s'il\u{A0}vous\u{A0}plaît", options: .caseInsensitive)
    let words = joined.split(separator: " ").map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ".,!?:;")) }.filter { !$0.isEmpty }
    guard let first = words.first else { return [] }
    return [first.prefix(1).lowercased() + first.dropFirst()] + words.dropFirst()
  }
}
