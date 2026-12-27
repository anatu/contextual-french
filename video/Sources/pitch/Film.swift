import SwiftUI

/// The pitch, one minute, as a function of time. Scene starts are in bars, so picture and music stay together.
struct Film: View {
  var t: Double

  static let length = bar * 25
  static let starts: [Double] = [0, 2, 4, 5, 8, 15, 19, 22].map { $0 * bar }

  // Moments the soundtrack also uses.
  static let bites = [1.8, 2.7, 3.6]
  static let cancelled = 6.6
  static let answered = 50.1
  static let flapRuns: [(Double, Int, Double)] = [(4.95, 62, 0.05), (cancelled, 34, 0.07), (45.75, 44, 0.05), (answered, 48, 0.06)]
  static let typing = Typed(start: 24.2, end: 26.9)
  static let quai = Typed(start: 39.0, end: 40.4)
  static let talk = Typed(start: 41.7, end: 43.7)
  static let reply = Typed(start: 47.6, end: 49.4)
  static let tiles = [30.6, 30.9, 31.2, 31.5, 31.8]
  static let dings = [32.4, 37.8, 40.8, 44.1]
  static let whooshes: [Double] = Array(starts.dropFirst(2)) + [21.6, 28.8]
  static let keystrokes: [Double] = [typing.moments(38), quai.moments(27), talk.moments(36), reply.moments(38), tiles].flatMap { $0 }
  /// The parts of the film shown in the README loop.
  static let loop: [Range<Double>] = [6.4..<8.6, 14.1..<15.1, 20.0..<21.4, 25.9..<28.4, 31.4..<33.0]

  struct Typed {
    var start, end: Double
    /// People do not type like metronomes.
    func moments(_ count: Int) -> [Double] {
      (0..<count).map { index in
        let wobble = 0.6 * hash(index * 17 + Int(start * 10))
        return start + (end - start) * (Double(index) + wobble) / Double(count)
      }
    }
    func typed(_ count: Int, at t: Double) -> Int { moments(count).filter { $0 <= t }.count }
  }

  var body: some View {
    let index = Self.starts.lastIndex { $0 <= t + 0.14 } ?? 0
    let turn = linear(t, Self.starts[index] - 0.14, 0.42)
    if index > 0, turn < 1 {
      Flap(progress: turn, size: canvas) {
        scene(index - 1)
      } new: {
        scene(index)
      }
    } else {
      scene(index)
    }
  }

  @ViewBuilder private func scene(_ index: Int) -> some View {
    ZStack {
      switch index {
      case 0: Phrasebook(t: t)
      case 1: Departures(t: t)
      case 2: Question(t: t)
      case 3: CityMap(t: t)
      case 4: Demo(t: t)
      case 5: Visits(t: t)
      case 6: Payoff(t: t)
      default: End(t: t)
      }
    }
    .frame(width: canvas.width, height: canvas.height)
    .clipped()
  }
}

// MARK: 1. What books teach

struct Phrasebook: View {
  var t: Double
  var body: some View {
    ZStack {
      Color.paper
      Text("The phrasebook taught you this.").font(.bold(76)).foregroundStyle(Color.ink).place(960, 250)
      HStack(spacing: 56) {
        Apple(t: t, bites: Film.bites).frame(width: 150, height: 150)
        Text("Le chat mange la pomme.").font(.demi(92))
      }
      .foregroundStyle(.white).padding(.horizontal, 76).padding(.vertical, 58)
      .background(Color.sign, in: .rect(cornerRadius: 44))
      .place(960, 555)  // Already there at 0 s: the first frame is the thumbnail on GitHub.
      Text("The cat eats the apple.").font(.medium(48)).foregroundStyle(Color.muted).rise(t, at: 0.9).place(960, 790)
    }
  }
}

// MARK: 2. What France says

struct Departures: View {
  var t: Double
  private let rows = [("14H35", "LYON", "5"), ("14H42", "NICE", "3"), ("14H50", "MARSEILLE", "7"), ("15H04", "BORDEAUX", "2")]

