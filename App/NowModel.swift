import Core
import CoreLocation
import Observation
import OSLog

/// Runs one open of the app: find the scene, ask the questions, save the answers.
@MainActor @Observable
final class NowModel {
  enum Phase { case detecting, asking, finished }

  struct Feedback: Equatable {
    var result: Answer.Result
    var headline: String
    var note: String?
    /// The French to show, with its meaning.
    var fr, en: String
  }

  struct Practised: Identifiable {
    let id = UUID()
    var fr, en: String
    var result: Answer.Result
  }

  private(set) var phase = Phase.detecting
  /// Best guess first. Empty when nothing is known.
  private(set) var ranked: [RankedScene] = []
  /// The scene in use. Nil means Anywhere.
  private(set) var chosen: Core.Scene?
  private(set) var hasTapped = false
  private(set) var session: Session?
  /// A new phrase is shown before it is asked.
  private(set) var isIntroducing = false
  /// Which line of a dialogue is on screen.
  private(set) var turn = 0
  private(set) var feedback: Feedback?
  private(set) var practised: [Practised] = []

  /// Set by hand until Phase 2 adds the level rules.
  var level = min(max(UserDefaults.standard.integer(forKey: "level"), 1), 5) {
    didSet {
      UserDefaults.standard.set(level, forKey: "level")
      if phase != .detecting { begin() }
    }
  }

  let library: Library
  private let store: Store
  private var maker: ExerciseMaker
  private var random = SystemRandomNumberGenerator()
  private var turnResults: [Answer.Result] = []

  private var sensing: Task<Void, Never>?
  private var deadline: Task<Void, Never>?
  private var clock = ContinuousClock.now
  private var location: CLLocation?
  private var speed: Double?
  /// Kept so a late speed reading can re-rank without a new lookup.
  private var lookup: (places: [NearbyPlace], transit: [NearbyPlace])?
  private let log = Logger(subsystem: Bundle.main.bundleIdentifier ?? "", category: "sensing")

  init(library: Library, store: Store) {
    self.library = library
    self.store = store
    maker = ExerciseMaker(library: library, now: .now)
  }

  // MARK: Opening

  func opened(after secondsAway: TimeInterval) {
    if phase == .finished || secondsAway > 300 || session == nil {
      phase = .detecting
      ranked = []
      chosen = nil
      hasTapped = false
      session = nil
      feedback = nil
      sense()
    } else if ranked.isEmpty, !hasTapped {
      sense()  // Perhaps back from turning location on in Settings.
    }
  }

  private func sense() {
    sensing?.cancel()
    location = nil
    speed = nil
    lookup = nil
    clock = .now
    startDeadline()
    sensing = Task {
      for await event in LocationReader.events() {
        if Task.isCancelled { return }
        switch event {
        case .asking: deadline?.cancel()
        case .answered:
          clock = .now
          startDeadline()
        case .unavailable: show([])
        case .fix(let fix): received(fix)
        }
        // Long enough to learn whether the phone is moving, short enough to spare the battery.
        if location != nil, clock.duration(to: .now) > .seconds(15) { return }
      }
    }
  }

  /// A question must appear within 3 seconds, whatever the network does.
  private func startDeadline() {
    deadline?.cancel()
    deadline = Task {
      try? await Task.sleep(for: .seconds(2.5))
      guard !Task.isCancelled, phase == .detecting else { return }
      show(SceneRanker.rankWithoutMap(speed: speed, remembered: location.flatMap(store.rememberedScene)))
    }
  }

  private func received(_ fix: CLLocation) {
    let wasMoving = ranked.first?.scene == .onTheMove
    if fix.speed >= 0 { speed = fix.speed }
    if location == nil {
      if fix.horizontalAccuracy <= 100 {
        use(fix)
      } else {
        // Give a poor first position one second to improve.
        Task {
          try? await Task.sleep(for: .seconds(1))
          if location == nil { use(fix) }
        }
      }
    } else if !wasMoving, lookup != nil {
      let new = rankNow()
      if new.first?.scene == .onTheMove { show(new) }
    }
  }

  private func use(_ fix: CLLocation) {
    location = fix
    Task {
      do {
        async let places = NearbyPlaces.everything(near: fix)
        async let transit = NearbyPlaces.transit(near: fix)
        let found = try await (NearbyPlaces.forRanking(places), NearbyPlaces.forRanking(transit))
        guard location == fix else { return }  // A newer open has started.
        lookup = found
        show(rankNow())
      } catch {
        log.error("Lookup failed: \(error.localizedDescription)")
        guard location == fix else { return }
        show(SceneRanker.rankWithoutMap(speed: speed, remembered: store.rememberedScene(at: fix)))
      }
    }
  }

  private func rankNow() -> [RankedScene] {
    SceneRanker.rank(
      places: lookup?.places ?? [], transit: lookup?.transit ?? [], speed: speed,
      remembered: location.flatMap(store.rememberedScene))
  }

  /// Takes a new guess. It never replaces a question already on screen, or a scene the user chose.
  private func show(_ guess: [RankedScene]) {
    deadline?.cancel()
    if guess.isEmpty, !ranked.isEmpty { return }
    ranked = guess
    if !hasTapped {
      chosen = guess.first?.scene
      if let chosen, SceneRanker.isSure(guess) { store.recordVisit(chosen, at: location) }
    }
    switch phase {
    case .detecting:
      begin(opener: hasTapped || SceneRanker.isSure(guess) ? nil : .anywhere)
      let seconds = clock.duration(to: .now) / .seconds(1)
      log.info("First question after \(seconds, format: .fixed(precision: 2)) s, \(guess.count) guesses")
    case .asking: switchRemaining(keepingCurrent: true)
    case .finished: break
    }
  }

