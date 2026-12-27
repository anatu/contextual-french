import CoreLocation
import XCTest

/// Whole-app runs against live Apple Maps with simulated positions. Needs a network.
@MainActor
class AppTestCase: XCTestCase {
  nonisolated override func setUp() { continueAfterFailure = false }

  func place(_ latitude: Double, _ longitude: Double) {
    XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: latitude, longitude: longitude))
  }

  func launch(level: Int = 1, fresh: Bool = true) -> XCUIApplication {
    let app = XCUIApplication()
    app.launchArguments = ["-level", "\(level)"] + (fresh ? ["-fresh", "YES"] : [])
    app.launch()
    allowLocation()
    return app
  }

  func allowLocation(wait: TimeInterval = 2) {
    let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
    if allow.waitForExistence(timeout: wait) { allow.tap() }
  }

  func scenes(_ app: XCUIApplication) -> [String] {
    (1...3).map { app.buttons["scene\($0)"] }.filter(\.exists).map(\.label)
  }

  func attach(_ app: XCUIApplication, _ name: String) {
    let shot = XCTAttachment(screenshot: app.screenshot())
    shot.name = name
    shot.lifetime = .keepAlways
    add(shot)
  }

  func skipIntroduction(_ app: XCUIApplication) {
    if app.buttons["try"].waitForExistence(timeout: 1) { app.buttons["try"].tap() }
  }

  func type(_ text: String, in app: XCUIApplication) {
    let field = app.descendants(matching: .any)["answerField"].firstMatch
    XCTAssertTrue(field.waitForExistence(timeout: 3))
    field.tap()
    field.typeText(text)
    app.buttons["check"].tap()
    XCTAssertTrue(app.staticTexts["feedback"].waitForExistence(timeout: 3))
  }
}

final class PlaceTests: AppTestCase {
  /// The five fixed positions from PLAN.md, Phase 1.
  func testExpectedSceneIsInTheTopThree() {
    let spots = [
      ("Gare de Lyon", 48.8443, 2.3744, "Train station"),
      ("Nice-Ville", 43.7045, 7.2619, "Train station"),
      ("Café de Flore", 48.8541, 2.3326, "Café"),
      ("Abbesses metro", 48.8844, 2.3386, "Metro or bus stop"),
      ("Buttes-Chaumont park", 48.8800, 2.3828, "Street or park"),
    ]
    continueAfterFailure = true
    for (name, latitude, longitude, expected) in spots {
      place(latitude, longitude)
      let app = launch()
      XCTAssertTrue(app.staticTexts["prompt"].waitForExistence(timeout: 6), name)
      _ = app.buttons["scene1"].waitForExistence(timeout: 3)
      let found = scenes(app)
      print("RESULT \(name): \(found)")
      XCTAssertTrue(found.contains(expected), "\(name): \(found)")
      attach(app, name)
      app.terminate()
    }
  }

  func testFreshInstallNeedsOnePromptOnly() {
    place(43.7045, 7.2619)
    let app = XCUIApplication()
    app.resetAuthorizationStatus(for: .location)
    app.launchArguments = ["-level", "1", "-fresh", "YES"]
    app.launch()
    let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    let allow = springboard.buttons["Allow While Using App"]
    XCTAssertTrue(allow.waitForExistence(timeout: 5))
    allow.tap()
    let start = Date()
    XCTAssertTrue(app.staticTexts["prompt"].waitForExistence(timeout: 5))
    print("RESULT first question \(Date().timeIntervalSince(start)) s after the answer, as seen by the test")
    XCTAssertFalse(springboard.alerts.firstMatch.exists)
    XCTAssertTrue(scenes(app).contains("Train station"))
  }

  func testRefusedLocationStillTeaches() {
    let app = XCUIApplication()
    app.resetAuthorizationStatus(for: .location)
    app.launchArguments = ["-level", "1", "-fresh", "YES"]
    app.launch()
    let refuse = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Don’t Allow"]
    XCTAssertTrue(refuse.waitForExistence(timeout: 5))
    refuse.tap()
    XCTAssertTrue(app.staticTexts["prompt"].waitForExistence(timeout: 5))
    XCTAssertTrue(app.buttons["Anywhere"].exists)
    attach(app, "Location refused")
    app.buttons["more"].tap()
    app.buttons["Café"].firstMatch.tap()
    XCTAssertTrue(app.buttons["scene1"].waitForExistence(timeout: 2))
    XCTAssertEqual(scenes(app), ["Café"])
    app.resetAuthorizationStatus(for: .location)
  }