  var body: some View {
    let isCancelled = t >= Film.cancelled
    let dim = 0.62 * ease(t, Film.cancelled + 0.4, 0.5)
    ZStack {
      Color.night
      HStack {
        Text("Départs").font(.bold(76))
        Spacer()
        Text("14:20").font(.demi(64)).monospacedDigit()
      }
      .foregroundStyle(.white).frame(width: 1640).place(960, 130)
      VStack(alignment: .leading, spacing: 26) {
        ForEach(rows.indices, id: \.self) { index in
          let start = 4.95 + Double(index) * 0.12
          HStack(spacing: 46) {
            FlapText(from: "", to: rows[index].0, t: t, start: start)
            FlapText(from: "", to: rows[index].1.padding(toLength: 10, withPad: " ", startingAt: 0), t: t, start: start + 0.1)
            FlapText(from: "", to: rows[index].2, t: t, start: start + 0.2)
            if index == 0, isCancelled {
              FlapText(from: "À L'HEURE", to: "ANNULÉ   ", t: t, start: Film.cancelled, color: .signal)
            } else {
              FlapText(from: "", to: "À L'HEURE", t: t, start: start + 0.25)
            }
          }
          .opacity(index == 0 ? 1 : 1 - dim)
        }
      }
      .place(960, 465)
      if t < 7.75 {
        Text("Then the station says this.").font(.bold(66)).foregroundStyle(.white).rise(t, at: 5.5)
          .opacity(1 - linear(t, 7.5, 0.25)).place(960, 900)
      } else {
        Sign(text: "« Votre train est annulé. »", size: 78).scaleEffect(pop(t, 7.8, 0.4)).place(960, 900)
      }
    }
  }
}

// MARK: 3. The gap

struct Question: View {
  var t: Double
  var body: some View {
    let isOn = (t - 9.6).truncatingRemainder(dividingBy: 0.6) < 0.36
    ZStack {
      Color.paper
      Text("Now what do you say?").font(.bold(124)).foregroundStyle(Color.ink).place(960, 400)
      RoundedRectangle(cornerRadius: 36).fill(.white).frame(width: 1240, height: 170).place(960, 660)
      Rectangle().fill(Color.sign).frame(width: 7, height: 86).opacity(isOn ? 1 : 0).place(410, 660)
    }
  }
}

// MARK: 4. The idea

struct CityMap: View {
  var t: Double

  private struct Stop {
    var arrives: Double
    var path: [CGPoint]
    var icon: Icon.Kind
    var fr, en: String
  }
  private static let stops = [
    Stop(arrives: 14.4, path: [CGPoint(x: 130, y: 905), CGPoint(x: 560, y: 905), CGPoint(x: 560, y: 690)], icon: .train, fr: "le quai", en: "the platform"),
    Stop(arrives: 16.2, path: [CGPoint(x: 560, y: 690), CGPoint(x: 1010, y: 690), CGPoint(x: 1010, y: 850)], icon: .cup, fr: "l'addition", en: "the bill"),
    Stop(
      arrives: 18.0, path: [CGPoint(x: 1010, y: 850), CGPoint(x: 1530, y: 850), CGPoint(x: 1530, y: 600)], icon: .cross, fr: "une ordonnance",
      en: "a prescription"),
  ]

  var body: some View {
    ZStack {
      Canvas { context, _ in Self.streets(context) }
      Canvas { context, _ in
        var route = Path()
        var dot = Self.stops[0].path[0]
        for (index, stop) in Self.stops.enumerated() {
          let leaves = index == 0 ? 12.5 : Self.stops[index - 1].arrives + 0.45
          let (part, end) = Self.walk(stop.path, easeInOut(t, leaves, stop.arrives - leaves))
          route.addPath(part)
          if t >= leaves { dot = end }
        }
        context.stroke(route, with: .color(.sign), style: StrokeStyle(lineWidth: 14, lineCap: .round, lineJoin: .round))
        let pulse = (t / 1.2).truncatingRemainder(dividingBy: 1)
        let wide = 26 + 50 * pulse
        context.fill(
          Path(ellipseIn: CGRect(x: dot.x - wide, y: dot.y - wide, width: wide * 2, height: wide * 2)), with: .color(.sign.opacity(0.28 * (1 - pulse))))
        context.fill(Path(ellipseIn: CGRect(x: dot.x - 25, y: dot.y - 25, width: 50, height: 50)), with: .color(.white))
        context.fill(Path(ellipseIn: CGRect(x: dot.x - 17, y: dot.y - 17, width: 34, height: 34)), with: .color(.signal))
      }
      ForEach(Self.stops.indices, id: \.self) { index in
        let stop = Self.stops[index]
        let end = stop.path.last!
        VStack(spacing: 10) {
          Text(stop.en).font(.demi(34)).foregroundStyle(Color.ink).padding(.horizontal, 18).padding(.vertical, 6)
            .background(.white, in: .capsule).opacity(linear(t, stop.arrives + 0.3, 0.2))
          Sign(text: stop.fr, size: 58, icon: stop.icon)
          Rectangle().fill(Color.sign).frame(width: 8, height: 34).offset(y: -10)
        }
        .scaleEffect(pop(t, stop.arrives, 0.45), anchor: .bottom)
        .frame(width: 900, height: 300, alignment: .bottom)
        .place(end.x, end.y - 170)
      }
      Text("What if the place taught you?").font(.bold(92)).foregroundStyle(Color.ink)
        .padding(.horizontal, 46).padding(.vertical, 22).background(Color.paper, in: .rect(cornerRadius: 30))
        .rise(t, at: 12.2).place(960, 170)
    }
  }

