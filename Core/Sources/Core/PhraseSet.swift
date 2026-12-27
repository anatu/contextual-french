/// One content set: a scene, or the phrases that work anywhere.
public enum PhraseSet: Hashable, Sendable, Codable, RawRepresentable {
  case scene(Scene)
  case anywhere

  public init?(rawValue: String) {
    if rawValue == "anywhere" {
      self = .anywhere
    } else if let scene = Scene(rawValue: rawValue) {
      self = .scene(scene)
    } else {
      return nil
    }
  }

  public var rawValue: String {
    switch self {
    case .scene(let scene): scene.rawValue
    case .anywhere: "anywhere"
    }
  }

  public var title: String {
    switch self {
    case .scene(let scene): scene.title
    case .anywhere: "Anywhere"
    }
  }
}

public enum Skill: String, Codable, CaseIterable, Sendable {
  case greet
  case askFor = "ask_for"
  case pay
  case askWhere = "ask_where"
  case askWhen = "ask_when"
  case signs, replies, fix

  /// Signs are read and replies are heard. Everything else is something the learner says.
  public var isSpoken: Bool { self != .signs && self != .replies }
}
