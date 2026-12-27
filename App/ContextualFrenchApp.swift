import Core
import SwiftData
import SwiftUI

@main
struct ContextualFrenchApp: App {
  @State private var model: NowModel
  @State private var speaker = Speaker()
  @State private var leftAt: Date? = .distantPast
  @Environment(\.scenePhase) private var scenePhase

  init() {
    do {
      // Tests launch with "-fresh YES" to start without saved progress and leave none behind.
      let isFresh = UserDefaults.standard.bool(forKey: "fresh")
      let container = try ModelContainer(
        for: Schema(Store.models), configurations: ModelConfiguration(isStoredInMemoryOnly: isFresh))
      let library = try Library(folder: Bundle.main.bundleURL.appending(path: "Content"))
      _model = State(initialValue: NowModel(library: library, store: Store(container: container)))
    } catch {
      fatalError("Could not load the phrases or the saved progress: \(error)")
    }
  }

  var body: some SwiftUI.Scene {
    WindowGroup {
      NowView(model: model)
        .environment(speaker)
        .onChange(of: scenePhase, initial: true) { _, phase in
          // The permission prompt makes the app inactive, not backgrounded, so it does not count as leaving.
          if phase == .background { leftAt = .now }
          if phase == .active, let left = leftAt {
            leftAt = nil
            model.opened(after: Date.now.timeIntervalSince(left))
          }
        }
    }
  }
}
