import Core
import SwiftUI

struct ContentView: View {
  let model: FieldTestModel

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 24) {
          guesses
          if model.phase == .ready { truth }
          TallyView(tally: model.tally)
        }
        .padding()
      }
      .navigationTitle("Field test")
      .toolbar {
        ToolbarItem(placement: .topBarLeading) {
          Button("New reading", systemImage: "arrow.clockwise") { model.start() }
        }
        ToolbarItem(placement: .topBarTrailing) {
          ShareLink(item: FieldTestModel.file).disabled(model.log.readings.isEmpty)
        }
      }
    }
  }

  @ViewBuilder private var guesses: some View {
    switch model.phase {
    case .locating: ProgressView("Finding your position")
    case .lookingUp: ProgressView("Looking up nearby places")
    case .blocked(let reason): Label(reason, systemImage: "location.slash")
    case .ready:
      if let error = model.reading.lookupError {
        Label("Lookup failed: \(error)", systemImage: "wifi.slash")
      } else {
        VStack(alignment: .leading, spacing: 8) {
          ForEach(Array(model.reading.guesses.prefix(3).enumerated()), id: \.offset) { index, guess in
            HStack {
              Text("\(index + 1). \(guess.scene.title)")
              Spacer()
              Text(guess.confidence, format: .percent.precision(.fractionLength(0))).foregroundStyle(.secondary)
            }
            .font(index == 0 ? .title2.bold() : .body)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("guess\(index + 1)")
          }
          if let seconds = model.reading.secondsToGuess {
            Text("\(seconds, format: .number.precision(.fractionLength(1))) seconds, \(model.reading.places.count) places nearby")
              .font(.footnote).foregroundStyle(.secondary)
          }
        }
      }
    }
  }

  @ViewBuilder private var truth: some View {
    if model.isSaved {
      HStack {
        Label("Saved", systemImage: "checkmark.circle.fill").foregroundStyle(.green)
        Spacer()
        Button("Undo") { model.undo() }
      }
      .font(.headline)
    } else {
      VStack(alignment: .leading, spacing: 12) {
        Text("Where are you really?").font(.headline)
        LazyVGrid(columns: [GridItem(), GridItem()], spacing: 8) {
          ForEach(Core.Scene.allCases, id: \.self) { scene in
            button(scene.title) { model.save(truth: scene) }
          }
        }
        button("Home, hotel room or none of these") { model.save(truth: nil) }
      }
    }
  }

  private func button(_ title: String, action: @escaping () -> Void) -> some View {
    Button(action: action) { Text(title).frame(maxWidth: .infinity, minHeight: 36) }
      .buttonStyle(.bordered)
  }
}

struct TallyView: View {
  let tally: FieldTestModel.Tally

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      Text("Progress").font(.headline)
      row("Opens", "\(tally.opens) of 40")
      row("Different places", "\(tally.places) of 20")
      row("Right first (goal 50%)", rate(tally.first))
      row("In the top 3 (goal 85%)", rate(tally.topThree))
    }
  }

  private func row(_ name: String, _ value: String) -> some View {
    LabeledContent(name, value: value).accessibilityIdentifier(name)
  }

  private func rate(_ count: Int) -> String {
    tally.scored == 0 ? "–" : "\(count) of \(tally.scored), \((Double(count) / Double(tally.scored)).formatted(.percent.precision(.fractionLength(0))))"
  }
}
