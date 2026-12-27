import Core
import SwiftUI

/// One question, or one line of a dialogue, with its feedback.
struct ItemView: View {
  let model: NowModel
  let item: Session.Item

  @State private var text = ""
  @State private var picked: [Int] = []
  @State private var option: String?
  @State private var isTextShown = false
  @FocusState private var isTyping: Bool

  var body: some View {
    ScrollViewReader { scroll in
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          switch item {
          case .phrase(let exercise):
            if model.isIntroducing { introduction(exercise) } else { question(exercise) }
          case .dialogue(let dialogue):
            line(dialogue)
          }
          if let feedback = model.feedback {
            FeedbackView(feedback: feedback, isSlow: isSlow, showsFrench: showsFrenchInFeedback, showsEnglish: showsEnglishInFeedback)
              .id("feedback")
          }
        }
        .padding()
      }
      .scrollDismissesKeyboard(.interactively)
      .safeAreaInset(edge: .bottom) {
        button.padding(.horizontal).padding(.vertical, 12).background(Color(.systemGroupedBackground))
      }
      .onChange(of: model.feedback) { withAnimation { scroll.scrollTo("feedback", anchor: .bottom) } }
    }
    .sensoryFeedback(trigger: model.feedback) { _, new in new.map { $0.result == .correct ? .success : .warning } }
  }

  private var isSlow: Bool { if case .phrase(let exercise) = item { exercise.isSlow } else { false } }

  /// Reading and listening questions already show the French above.
  private var showsFrenchInFeedback: Bool {
    guard case .phrase(let exercise) = item else { return true }
    switch exercise.task {
    case .pickSign, .arrange, .type: return true
    case .pickMeaning, .pickDetail: return false
    }
  }

  /// The meaning is news only after a question about a detail.
  private var showsEnglishInFeedback: Bool {
    if case .phrase(let exercise) = item, case .pickDetail = exercise.task { true } else { false }
  }

  // MARK: New phrase

  @ViewBuilder private func introduction(_ exercise: Exercise) -> some View {
    prompt("New phrase")
    FrenchSign(text: exercise.introFr, isSlow: true)
    Text(exercise.introEn).font(.title3)
  }

  // MARK: Question

  @ViewBuilder private func question(_ exercise: Exercise) -> some View {
    switch exercise.task {
    case .pickMeaning(let isAudioOnly):
      let isHidden = isAudioOnly && !isTextShown && model.feedback == nil
      prompt(isAudioOnly ? "What do you hear?" : "What does this mean?")
      FrenchSign(text: exercise.fr, isSlow: exercise.isSlow, isHidden: isHidden)
      if isHidden { Button("Can't listen now? Show the text") { isTextShown = true }.font(.subheadline) }
      options(exercise)
    case .pickSign:
      prompt("Which sign says this?")
      Text(exercise.en).font(.title2.weight(.semibold))
      options(exercise)
    case .pickDetail(let question):
      prompt(exercise.skill == .signs ? "You see this sign" : "Someone tells you this")
      FrenchSign(text: exercise.fr, isSlow: exercise.isSlow)
      Text(question).font(.title3.weight(.semibold))
      options(exercise)
    case .arrange(let tiles):
      prompt("Say this in French")
      Text(exercise.en).font(.title2.weight(.semibold))
      arrange(tiles)
    case .type:
      prompt(exercise.level == 4 ? "Say this in French. The details have changed" : "Say this in French")
      Text(exercise.en).font(.title2.weight(.semibold))
      answerField
    }
  }

  @ViewBuilder private func line(_ dialogue: DialogueExercise) -> some View {
    let turn = dialogue.turns[model.turn]
    prompt("Conversation, reply \(model.turn + 1) of \(dialogue.turns.count)")
    FrenchSign(text: turn.theySay, isSlow: false)
    if model.feedback != nil { Text(turn.theySayEn).foregroundStyle(.secondary) }
    Text(turn.youShould).font(.title3.weight(.semibold))
    answerField
  }

  private func prompt(_ text: String) -> some View {
    Text(text).font(.subheadline).foregroundStyle(.secondary).accessibilityIdentifier("prompt")
  }

  // MARK: Answering

  private func options(_ exercise: Exercise) -> some View {
    VStack(spacing: 10) {
      ForEach(Array(exercise.options.enumerated()), id: \.element) { index, choice in
        let isAnswer = model.feedback != nil && choice == exercise.answer
        let isMiss = model.feedback != nil && choice == option && !isAnswer
        Button {
          option = choice
          model.pick(choice)
        } label: {
          HStack {
            Text(choice.capitalizedFirst).multilineTextAlignment(.leading)
            Spacer(minLength: 8)
            if isAnswer { Image(systemName: "checkmark").fontWeight(.bold).foregroundStyle(.green) }
            if isMiss { Image(systemName: "xmark").fontWeight(.bold).foregroundStyle(.orange) }
          }
          .padding(16)
          .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
          .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
          .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(isAnswer ? .green : isMiss ? .orange : .clear, lineWidth: 2) }
          .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .allowsHitTesting(model.feedback == nil)  // Disabling would fade the right answer.
        .accessibilityIdentifier("option\(index + 1)")
      }
    }
  }

  private func arrange(_ tiles: [String]) -> some View {
    VStack(alignment: .leading, spacing: 20) {
      FlowLayout {
        ForEach(picked, id: \.self) { index in
          tile(tiles[index], isPicked: true) { picked.removeAll { $0 == index } }
        }
      }
      .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
      .padding(12)
      .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
      .accessibilityElement(children: .contain)
      .accessibilityIdentifier("sentence")
      if model.feedback == nil {
        FlowLayout {
          ForEach(tiles.indices, id: \.self) { index in
            let isUsed = picked.contains(index)
            tile(tiles[index], isPicked: false) { picked.append(index) }
              .opacity(isUsed ? 0.25 : 1)
              .disabled(isUsed)
              .accessibilityIdentifier("tile")
          }
        }
      }
    }
    .allowsHitTesting(model.feedback == nil)
  }

  private func tile(_ word: String, isPicked: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(word)
        .font(.body.weight(.medium))
        .padding(.horizontal, 14)
        .frame(minHeight: 44)
        .foregroundStyle(.white)
        .background(Color.sign, in: .rect(cornerRadius: 10))
    }
    .buttonStyle(.plain)
  }

  private var answerField: some View {
    TextField("Type in French", text: $text, axis: .vertical)
      .font(.title3)
      .lineLimit(2...4)
      .autocorrectionDisabled()
      .textInputAutocapitalization(.never)
      .submitLabel(.done)
      .focused($isTyping)
      .disabled(model.feedback != nil)
      .padding(16)
      .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 14))
      .onAppear { isTyping = true }
      .onChange(of: text) { _, new in
        // A growing text field adds a line break on Return instead of submitting.
        if new.contains("\n") {
          text = new.replacingOccurrences(of: "\n", with: "")
          check()
        }
      }
      .accessibilityIdentifier("answerField")
  }

  private var isTyped: Bool {
    switch item {
    case .phrase(let exercise): exercise.task == .type
    case .dialogue: true
    }
  }

  private var tiles: [String]? {
    if case .phrase(let exercise) = item, case .arrange(let tiles) = exercise.task { tiles } else { nil }
  }

  private func check() {
    if let tiles {
      model.arrange(picked.map { tiles[$0] }.joined(separator: " "))
    } else if !text.trimmingCharacters(in: .whitespaces).isEmpty {
      isTyping = false
      model.type(text)
    }
  }

  @ViewBuilder private var button: some View {
    if model.feedback != nil {
      MainButton("Continue") { model.next() }.accessibilityIdentifier("next")
    } else if model.isIntroducing {
      MainButton("Try it") { model.finishIntroduction() }.accessibilityIdentifier("try")
    } else if isTyped {
      HStack(spacing: 12) {
        Button("Show me") {
          isTyping = false
          model.showAnswer()
        }
        .buttonStyle(.bordered).controlSize(.large)
        MainButton("Check", action: check)
          .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
          .accessibilityIdentifier("check")
      }
    } else if tiles != nil {
      MainButton("Check", action: check).disabled(picked.isEmpty).accessibilityIdentifier("check")
    }
  }
}

struct FeedbackView: View {
  let feedback: NowModel.Feedback
  let isSlow: Bool
  let showsFrench: Bool
  let showsEnglish: Bool

  var body: some View {
    VStack(alignment: .leading, spacing: 12) {
      Label(feedback.headline, systemImage: feedback.result.symbol)
        .font(.headline)
        .foregroundStyle(feedback.result == .notRecognised ? AnyShapeStyle(.primary) : AnyShapeStyle(feedback.result.color))
        .accessibilityIdentifier("feedback")
      if let note = feedback.note { Text(note).accessibilityIdentifier("note") }
      if showsFrench { FrenchSign(text: feedback.fr, isSlow: isSlow) }
      if showsEnglish { Text(feedback.en).foregroundStyle(.secondary) }
    }
  }
}