  /// The part of a path already walked, and where that ends.
  private static func walk(_ points: [CGPoint], _ progress: Double) -> (Path, CGPoint) {
    var path = Path()
    var here = points[0]
    guard progress > 0 else { return (path, here) }
    path.move(to: here)
    let lengths = zip(points, points.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
    var left = lengths.reduce(0, +) * progress
    for (index, length) in lengths.enumerated() where left > 0 {
      let x = min(left / length, 1)
      let a = points[index]
      let b = points[index + 1]
      here = CGPoint(x: a.x + (b.x - a.x) * x, y: a.y + (b.y - a.y) * x)
      path.addLine(to: here)
      left -= length
    }
    return (path, here)
  }

  private static func streets(_ context: GraphicsContext) {
    context.fill(Path(CGRect(origin: .zero, size: canvas)), with: .color(Color(red: 0.88, green: 0.895, blue: 0.925)))
    var river = Path()
    river.move(to: CGPoint(x: -60, y: 420))
    river.addCurve(to: CGPoint(x: 1980, y: 300), control1: CGPoint(x: 600, y: 640), control2: CGPoint(x: 1200, y: 180))
    context.stroke(river, with: .color(Color(red: 0.74, green: 0.84, blue: 0.95)), lineWidth: 120)
    context.fill(Path(roundedRect: CGRect(x: 1130, y: 905, width: 330, height: 140), cornerRadius: 20), with: .color(Color(red: 0.80, green: 0.89, blue: 0.79)))
    context.fill(Path(roundedRect: CGRect(x: 190, y: 560, width: 320, height: 100), cornerRadius: 20), with: .color(Color(red: 0.80, green: 0.89, blue: 0.79)))
    var wide = Path()
    var narrow = Path()
    for y in [690.0, 905] {
      wide.move(to: CGPoint(x: 0, y: y))
      wide.addLine(to: CGPoint(x: 1920, y: y))
    }
    for x in [560.0, 1010, 1530] {
      wide.move(to: CGPoint(x: x, y: 0))
      wide.addLine(to: CGPoint(x: x, y: 1080))
    }
    wide.move(to: CGPoint(x: 1010, y: 850))
    wide.addLine(to: CGPoint(x: 1920, y: 850))
    for y in [80.0, 210, 540, 1010] {
      narrow.move(to: CGPoint(x: 0, y: y))
      narrow.addLine(to: CGPoint(x: 1920, y: y))
    }
    for x in [150.0, 350, 780, 1260, 1390, 1720] {
      narrow.move(to: CGPoint(x: x, y: 0))
      narrow.addLine(to: CGPoint(x: x, y: 1080))
    }
    narrow.move(to: CGPoint(x: 0, y: 1080))
    narrow.addLine(to: CGPoint(x: 1300, y: 0))
    context.stroke(narrow, with: .color(.white.opacity(0.75)), lineWidth: 12)
    context.stroke(wide, with: .color(.white), lineWidth: 34)
  }
}

// MARK: 5. The app

struct Demo: View {
  var t: Double

