import SwiftUI

// Timing, colours, type and small drawings shared by all scenes. Times are in seconds.

let canvas = CGSize(width: 1920, height: 1080)
let bar = 2.4  // four beats at 100 per minute

extension Color {
  static let paper = Color(red: 0.949, green: 0.949, blue: 0.969)
  static let ink = Color(red: 0.043, green: 0.071, blue: 0.125)
  static let muted = Color(red: 0.36, green: 0.39, blue: 0.46)
  /// The app's rule holds here too: French sits on this blue, English never does.
  static let sign = Color(red: 0.04, green: 0.20, blue: 0.45)
  static let night = Color(red: 0.025, green: 0.075, blue: 0.17)
  static let signal = Color(red: 1.0, green: 0.78, blue: 0.17)
}

extension Font {
  static func bold(_ size: CGFloat) -> Font { .custom("AvenirNext-Bold", fixedSize: size) }
  static func demi(_ size: CGFloat) -> Font { .custom("AvenirNext-DemiBold", fixedSize: size) }
  static func medium(_ size: CGFloat) -> Font { .custom("AvenirNext-Medium", fixedSize: size) }
  static func board(_ size: CGFloat) -> Font { .custom("AvenirNextCondensed-DemiBold", fixedSize: size) }
}

func linear(_ t: Double, _ start: Double, _ length: Double) -> Double { min(max((t - start) / length, 0), 1) }
/// Starts fast, lands softly.
func ease(_ t: Double, _ start: Double, _ length: Double) -> Double { 1 - pow(1 - linear(t, start, length), 4) }
func easeInOut(_ t: Double, _ start: Double, _ length: Double) -> Double {
  let x = linear(t, start, length)
  return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
}
/// Goes slightly past the end, then settles.
func pop(_ t: Double, _ start: Double, _ length: Double) -> Double {
  let x = linear(t, start, length) - 1
  return x <= -1 ? 0 : 1 + 2.4 * x * x * x + 1.4 * x * x
}
func mix(_ a: Double, _ b: Double, _ x: Double) -> Double { a + (b - a) * x }
/// Repeatable noise, 0 to 1.
func hash(_ n: Int) -> Double {
  var z = UInt64(bitPattern: Int64(n)) &* 0x9E37_79B9_7F4A_7C15
  z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
  z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
  return Double((z ^ (z >> 31)) >> 11) / Double(1 << 53)
}

extension View {
  /// Fades and slides in from below.
  func rise(_ t: Double, at start: Double, by distance: CGFloat = 40) -> some View {
    let p = ease(t, start, 0.6)
    return opacity(linear(t, start, 0.25)).offset(y: distance * (1 - p))
  }
  func place(_ x: CGFloat, _ y: CGFloat) -> some View { position(x: x, y: y) }
}

/// One thing turning into another the way a split-flap board does it.
struct Flap<Old: View, New: View>: View {
  var progress: Double
  var size: CGSize
  @ViewBuilder var old: Old
  @ViewBuilder var new: New

  var body: some View {
    ZStack {
      half(new, top: true)
      half(old, top: false)
      if progress < 0.5 {
        half(old, top: true).overlay(shade(progress * 2, top: true)).scaleEffect(y: 1 - progress * 2, anchor: .center)
      } else {
        half(new, top: false).overlay(shade(2 - progress * 2, top: false)).scaleEffect(y: progress * 2 - 1, anchor: .center)
      }
    }
    .frame(width: size.width, height: size.height)
  }

  private func half(_ view: some View, top: Bool) -> some View {
    view.frame(width: size.width, height: size.height).clipShape(Half(top: top))
  }
  private func shade(_ amount: Double, top: Bool) -> some View { Color.black.opacity(0.35 * amount).clipShape(Half(top: top)) }
}

struct Half: Shape {
  var top: Bool
  func path(in rect: CGRect) -> Path {
    Path(CGRect(x: rect.minX, y: top ? rect.minY : rect.midY, width: rect.width, height: rect.height / 2))
  }
}

