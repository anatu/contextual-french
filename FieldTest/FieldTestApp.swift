import SwiftUI

@main
struct FieldTestApp: App {
  @State private var model = FieldTestModel()
  @Environment(\.scenePhase) private var scenePhase
  @State private var wasInBackground = true

  var body: some SwiftUI.Scene {
    WindowGroup {
      ContentView(model: model)
        .onChange(of: scenePhase, initial: true) { _, phase in
          // The permission prompt makes the app inactive, not backgrounded, so it does not restart the reading.
          if phase == .background { wasInBackground = true }
          if phase == .active, wasInBackground {
            wasInBackground = false
            model.start()
          }
        }
    }
  }
}
