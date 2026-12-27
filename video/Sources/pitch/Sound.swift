import Foundation

/// The whole soundtrack, synthesised. No samples.
struct Sound {
  static let rate = 48_000.0
  var left: [Float], right: [Float]
  private var sendLeft: [Float], sendRight: [Float]  // Goes through the reverb.
  private var noiseState: UInt64 = 42

  init(seconds: Double) {
    let count = Int(seconds * Self.rate)
    left = .init(repeating: 0, count: count)
    right = left
    sendLeft = left
    sendRight = left
  }

  private mutating func noise() -> Double {
    noiseState = noiseState &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
    return Double(noiseState >> 33) / Double(1 << 30) - 1
  }

  /// Adds one sound. `wave` gets the time since its start.
  private mutating func add(_ start: Double, _ length: Double, pan: Double = 0, room: Double = 0, _ wave: (Double) -> Double) {
    let first = Int(start * Self.rate)
    for index in 0..<Int(length * Self.rate) {
      let at = first + index
      guard at >= 0, at < left.count else { continue }
      let value = wave(Double(index) / Self.rate)
      let l = Float(value * min(1, 1 - pan))
      let r = Float(value * min(1, 1 + pan))
      left[at] += l
      right[at] += r
      sendLeft[at] += l * Float(room)
      sendRight[at] += r * Float(room)
    }
  }

  static func pitch(_ note: Int) -> Double { 440 * pow(2, Double(note - 69) / 12) }

  // MARK: Instruments

  /// A soft electric piano.
  mutating func keys(_ start: Double, _ note: Int, _ volume: Double = 0.16, length: Double = 1.6, pan: Double = 0) {
    let f = Self.pitch(note)
    let w = 2 * Double.pi
    add(start, length, pan: pan, room: 0.35) { t in
      let edge = min(t / 0.004, 1) * min((length - t) / 0.05, 1)
      let bell = sin(w * f * 2 * t) * 1.5 * exp(-7 * t)
      return volume * edge * exp(-2.6 * t) * (sin(w * f * t + bell) + 0.25 * sin(w * f * 1.003 * t))
    }
  }

  mutating func pad(_ start: Double, _ notes: [Int], length: Double, _ volume: Double = 0.03) {
    let w = 2 * Double.pi
    for (index, note) in notes.enumerated() {
      let f = Self.pitch(note)
      add(start, length, pan: index.isMultiple(of: 2) ? -0.35 : 0.35, room: 0.5) { t in
        let edge = min(t / 0.5, 1) * min((length - t) / 0.5, 1)
        return volume * edge * (sin(w * f * t) + 0.5 * sin(w * f * 1.004 * t + 1) + 0.22 * sin(w * f * 2 * t) + 0.1 * sin(w * f * 3 * t))
      }
    }
  }

  mutating func bass(_ start: Double, _ note: Int, length: Double = 0.5, _ volume: Double = 0.24) {
    let f = Self.pitch(note)
    let w = 2 * Double.pi
    add(start, length) { t in
      volume * min(t / 0.006, 1) * min((length - t) / 0.04, 1) * exp(-1.6 * t) * (sin(w * f * t) + 0.35 * sin(w * f * 2 * t) + 0.12 * sin(w * f * 3 * t))
    }
  }

  mutating func kick(_ start: Double, _ volume: Double = 0.5) {
    add(start, 0.3) { t in volume * exp(-11 * t) * sin(2 * Double.pi * (48 * t + 5.5 * (1 - exp(-28 * t)))) }
  }

  mutating func hat(_ start: Double, _ volume: Double = 0.075) {
    var last = 0.0
    let grains = (0..<Int(0.08 * Self.rate)).map { _ in noise() }
    add(start, 0.08, pan: 0.2) { t in
      let now = grains[min(Int(t * Self.rate), grains.count - 1)]
      defer { last = now }
      return volume * exp(-55 * t) * (now - last)
    }
  }

  // MARK: Effects

  /// One flap of the departure board.
  mutating func flap(_ start: Double, _ volume: Double = 0.05, pan: Double = 0) {
    let tone = 1500 + 1300 * abs(noise())
    let grains = (0..<Int(0.05 * Self.rate)).map { _ in noise() }
    add(start, 0.05, pan: pan, room: 0.12) { t in
      let grain = grains[min(Int(t * Self.rate), grains.count - 1)]
      return volume * exp(-110 * t) * (grain * 0.7 + 0.8 * sin(2 * Double.pi * tone * t) + 0.8 * sin(2 * Double.pi * 210 * t))
    }
  }