  // MARK: Choosing a scene

  /// The three scenes in the bar. A scene picked from the full list goes first.
  var offered: [Core.Scene] {
    var scenes = ranked.prefix(3).map(\.scene)
    if let chosen, !scenes.contains(chosen) { scenes = [chosen] + scenes.prefix(2) }
    return scenes
  }

  var currentSet: PhraseSet {
    guard let chosen, library.has(.scene(chosen)) else { return .anywhere }
    return .scene(chosen)
  }

  func choose(_ scene: Core.Scene?) {
    hasTapped = true
    chosen = scene
    if let scene {
      store.recordVisit(scene, at: location)
      if let location { store.recordTap(scene, at: location) }
    }
    switch phase {
    case .detecting, .finished: begin()
    case .asking: switchRemaining(keepingCurrent: feedback != nil || turn > 0)
    }
  }

  // MARK: Session

  func begin(opener: PhraseSet? = nil) {
    maker = ExerciseMaker(library: library, now: .now)
    session = Session(
      set: currentSet, opener: opener, level: level, timesPractised: store.timesPractised(), maker: maker, using: &random)
    practised = []
    phase = .asking
    prepare()
  }

  private func switchRemaining(keepingCurrent: Bool) {
    let before = session?.current?.id
    session?.switchRemaining(
      to: currentSet, keepingCurrent: keepingCurrent, level: level, timesPractised: store.timesPractised(), maker: maker, using: &random)
    if session?.current?.id != before { prepare() }
  }

  private func prepare() {
    feedback = nil
    turn = 0
    turnResults = []
    isIntroducing = false
    if case .phrase(let exercise) = session?.current {
      isIntroducing = store.timesPractised()[exercise.phraseID] == nil
    }
  }

  func finishIntroduction() { isIntroducing = false }

  func next() {
    if case .dialogue(let dialogue) = session?.current, turn + 1 < dialogue.turns.count {
      turn += 1
      feedback = nil
      return
    }
    session?.advance()
    if session?.current == nil { phase = .finished } else { prepare() }
  }

  // MARK: Answers

  func pick(_ option: String) {
    guard case .phrase(let exercise) = session?.current else { return }
    let isRight = option == exercise.answer
    finish(.init(result: isRight ? .correct : .mistake, headline: isRight ? "Correct" : "Not quite", fr: exercise.fr, en: exercise.en))
  }

  /// Tiles leave little room for a good answer that is not listed, so a different order counts as a miss.
  func arrange(_ sentence: String) {
    guard case .phrase(let exercise) = session?.current else { return }
    let isRight = if case .correct = exercise.grade(sentence) { true } else { false }
    finish(.init(result: isRight ? .correct : .mistake, headline: isRight ? "Correct" : "Not quite", fr: exercise.fr, en: exercise.en))
  }

  func type(_ text: String) {
    guard let (verdict, fr, en) = gradeTyped(text) else { return }
    switch verdict {
    case .correct(let answer, let isExact):
      finish(.init(result: .correct, headline: isExact ? "Correct" : "Correct. Check the spelling", fr: isExact ? fr : answer, en: en))
    case .knownMistake(let note):
      finish(.init(result: .mistake, headline: "Nearly", note: note, fr: fr, en: en))
    case .notRecognised:
      finish(
        .init(result: .notRecognised, headline: "I don't know that one", note: "It may still be right. Here is one way to say it.", fr: fr, en: en),
        typed: text)
    }
  }

  func showAnswer() {
    guard let (_, fr, en) = gradeTyped("") else { return }
    finish(.init(result: .mistake, headline: "Here it is", fr: fr, en: en))
  }

  private func gradeTyped(_ text: String) -> (Verdict, fr: String, en: String)? {
    switch session?.current {
    case .phrase(let exercise): (exercise.grade(text), exercise.fr, exercise.en)
    case .dialogue(let dialogue): (dialogue.turns[turn].grade(text), dialogue.turns[turn].accepted[0], dialogue.turns[turn].youShould)
    case nil: nil
    }
  }

  private func finish(_ feedback: Feedback, typed: String? = nil) {
    guard self.feedback == nil, let item = session?.current else { return }
    self.feedback = feedback
    switch item {
    case .phrase(let exercise):
      store.save(
        Answer(itemID: exercise.phraseID, turn: nil, set: exercise.set, level: exercise.level, result: feedback.result, typed: typed, at: .now))
      practised.append(.init(fr: feedback.fr, en: feedback.en, result: feedback.result))
    case .dialogue(let dialogue):
      store.save(
        Answer(itemID: dialogue.dialogueID, turn: turn + 1, set: dialogue.set, level: 5, result: feedback.result, typed: typed, at: .now))
      turnResults.append(feedback.result)
      if turn == dialogue.turns.count - 1 {
        // Two of three turns right counts as one correct answer.
        let right = turnResults.count { $0 == .correct }
        practised.append(
          .init(
            fr: dialogue.turns[0].theySay, en: "Conversation, \(right) of \(turnResults.count) replies right",
            result: right >= 2 ? .correct : turnResults.contains(.mistake) ? .mistake : .notRecognised))
      }
    }
  }
}
