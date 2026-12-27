import Core
import SwiftUI

extension Color {
  /// French always sits on this blue, like a station sign. English never does.
  static let sign = Color(red: 0.04, green: 0.20, blue: 0.45)
}

extension Core.Scene {
  var symbol: String {
    switch self {
    case .trainStation: "train.side.front.car"
    case .metroOrBus: "tram.fill"
    case .onTheMove: "arrow.triangle.turn.up.right.diamond.fill"
    case .cafe: "cup.and.saucer.fill"
    case .bakery: "birthday.cake.fill"
    case .restaurant: "fork.knife"
    case .grocery: "cart.fill"
    case .shop: "bag.fill"
    case .pharmacy: "cross.case.fill"
    case .hotel: "bed.double.fill"
    case .sight: "building.columns.fill"
    case .street: "tree.fill"
    }
  }
}

extension String {
  /// Slot values such as "cancelled" start in lower case. As a button they need a capital.
  var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }

  /// Keeps "s'il vous plaît" on one line, and French punctuation and units with their word.
  var withFrenchSpacing: String {
    replacing("s'il vous plaît", with: "s'il\u{A0}vous\u{A0}plaît").replacing(/\ ([?!:€])/) { "\u{A0}\($0.1)" }
      .replacing(/(\d) h (\d)/) { "\($0.1)\u{A0}h\u{A0}\($0.2)" }
  }
}

/// A French phrase with its play button.
struct FrenchSign: View {
  @Environment(Speaker.self) private var speaker
  var text: String
  var isSlow: Bool
  var isHidden = false

  var body: some View {
    HStack(alignment: .center, spacing: 16) {
      if isHidden {
        Text("Tap to listen").font(.title3.weight(.medium)).opacity(0.85)
      } else {
        Text(text.withFrenchSpacing)
          .font(.title2.weight(.semibold))
          .fixedSize(horizontal: false, vertical: true)
          .environment(\.locale, Locale(identifier: "fr_FR"))
      }
      Spacer(minLength: 0)
      Button("Play", systemImage: "speaker.wave.2.fill") { speaker.say(text, slowly: isSlow) }
        .labelStyle(.iconOnly)
        .font(.title3)
        .frame(width: 48, height: 48)
        .background(.white.opacity(0.18), in: .circle)
        .contentShape(.circle)
        .accessibilityIdentifier("play")
    }
    .foregroundStyle(.white)
    .padding(20)
    .frame(maxWidth: .infinity, minHeight: 104)
    .background(Color.sign, in: .rect(cornerRadius: 20))
  }
}

/// The one main action, always at the bottom.
struct MainButton: View {
  var title: String
  var action: () -> Void

  init(_ title: String, action: @escaping () -> Void) {
    self.title = title
    self.action = action
  }

  var body: some View {
    Button(action: action) { Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 36) }
      .buttonStyle(.borderedProminent)
      .controlSize(.large)
      .tint(.sign)
  }
}

/// Lays tiles out in rows, like text.
struct FlowLayout: Layout {
  var spacing: CGFloat = 8

  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let rows = rows(in: proposal.width ?? .infinity, subviews)
    return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0, height: rows.last.map { $0.y + $0.height } ?? 0)
  }

  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    for row in rows(in: bounds.width, subviews) {
      var x = bounds.minX
      for index in row.items {
        subviews[index].place(at: CGPoint(x: x, y: bounds.minY + row.y), proposal: .unspecified)
        x += subviews[index].sizeThatFits(.unspecified).width + spacing
      }
    }
  }

  private struct Row {
    var items: [Int] = []
    var y: CGFloat = 0, width: CGFloat = 0, height: CGFloat = 0
  }

  private func rows(in width: CGFloat, _ subviews: Subviews) -> [Row] {
    var rows = [Row()]
    for index in subviews.indices {
      let size = subviews[index].sizeThatFits(.unspecified)
      if !rows[rows.count - 1].items.isEmpty, rows[rows.count - 1].width + spacing + size.width > width {
        let last = rows[rows.count - 1]
        rows.append(Row(y: last.y + last.height + spacing))
      }
      let row = rows.count - 1
      rows[row].width += (rows[row].items.isEmpty ? 0 : spacing) + size.width
      rows[row].height = max(rows[row].height, size.height)
      rows[row].items.append(index)
    }
    return rows
  }
}