  mutating func tick(_ start: Double, _ volume: Double = 0.06) {
    let tone = 900 + 260 * noise()
    let grains = (0..<Int(0.03 * Self.rate)).map { _ in noise() }
    add(start, 0.03, pan: 0.15) { t in
      volume * exp(-190 * t) * (0.5 * grains[min(Int(t * Self.rate), grains.count - 1)] + sin(2 * Double.pi * tone * t))
    }
  }

  mutating func crunch(_ start: Double) {
    for index in 0..<7 { flap(start + Double(index) * 0.013 + 0.006 * abs(noise()), 0.09) }
  }

  mutating func whoosh(_ start: Double, _ length: Double = 0.45, _ volume: Double = 0.09) {
    var low = 0.0
    let grains = (0..<Int(length * Self.rate) + 1).map { _ in noise() }
    add(start, length, room: 0.2) { t in
      let x = t / length
      low += (0.02 + 0.22 * sin(Double.pi * x)) * (grains[Int(t * Self.rate)] - low)
      return volume * sin(Double.pi * x) * low * 2.5
    }
  }

  /// Right answer.
  mutating func ding(_ start: Double, _ volume: Double = 0.13) {
    keys(start, 81, volume, length: 1.2, pan: 0.1)
    keys(start + 0.09, 88, volume, length: 1.4, pan: 0.1)
  }

  mutating func thud(_ start: Double) {
    add(start, 0.9, room: 0.5) { t in 0.5 * exp(-5 * t) * sin(2 * Double.pi * (52 * t + 2 * (1 - exp(-30 * t)))) }
  }

  // MARK: Finishing

  /// A small room, a soft limiter, and a set peak level.
  mutating func finish() {
    let wetLeft = Self.reverb(sendLeft, [1557, 1617, 1491, 1422])
    let wetRight = Self.reverb(sendRight, [1580, 1640, 1514, 1445])
    for index in left.indices {
      left[index] = tanh((left[index] + wetLeft[index] * 0.35) * 1.15)
      right[index] = tanh((right[index] + wetRight[index] * 0.35) * 1.15)
    }
    let peak = max(left.map(abs).max() ?? 1, right.map(abs).max() ?? 1)
    let gain = 0.84 / max(peak, 0.001)
    let fade = Int(1.2 * Self.rate)
    for index in left.indices {
      let tail = min(Float(left.count - index) / Float(fade), 1)
      left[index] *= gain * tail
      right[index] *= gain * tail
    }
  }

  private static func reverb(_ input: [Float], _ delays: [Int]) -> [Float] {
    var output = [Float](repeating: 0, count: input.count)
    for delay in delays {
      var line = [Float](repeating: 0, count: delay)
      var at = 0
      var damp: Float = 0
      for index in input.indices {
        let echo = line[at]
        damp += 0.45 * (echo - damp)
        line[at] = input[index] + damp * 0.82
        output[index] += echo * 0.3
        at = (at + 1) % delay
      }
    }
    for delay in [225, 556] {
      var line = [Float](repeating: 0, count: delay)
      var at = 0
      for index in output.indices {
        let echo = line[at]
        let value = output[index]
        line[at] = value + echo * 0.5
        output[index] = echo - value * 0.5
        at = (at + 1) % delay
      }
    }
    return output
  }
}

