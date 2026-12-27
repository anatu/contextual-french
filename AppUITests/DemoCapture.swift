import XCTest

/// Captures the app screens used in the pitch video. Skipped in normal test runs; `video/make.sh` turns it on.
final class DemoCapture: AppTestCase {
  private var count = 0

  nonisolated override func setUpWithError() throws {
    try XCTSkipUnless(ProcessInfo.processInfo.environment["CAPTURE_DEMO"] != nil, "only for the video")
  }

  private func shoot(_ app: XCUIApplication, _ name: String) {
    count += 1
    attach(app, "\(name)-\(String(format: "%03d", count))")
  }

  /// Types one letter at a time, with a picture after each.
  private func typeSlowly(_ text: String, in app: XCUIApplication, _ name: String) {
    let field = app.descendants(matching: .any)["answerField"].firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 3))
    field.tap()
    _ = app.keyboards.firstMatch.waitForExistence(timeout: 2)
    shoot(app, name)
    for letter in text {
      field.typeText(String(letter))
      shoot(app, name)
    }
  }

  private func check(_ app: XCUIApplication, _ name: String) {
    app.buttons["check"].tap()
    XCTAssertTrue(app.staticTexts["feedback"].waitForExistence(timeout: 3))
    sleep(1)
    shoot(app, name)
  }

  func testStation() {
    place(48.8443, 2.3744)
    let app = launch(level: 3)
    XCTAssertTrue(app.buttons["try"].waitForExistence(timeout: 6))
    sleep(1)
    shoot(app, "station-intro")
    app.buttons["try"].tap()
    typeSlowly("je voudrais une aller simple pour lyon", in: app, "station-type")
    check(app, "station-nearly")
    app.buttons["next"].tap()
    app.buttons["try"].tap()
    typeSlowly("où est le quai numéro trois", in: app, "quai-type")
    check(app, "quai-correct")
  }

  func testPickMeaning() {
    place(48.8443, 2.3744)
    let app = launch(level: 1)
    app.buttons["try"].tap()
    XCTAssertTrue(app.buttons["option1"].waitForExistence(timeout: 3))
    shoot(app, "pick-question")
    app.buttons["I'd like a one-way ticket to Lyon, please."].tap()
    XCTAssertTrue(app.staticTexts["feedback"].waitForExistence(timeout: 3))
    sleep(1)
    shoot(app, "pick-correct")
  }

  func testCafe() {
    place(48.8541, 2.3326)
    let app = launch(level: 2)
    XCTAssertTrue(app.buttons["Café"].waitForExistence(timeout: 6))
    app.buttons["Café"].tap()
    XCTAssertTrue(app.staticTexts["Je voudrais un café, s'il\u{A0}vous\u{A0}plaît."].waitForExistence(timeout: 3))
    sleep(1)
    shoot(app, "cafe-intro")
    app.buttons["try"].tap()
    XCTAssertTrue(app.buttons["check"].waitForExistence(timeout: 3))
    shoot(app, "cafe-tiles")
    for word in ["je", "voudrais", "un", "café", "s'il\u{A0}vous\u{A0}plaît"] {
      app.buttons.matching(identifier: "tile").matching(NSPredicate(format: "label == %@", word)).firstMatch.tap()
      shoot(app, "cafe-tiles")
    }
    check(app, "cafe-correct")
  }

  func testConversation() {
    place(48.8443, 2.3744)
    let app = launch(level: 5)
    app.buttons["try"].tap()
    app.buttons["Show me"].tap()
    app.buttons["next"].tap()
    typeSlowly("à quelle heure est le prochain train", in: app, "talk-type")
    check(app, "talk-correct")
  }
}
