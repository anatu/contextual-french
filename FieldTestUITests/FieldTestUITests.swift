import CoreLocation
import XCTest

/// Runs the whole flow against live Apple Maps with a simulated position. Needs a network.
final class FieldTestUITests: XCTestCase {
  @MainActor func testGuessesAndSavesAtFrenchPlaces() throws {
    let spots: [(name: String, latitude: Double, longitude: Double, truth: String)] = [
      ("Paris Gare de Lyon", 48.8443, 2.3744, "Train station"),
      ("Nice-Ville", 43.7045, 7.2619, "Train station"),
      ("Marseille Saint-Charles", 43.3027, 5.3806, "Train station"),
    ]
    let app = XCUIApplication()
    for (index, spot) in spots.enumerated() {
      XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: spot.latitude, longitude: spot.longitude))
      if index == 0 { app.launch() } else { app.buttons["New reading"].tap() }
      let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
      if index == 0, allow.waitForExistence(timeout: 5) { allow.tap() }

      XCTAssertTrue(app.staticTexts["Where are you really?"].waitForExistence(timeout: 15), spot.name)
      let guesses = (1...3).map { app.descendants(matching: .any)["guess\($0)"].firstMatch.label }
      print("RESULT \(spot.name): \(guesses)")
      XCTAssertTrue(guesses.contains { $0.contains(spot.truth) }, "\(spot.name): \(guesses)")
      app.buttons[spot.truth].tap()
      XCTAssertTrue(app.staticTexts["Saved"].waitForExistence(timeout: 3), spot.name)
    }
    let shot = XCTAttachment(screenshot: app.screenshot())
    shot.lifetime = .keepAlways
    add(shot)
  }

  /// Counts are compared before and after, so readings already on the device do not matter.
  @MainActor func testUndoHomeAndRelaunch() throws {
    XCUIDevice.shared.location = XCUILocation(location: CLLocation(latitude: 45.7672, longitude: 4.8340))
    let app = XCUIApplication()
    app.launch()
    let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["Allow While Using App"]
    if allow.waitForExistence(timeout: 3) { allow.tap() }
    let question = app.staticTexts["Where are you really?"]
    XCTAssertTrue(question.waitForExistence(timeout: 15))
    let before = opens(app)

    app.buttons["Pharmacy"].tap()
    XCTAssertEqual(opens(app), before + 1)
    app.buttons["Undo"].tap()
    XCTAssertEqual(opens(app), before)
    app.buttons["Home, hotel room or none of these"].tap()
    XCTAssertEqual(opens(app), before + 1)

    app.terminate()
    app.launch()
    XCTAssertTrue(question.waitForExistence(timeout: 15))
    XCTAssertEqual(opens(app), before + 1, "readings must survive a relaunch")
  }

  @MainActor private func opens(_ app: XCUIApplication) -> Int {
    let label = app.staticTexts.matching(NSPredicate(format: "label CONTAINS ' of 40'")).firstMatch.label
    return Int(label.components(separatedBy: CharacterSet.decimalDigits.inverted).first { !$0.isEmpty } ?? "") ?? -1
  }
}