/// The score. Bars match the scenes in Film.swift.
func soundtrack() -> Sound {
  var s = Sound(seconds: Film.length)
  let beat = bar / 4
  func at(_ barNumber: Double, _ beats: Double = 0) -> Double { barNumber * bar + beats * beat }

  // Bars 0-1: a neat little textbook tune.
  let tune: [(Double, Int)] = [(0, 65), (1, 69), (2, 72), (3, 69), (4, 70), (5, 67), (6, 65), (6.5, 64), (7, 65)]
  for (b, note) in tune {
    s.keys(at(0, b), note, 0.15, length: 0.9)
    if b.truncatingRemainder(dividingBy: 2) == 0 { s.keys(at(0, b), note - 24, 0.1, length: 0.9) }
  }
  for bite in Film.bites { s.crunch(bite) }

  // Bars 2-3: the tune stops. Only the board and a low note.
  s.pad(at(2), [38, 45, 50], length: bar * 2, 0.045)
  for (start, count, volume) in Film.flapRuns {
    for index in 0..<count { s.flap(start + Double(index) * 0.021 + 0.01 * hash(index), volume, pan: hash(index + 5) * 0.8 - 0.4) }
  }
  s.thud(Film.cancelled + 0.75)
  s.pad(Film.cancelled + 0.75, [50, 53, 56], length: 2.0, 0.03)

  // Bar 4: silence, and a blinking cursor.
  for b in 0..<4 { s.tick(at(4, Double(b)), 0.09) }

  // Bars 5 to 18: the idea takes shape. One chord per bar.
  let chords: [[Int]] = [
    [58, 62, 65, 69], [60, 64, 67, 70], [57, 60, 64, 67],  // map
    [53, 57, 60, 64], [57, 60, 64, 67], [50, 57, 60, 65], [58, 62, 65, 69], [55, 58, 62, 65], [60, 64, 67, 70], [53, 57, 60, 64],  // phone
    [50, 57, 60, 65], [58, 62, 65, 69], [55, 58, 62, 65], [60, 64, 67, 72],  // three visits
  ]
  let roots = [34, 36, 33, 29, 33, 38, 34, 31, 36, 29, 38, 34, 31, 36]
  for (index, chord) in chords.enumerated() {
    let b = Double(5 + index)
    s.pad(at(b), chord, length: bar + 0.4, index < 3 ? 0.022 : 0.026)
    let order = [0, 2, 1, 3, 2, 1, 3, 2]
    let lift = index >= 10 ? 12 : 0
    for step in 0..<8 {
      s.keys(at(b, Double(step) / 2), chord[order[step]] + 12, step == 0 ? 0.15 : 0.11, length: 0.9, pan: step.isMultiple(of: 2) ? -0.3 : 0.3)
      if lift > 0, step.isMultiple(of: 2) { s.keys(at(b, Double(step) / 2 + 0.25), chord[order[step]] + 24, 0.06, length: 0.7, pan: 0.4) }
    }
    s.bass(at(b), roots[index], length: 1.0, 0.17)
    s.bass(at(b, 2.5), roots[index] + 12, length: 0.35, 0.1)
    s.bass(at(b, 3), roots[index], length: 0.5, 0.14)
    if index >= 3 {
      for q in 0..<4 {
        s.kick(at(b, Double(q)), q.isMultiple(of: 2) ? 0.3 : 0.18)
        s.hat(at(b, Double(q) + 0.5))
      }
      if index >= 10 { for q in 0..<8 { s.hat(at(b, Double(q) / 2 + 0.25), 0.04) } }
    }
  }

  // Bars 19-21: back at the station. This time there is an answer.
  s.pad(at(19), [50, 57, 60, 65], length: bar, 0.035)
  s.pad(at(20), [58, 62, 65, 69], length: bar, 0.035)
  s.pad(at(21), [60, 64, 67, 72], length: bar + 0.3, 0.035)
  s.thud(at(19, 0.2))
  s.bass(at(20), 34, length: 1.6)
  s.bass(at(21), 36, length: 1.6)
  for (index, note) in [72, 76, 79, 84].enumerated() {
    s.keys(Film.answered + 0.9 + Double(index) * 0.12, note, 0.12, length: 1.8, pan: Double(index) * 0.15 - 0.2)
  }

  // Bars 22-24: home.
  s.pad(at(22), [53, 57, 60, 64], length: bar * 3, 0.04)
  s.bass(at(22), 29, length: 2.4, 0.3)
  s.kick(at(22), 0.5)
  for (b, note) in [(0.0, 65), (1, 69), (2, 72), (3, 76), (4, 77), (6, 72), (8, 77)] { s.keys(at(22, b), note, 0.13, length: 2.2) }
  s.bass(at(23), 34, length: 2.0, 0.2)
  s.pad(at(23), [58, 62], length: bar, 0.02)
  s.bass(at(24), 29, length: 2.2, 0.24)

  for moment in Film.whooshes { s.whoosh(moment - 0.1) }
  for moment in Film.keystrokes { s.tick(moment) }
  for moment in Film.dings { s.ding(moment) }
  s.finish()
  return s
}
