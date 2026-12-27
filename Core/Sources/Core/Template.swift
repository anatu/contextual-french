import Foundation

/// Fills in phrase templates.
/// - `{city}` is a slot.
/// - `[a|b|]` is a choice, here a, b or nothing. Choices do not nest.
/// - `<want>` is a shortcut for a longer choice from common.json.
enum Template {
  static func fill(_ text: String, with values: [String: String]) -> String {
    values.reduce(text) { $0.replacingOccurrences(of: "{\($1.key)}", with: $1.value) }
  }

  /// Every sentence a template allows.
  static func expand(_ template: String, slots: [String: SlotValue], shortcuts: [String: [String]]) -> [String] {
    var texts = [template]
    for (name, options) in shortcuts {
      texts = texts.map { $0.replacingOccurrences(of: "<\(name)>", with: "[\(options.joined(separator: "|"))]") }
    }
    for (name, value) in slots {
      texts = texts.flatMap { text in
        text.contains("{\(name)}") ? ([value.fr] + (value.also ?? [])).map { fill(text, with: [name: $0]) } : [text]
      }
    }
    return texts.flatMap(choices).map { $0.split(whereSeparator: \.isWhitespace).joined(separator: " ") }
  }

  private static func choices(in text: String) -> [String] {
    guard let open = text.firstIndex(of: "["), let close = text[open...].firstIndex(of: "]") else { return [text] }
    let before = text[..<open]
    let rests = choices(in: String(text[text.index(after: close)...]))
    return text[text.index(after: open)..<close].split(separator: "|", omittingEmptySubsequences: false)
      .flatMap { option in rests.map { "\(before)\(option)\($0)" } }
  }
}