  var body: some View {
    let enter = ease(t, 19.25, 0.8)
    let ring = ring
    let zoom = easeInOut(t, 21.5, 0.7) - easeInOut(t, 28.55, 0.5) + easeInOut(t, 30.1, 0.5) - easeInOut(t, 33.3, 0.5)
    ZStack {
      Color.paper
      Phone(screen: screen, width: 440, ring: ring?.0, ringProgress: ring?.1 ?? 0)
        .scaleEffect(1 + 0.75 * zoom, anchor: UnitPoint(x: 0.5, y: 0.2))
        .place(1370 + 60 * zoom, 540 + 1100 * (1 - enter) + 70 * zoom)
      captions.frame(width: 860, height: 600, alignment: .leading).place(570, 540)
    }
  }

  private var screen: CGImage? {
    switch t {
    case ..<23.95: Screens.last("station-intro")
    case ..<27.15: Screens.at("station-type", Film.typing.typed(38, at: t))
    case ..<28.8: Screens.last("station-nearly")
    case ..<30.35: Screens.last("cafe-intro")
    case ..<32.4: Screens.at("cafe-tiles", Film.tiles.filter { $0 <= t }.count)
    default: Screens.last("cafe-correct")
    }
  }

  private var ring: (CGRect, Double)? {
    switch t {
    case 20.4..<21.7: (Spots.scene, ease(t, 20.4, 0.35) - linear(t, 21.45, 0.25))
    case 27.45..<28.75: (Spots.note, ease(t, 27.45, 0.35) - linear(t, 28.55, 0.2))
    case 29.0..<30.3: (Spots.cafe, ease(t, 29.0, 0.35) - linear(t, 30.05, 0.25))
    default: nil
    }
  }

  @ViewBuilder private var captions: some View {
    if t < 21.6 {
      caption("Open the app.", "It sees you're at a train station.", at: 19.6, second: 20.4, out: 21.4)
    } else if t < 24 {
      caption("Learn the line\nyou need here.", "Not a course. This place, right now.", at: 21.8, second: 22.6, out: 23.8)
    } else if t < 28.8 {
      if t < 27.1 {
        caption("Say it back.", "Type it from memory.", at: 24.1, second: 24.6, out: 26.95)
      } else {
        caption("Get the mistake\nexplained.", "Une aller? Aller is masculine.", at: 27.2, second: 27.6, out: 28.65)
      }
    } else if t < 33.6 {
      caption("Walk into a café.", "The French changes with you.", at: 28.95, second: 29.6, out: 33.45)
    } else {
      VStack(alignment: .leading, spacing: 20) {
        ForEach(Array(["No setup.", "No account.", "No saved places."].enumerated()), id: \.offset) { index, line in
          Text(line).font(.bold(92)).foregroundStyle(Color.ink).rise(t, at: 33.6 + Double(index) * 0.6)
        }
      }
    }
  }

  private func caption(_ title: String, _ line: String?, at start: Double, second: Double = 0, out: Double) -> some View {
    VStack(alignment: .leading, spacing: 26) {
      Text(title).font(.bold(92)).foregroundStyle(Color.ink).lineSpacing(-6).rise(t, at: start)
      if let line { Text(line).font(.medium(46)).foregroundStyle(Color.muted).rise(t, at: second) }
    }
    .opacity(1 - linear(t, out, 0.15))
  }
}

// MARK: 6. Getting harder

struct Visits: View {
  var t: Double

  var body: some View {
    ZStack {
      Color.paper
      Text("Same kind of place. Harder every visit.").font(.bold(76)).foregroundStyle(Color.ink).rise(t, at: 36.1).place(960, 105)
      visit(0, "Day 1, Lyon", "Pick the meaning", t < 37.8 ? Screens.last("pick-question") : Screens.last("pick-correct"))
      visit(1, "Day 4, Nice", "Type it", t < 40.75 ? Screens.at("quai-type", Film.quai.typed(27, at: t)) : Screens.last("quai-correct"))
      visit(2, "Day 9, Marseille", "Hold the conversation", t < 44.05 ? Screens.at("talk-type", Film.talk.typed(36, at: t)) : Screens.last("talk-correct"))
    }
  }