/// A row of split-flap letters that rattle through the alphabet before they land.
struct FlapText: View {
  var from: String
  var to: String
  var t: Double
  var start: Double
  var cell = CGSize(width: 54, height: 84)
  var color = Color.white
  static let step = 0.07
  static let letters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789")

  /// How many flips one letter needs.
  static func flips(_ index: Int) -> Int { 4 + Int(hash(index * 31 + 7) * 6) }

  var body: some View {
    let old = Array(from)
    let new = Array(to)
    let count = max(old.count, new.count)
    HStack(spacing: 5) {
      ForEach(0..<count, id: \.self) { index in
        letter(index, index < old.count ? old[index] : " ", index < new.count ? new[index] : " ")
      }
    }
  }

  @ViewBuilder private func letter(_ index: Int, _ old: Character, _ new: Character) -> some View {
    let begin = start + Double(index) * 0.03
    let position = (t - begin) / Self.step
    let total = Self.flips(index)
    if old == new || position <= 0 {
      tile(old, isNew: false)
    } else if position >= Double(total) {
      tile(new, isNew: true)
    } else {
      let step = Int(position)
      Flap(progress: position - Double(step), size: cell) {
        tile(step == 0 ? old : random(index, step), isNew: false)
      } new: {
        tile(step == total - 1 ? new : random(index, step + 1), isNew: step == total - 1)
      }
    }
  }

  private func random(_ index: Int, _ step: Int) -> Character {
    Self.letters[Int(hash(index * 101 + step * 13) * Double(Self.letters.count))]
  }

  private func tile(_ character: Character, isNew: Bool) -> some View {
    ZStack {
      RoundedRectangle(cornerRadius: 6).fill(Color(red: 0.075, green: 0.12, blue: 0.22))
      Text(String(character)).font(.board(cell.height * 0.72)).foregroundStyle(isNew ? color : .white)
      Rectangle().fill(Color.night.opacity(0.75)).frame(height: 2)
    }
    .frame(width: cell.width, height: cell.height)
  }
}

/// French on its blue sign.
struct Sign: View {
  var text: String
  var size: CGFloat
  var icon: Icon.Kind?

  var body: some View {
    HStack(spacing: size * 0.5) {
      if let icon { Icon(kind: icon).frame(width: size * 1.15, height: size * 1.15) }
      Text(text).font(.demi(size))
    }
    .foregroundStyle(.white)
    .padding(.horizontal, size * 0.75).padding(.vertical, size * 0.5)
    .background(Color.sign, in: .rect(cornerRadius: size * 0.42))
  }
}

/// Pictograms drawn from scratch on a 100 by 100 grid.
struct Icon: View {
  enum Kind { case train, cup, cross }
  var kind: Kind

  var body: some View {
    Canvas { context, size in
      context.scaleBy(x: size.width / 100, y: size.height / 100)
      let white = GraphicsContext.Shading.color(.white)
      let hole = GraphicsContext.Shading.color(.sign)
      func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> Path {
        Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r)
      }
      switch kind {
      case .train:
        context.fill(box(20, 6, 60, 72, 18), with: white)
        context.fill(box(29, 20, 42, 25, 6), with: hole)
        context.fill(Path(ellipseIn: CGRect(x: 29, y: 55, width: 12, height: 12)), with: hole)
        context.fill(Path(ellipseIn: CGRect(x: 59, y: 55, width: 12, height: 12)), with: hole)
        var rails = Path()
        rails.move(to: CGPoint(x: 34, y: 80))
        rails.addLine(to: CGPoint(x: 20, y: 97))
        rails.move(to: CGPoint(x: 66, y: 80))
        rails.addLine(to: CGPoint(x: 80, y: 97))
        context.stroke(rails, with: white, style: StrokeStyle(lineWidth: 8, lineCap: .round))
      case .cup:
        context.stroke(Path(ellipseIn: CGRect(x: 60, y: 36, width: 30, height: 28)), with: white, lineWidth: 8)
        var cup = Path()
        cup.move(to: CGPoint(x: 14, y: 30))
        cup.addLine(to: CGPoint(x: 74, y: 30))
        cup.addLine(to: CGPoint(x: 74, y: 52))
        cup.addCurve(to: CGPoint(x: 14, y: 52), control1: CGPoint(x: 74, y: 86), control2: CGPoint(x: 14, y: 86))
        cup.closeSubpath()
        context.fill(cup, with: white)
        context.fill(box(8, 84, 72, 8, 4), with: white)
        for x in [32.0, 54.0] {
          var steam = Path()
          steam.move(to: CGPoint(x: x, y: 22))
          steam.addCurve(to: CGPoint(x: x, y: 4), control1: CGPoint(x: x - 8, y: 16), control2: CGPoint(x: x + 8, y: 10))
          context.stroke(steam, with: white, style: StrokeStyle(lineWidth: 5, lineCap: .round))
        }
      case .cross:
        context.fill(box(36, 10, 28, 80, 5), with: white)
        context.fill(box(10, 36, 80, 28, 5), with: white)
      }
    }
  }
}