  /// A tap is remembered at that spot, across launches.
  func testCorrectionIsRemembered() {
    place(48.8800, 2.3828)
    var app = launch(fresh: false)
    XCTAssertTrue(app.staticTexts["prompt"].waitForExistence(timeout: 6))
    app.buttons["more"].tap()
    app.buttons["Hotel"].firstMatch.tap()
    XCTAssertTrue(app.staticTexts["fallback"].waitForExistence(timeout: 2), "no hotel phrases yet")
    app.terminate()
    app = launch(fresh: false)
    XCTAssertTrue(app.buttons["scene1"].waitForExistence(timeout: 6))
    XCTAssertTrue(scenes(app).contains("Hotel"), "\(scenes(app))")
  }
}

final class SessionUITests: AppTestCase {
  func testMarkingAndSwitchingAtLevelThree() {
    place(48.8443, 2.3744)
    let app = launch(level: 3)
    XCTAssertTrue(app.buttons["scene1"].waitForExistence(timeout: 6))
    XCTAssertEqual(scenes(app).first, "Train station")
    skipIntroduction(app)
    type("je voudrais une aller simple pour lyon", in: app)
    XCTAssertEqual(app.staticTexts["feedback"].label, "Nearly")
    XCTAssertTrue(app.staticTexts["note"].label.contains("masculine"))
    attach(app, "Known mistake")

    // The answered question stays. The rest switch.
    app.buttons["more"].tap()
    app.buttons["Café"].firstMatch.tap()
    XCTAssertEqual(app.staticTexts["feedback"].label, "Nearly")
    app.buttons["next"].tap()
    skipIntroduction(app)
    XCTAssertTrue(app.staticTexts["I'd like a coffee, please."].waitForExistence(timeout: 2))
    type("un café svp", in: app)
    XCTAssertEqual(app.staticTexts["feedback"].label, "Correct")
    app.buttons["next"].tap()
    skipIntroduction(app)
    XCTAssertTrue(app.staticTexts["The bill, please."].waitForExistence(timeout: 2))
    type("je souhaite régler ma consommation", in: app)
    XCTAssertEqual(app.staticTexts["feedback"].label, "I don't know that one")
    attach(app, "Not recognised")
  }

  func testLevel1() { run(level: 1) }
  func testLevel2() { run(level: 2) }
  func testLevel3() { run(level: 3) }
  func testLevel4() { run(level: 4) }
  func testLevel5() { run(level: 5) }

  /// Plays a whole train station session, with any answer, and keeps a picture of every screen.
  private func run(level: Int) {
    place(48.8443, 2.3744)
    let app = launch(level: level)
    XCTAssertTrue(app.staticTexts["prompt"].waitForExistence(timeout: 6))
    var steps = 0
    while !app.staticTexts["score"].exists, steps < 12 {
      steps += 1
      if app.buttons["try"].exists {
        attach(app, "Level \(level) step \(steps) new phrase")
        if steps == 1 { app.buttons["play"].tap() }
        app.buttons["try"].tap()
      }
      let field = app.descendants(matching: .any)["answerField"].firstMatch
      if app.buttons["option1"].waitForExistence(timeout: 1) {
        attach(app, "Level \(level) step \(steps) question")
        app.buttons["option1"].tap()
      } else if field.exists {
        attach(app, "Level \(level) step \(steps) question")
        type("je ne sais pas trop", in: app)
      } else {
        app.buttons.matching(identifier: "tile").allElementsBoundByIndex.prefix(4).forEach { $0.tap() }
        attach(app, "Level \(level) step \(steps) question")
        app.buttons["check"].tap()
      }
      XCTAssertTrue(app.staticTexts["feedback"].waitForExistence(timeout: 2))
      attach(app, "Level \(level) step \(steps) feedback")
      app.buttons["next"].tap()
    }
    XCTAssertTrue(app.staticTexts["score"].waitForExistence(timeout: 2))
    XCTAssertEqual(steps, 5, "five questions, or two questions and three replies")
    attach(app, "Level \(level) summary")
    app.buttons["again"].tap()
    XCTAssertTrue(app.staticTexts["prompt"].waitForExistence(timeout: 2))
  }
}