  private func visit(_ index: Int, _ day: String, _ task: String, _ screen: CGImage?) -> some View {
    let start = 36.4 + Double(index) * bar
    let p = pop(t, start, 0.55)
    return VStack(spacing: 22) {
      Text(day).font(.demi(38)).foregroundStyle(Color.muted)
      Phone(screen: screen, width: 306)
      Text(task).font(.bold(42)).foregroundStyle(Color.ink)
    }
    .opacity(linear(t, start, 0.15))
    .offset(y: 140 * (1 - p))
    .place(400 + CGFloat(index) * 560, 602)
  }
}

// MARK: 7. The answer

struct Payoff: View {
  var t: Double
  private let said = "VOTRE TRAIN EST ANNULÉ", next = "15H20  LYON  QUAI  4  "
  private let reply = Array("À quelle heure est le prochain train ?")

  var body: some View {
    let typed = Film.reply.typed(reply.count, at: t)
    ZStack {
      Color.night
      Group {
        if t < Film.answered {
          FlapText(from: "", to: said, t: t, start: 45.75, cell: CGSize(width: 68, height: 108))
        } else {
          FlapText(from: said, to: next, t: t, start: Film.answered, cell: CGSize(width: 68, height: 108), color: .signal)
        }
      }
      .place(960, 330)
      ZStack(alignment: .leading) {
        RoundedRectangle(cornerRadius: 36).fill(.white)
        HStack(spacing: 6) {
          Text(String(reply.prefix(typed))).font(.demi(68)).foregroundStyle(Color.ink).fixedSize()
          if t < 49.6 { Rectangle().fill(Color.sign).frame(width: 6, height: 80) }
        }
        .padding(.leading, 56)
      }
      .frame(width: 1400, height: 170).scaleEffect(pop(t, 47.1, 0.4)).place(960, 640)
      Text("What time is the next train?").font(.medium(46)).foregroundStyle(.white.opacity(0.75)).rise(t, at: 49.5).place(960, 800)
    }
  }
}

// MARK: 8. The name

struct End: View {
  var t: Double
  var body: some View {
    ZStack {
      Color.sign
      Group {
        HStack(spacing: 60) {
          ForEach(Array([Icon.Kind.train, .cup, .cross].enumerated()), id: \.offset) { index, kind in
            Icon(kind: kind).frame(width: 96, height: 96).scaleEffect(pop(t, 53.4 + Double(index) * 0.6, 0.45))
          }
        }
        .place(960, 280)
        Text("Contextual French").font(.bold(168)).foregroundStyle(.white).rise(t, at: 52.95).place(960, 475)
        Text("French for where you are.").font(.demi(66)).foregroundStyle(.white).rise(t, at: 54.0).place(960, 630)
        VStack(spacing: 14) {
          Text("Working iPhone prototype. Levels that rise by themselves come next.").font(.medium(38)).foregroundStyle(.white.opacity(0.8))
          Text("github.com/anatu/contextual-french").font(.demi(42)).foregroundStyle(Color.signal)
        }
        .rise(t, at: 55.2).place(960, 870)
      }
      .scaleEffect(1 + 0.035 * linear(t, 52.8, 7.2))
    }
  }
}

// MARK: Captured screens

@MainActor enum Screens {
  private static let folder = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../build/screens").standardized
  private static let names = ((try? FileManager.default.contentsOfDirectory(atPath: folder.path)) ?? []).sorted()
  private static var cache: [String: CGImage] = [:]

  static func at(_ name: String, _ index: Int) -> CGImage? {
    let matches = names.filter { $0.hasPrefix(name + "-") }
    guard !matches.isEmpty else { return nil }
    return load(matches[min(max(index, 0), matches.count - 1)])
  }
  static func last(_ name: String) -> CGImage? { at(name, .max) }

  private static func load(_ file: String) -> CGImage? {
    if let image = cache[file] { return image }
    guard let source = CGImageSourceCreateWithURL(folder.appending(path: file) as CFURL, nil),
      let image = CGImageSourceCreateImageAtIndex(source, 0, nil)
    else { return nil }
    cache[file] = image
    return image
  }
}

/// Where things are on the captured screens, in fractions of the screen.
enum Spots {
  static let scene = CGRect(x: 0.04, y: 0.143, width: 0.37, height: 0.045)
  static let cafe = CGRect(x: 0.04, y: 0.143, width: 0.225, height: 0.045)
  static let note = CGRect(x: 0.03, y: 0.448, width: 0.9, height: 0.1)
}
