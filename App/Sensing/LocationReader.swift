import CoreLocation

/// Position updates, reduced to what the app needs.
enum LocationReader {
  enum Event: Sendable {
    /// The permission prompt is on screen.
    case asking
    /// The user has answered the prompt.
    case answered
    /// Location is off or only approximate.
    case unavailable
    case fix(CLLocation)
  }

  static func events() -> AsyncStream<Event> {
    AsyncStream { continuation in
      let task = Task {
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }
        var isAsking = false
        do {
          for try await update in CLLocationUpdate.liveUpdates() {
            if update.authorizationRequestInProgress {
              if !isAsking { continuation.yield(.asking) }
              isAsking = true
              continue
            }
            if isAsking {
              isAsking = false
              continuation.yield(.answered)
            }
            if update.authorizationDenied || update.authorizationDeniedGlobally || update.accuracyLimited {
              continuation.yield(.unavailable)
            } else if let location = update.location, abs(location.timestamp.timeIntervalSinceNow) < 15 {
              continuation.yield(.fix(location))
            }
          }
        } catch {
          continuation.yield(.unavailable)
        }
        continuation.finish()
      }
      continuation.onTermination = { _ in task.cancel() }
    }
  }
}
