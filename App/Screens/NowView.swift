import Core
import SwiftUI

/// The launch screen: scene bar on top, one question below.
struct NowView: View {
  @Bindable var model: NowModel

  var body: some View {
    NavigationStack {
      VStack(spacing: 0) {
        SceneBar(model: model)
        content.frame(maxWidth: .infinity, maxHeight: .infinity)
      }
      .background(Color(.systemGroupedBackground))
      .toolbar {
        if model.phase != .finished, let session = model.session {
          ToolbarItem(placement: .topBarLeading) {
            Text("Question \(min(session.position + 1, session.items.count)) of \(session.items.count)")
              .font(.subheadline).foregroundStyle(.secondary).fixedSize()
              .accessibilityIdentifier("position")
          }
          .sharedBackgroundVisibility(.hidden)
        }
        // Until Phase 2 moves the level by itself.
        ToolbarItem(placement: .topBarTrailing) {
          Menu("Level \(model.level)") {
            Picker("Level", selection: $model.level) {
              ForEach(1...5, id: \.self) { Text("Level \($0)").tag($0) }
            }
          }
          .fixedSize()
        }
      }
      .toolbarTitleDisplayMode(.inline)
    }
  }

  @ViewBuilder private var content: some View {
    switch model.phase {
    case .detecting:
      ProgressView("Working out where you are")
    case .asking:
      if let item = model.session?.current {
        ItemView(model: model, item: item)
          // A fresh view for each question and each dialogue line, so typed text and tiles start empty.
          .id("\(item.id) \(model.turn) \(model.isIntroducing)")
      }
    case .finished:
      SummaryView(model: model)
    }
  }
}

/// The guess and the next two, then every scene under More.
struct SceneBar: View {
  let model: NowModel

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 8) {
        ScrollView(.horizontal) {
          HStack(spacing: 8) {
            if model.phase != .detecting, model.chosen == nil { chip("Anywhere", "text.bubble.fill", isOn: true) {} }
            ForEach(Array(model.offered.enumerated()), id: \.element) { index, scene in
              chip(scene.title, scene.symbol, isOn: scene == model.chosen) { model.choose(scene) }
                .accessibilityIdentifier("scene\(index + 1)")
            }
          }
        }
        .scrollIndicators(.hidden)
        Menu {
          ForEach(Core.Scene.allCases, id: \.self) { scene in
            Button(scene.title, systemImage: scene.symbol) { model.choose(scene) }
          }
          Divider()
          Button("Anywhere", systemImage: "text.bubble.fill") { model.choose(nil) }
        } label: {
          Text(model.offered.isEmpty ? "Where are you?" : "More")
            .font(.subheadline.weight(.medium)).padding(.horizontal, 6).frame(minHeight: 40)
        }
        .accessibilityIdentifier("more")
      }
      if let chosen = model.chosen, model.currentSet == .anywhere {
        Text("No \(chosen.title.lowercased()) phrases yet. These work anywhere.")
          .font(.footnote).foregroundStyle(.secondary)
          .accessibilityIdentifier("fallback")
      }
    }
    .padding(.horizontal)
    .padding(.vertical, 8)
  }

  private func chip(_ title: String, _ symbol: String, isOn: Bool, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      HStack(spacing: 6) {
        if isOn { Image(systemName: symbol).accessibilityHidden(true) }
        Text(title)
      }
      .font(.subheadline.weight(isOn ? .semibold : .regular))
      .padding(.horizontal, 12)
      .frame(minHeight: 40)
      .foregroundStyle(isOn ? Color(.systemBackground) : Color.primary)
      .background(isOn ? Color.primary : Color(.secondarySystemGroupedBackground), in: .capsule)
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(isOn ? .isSelected : [])
  }
}

struct SummaryView: View {
  let model: NowModel

  private var right: Int { model.practised.count { $0.result == .correct } }
  private var unknown: Int { model.practised.count { $0.result == .notRecognised } }
  private var marked: Int { model.practised.count - unknown }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        VStack(alignment: .leading, spacing: 4) {
          Text(marked == 0 ? "Session done" : "\(right) of \(marked) right")
            .font(.largeTitle.bold())
            .accessibilityIdentifier("score")
          if unknown > 0 {
            Text("\(unknown) I didn't recognise. \(unknown == 1 ? "It doesn't" : "They don't") count.").foregroundStyle(.secondary)
          }
        }
        VStack(spacing: 0) {
          ForEach(model.practised) { item in
            HStack(alignment: .firstTextBaseline, spacing: 12) {
              Image(systemName: item.result.symbol).foregroundStyle(item.result.color)
                .accessibilityLabel(item.result.label)
              VStack(alignment: .leading, spacing: 2) {
                Text(item.fr.withFrenchSpacing).font(.body.weight(.medium))
                Text(item.en).font(.subheadline).foregroundStyle(.secondary)
              }
              Spacer(minLength: 0)
            }
            .padding(.vertical, 12)
            if item.id != model.practised.last?.id { Divider() }
          }
        }
        .padding(.horizontal, 16)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
      }
      .padding()
    }
    .safeAreaInset(edge: .bottom) {
      MainButton("Keep going") { model.begin() }.accessibilityIdentifier("again")
        .padding(.horizontal).padding(.vertical, 12).background(Color(.systemGroupedBackground))
    }
  }
}

extension Answer.Result {
  var symbol: String {
    switch self {
    case .correct: "checkmark.circle.fill"
    case .mistake: "arrow.uturn.backward.circle.fill"
    case .notRecognised: "questionmark.circle.fill"
    }
  }
  var color: Color {
    switch self {
    case .correct: .green
    case .mistake: .orange
    case .notRecognised: .secondary
    }
  }
  var label: String {
    switch self {
    case .correct: "Right"
    case .mistake: "To review"
    case .notRecognised: "Not recognised"
    }
  }
}