/// An apple that loses a bite at each given moment.
struct Apple: View {
  var t: Double
  var bites: [Double]

  var body: some View {
    Canvas { context, size in
      context.scaleBy(x: size.width / 100, y: size.height / 100)
      var body = Path()
      body.move(to: CGPoint(x: 50, y: 32))
      body.addCurve(to: CGPoint(x: 10, y: 52), control1: CGPoint(x: 34, y: 20), control2: CGPoint(x: 10, y: 28))
      body.addCurve(to: CGPoint(x: 50, y: 92), control1: CGPoint(x: 10, y: 78), control2: CGPoint(x: 32, y: 100))
      body.addCurve(to: CGPoint(x: 90, y: 52), control1: CGPoint(x: 68, y: 100), control2: CGPoint(x: 90, y: 78))
      body.addCurve(to: CGPoint(x: 50, y: 32), control1: CGPoint(x: 90, y: 28), control2: CGPoint(x: 66, y: 20))
      context.fill(body, with: .color(.white))
      var stem = Path()
      stem.move(to: CGPoint(x: 50, y: 32))
      stem.addQuadCurve(to: CGPoint(x: 58, y: 8), control: CGPoint(x: 49, y: 18))
      context.stroke(stem, with: .color(.white), style: StrokeStyle(lineWidth: 6, lineCap: .round))
      let spots = [CGPoint(x: 92, y: 46), CGPoint(x: 86, y: 72), CGPoint(x: 72, y: 54)]
      for (spot, moment) in zip(spots, bites) where t >= moment {
        let radius = 17 * pop(t, moment, 0.12)
        for shift in [-9.0, 3, 13] {
          let x = spot.x + abs(shift) * 0.35 - radius
          let y = spot.y + shift - radius
          context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: radius * 2, height: radius * 2)), with: .color(.sign))
        }
      }
    }
  }
}

/// An iPhone around a captured app screen. `focus` is the point of the screen that `zoom` keeps in the middle.
struct Phone: View {
  var screen: CGImage?
  var width: CGFloat = 420
  /// A yellow outline around part of the screen, in fractions of its size.
  var ring: CGRect?
  var ringProgress = 0.0

  var height: CGFloat { width * 2622 / 1206 }

  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: width * 0.165, style: .continuous).fill(Color(red: 0.06, green: 0.07, blue: 0.09))
        .frame(width: width * 1.055, height: height + width * 0.055)
        .shadow(color: .black.opacity(0.28), radius: width * 0.07, y: width * 0.05)
      ZStack {
        if let screen { Image(decorative: screen, scale: 1).resizable().interpolation(.high) } else { Color.paper }
        Capsule().fill(.black).frame(width: width * 0.31, height: width * 0.092).position(x: width / 2, y: width * 0.081)
        if let ring, ringProgress > 0 {
          let grow = CGFloat(8 + 30 * (1 - ringProgress))
          RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color.signal, lineWidth: 6)
            .frame(width: ring.width * width + grow, height: ring.height * height + grow)
            .position(x: ring.midX * width, y: ring.midY * height)
            .opacity(ringProgress)
        }
      }
      .frame(width: width, height: height)
      .clipShape(.rect(cornerRadius: width * 0.14, style: .continuous))
    }
  }
}
