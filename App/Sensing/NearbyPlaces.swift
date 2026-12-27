import Core
import CoreLocation
@preconcurrency import MapKit

/// One raw map result.
struct MapPlace: Codable {
  var name, category: String
  var latitude, longitude, distance: Double
}

/// The two map lookups behind every guess. The app and the field test share this file.
enum NearbyPlaces {
  static let scenes: [MKPointOfInterestCategory: Scene] = [
    .publicTransport: .metroOrBus, .cafe: .cafe, .bakery: .bakery, .restaurant: .restaurant,
    .foodMarket: .grocery, .pharmacy: .pharmacy, .hotel: .hotel, .store: .shop,
    .museum: .sight, .landmark: .sight, .nationalMonument: .sight, .castle: .sight,
    .park: .street, .beach: .street,
  ]

  static func everything(near location: CLLocation) async throws -> [MapPlace] {
    try await look(near: location, radius: 150, categories: Array(scenes.keys))
  }

  static func transit(near location: CLLocation) async throws -> [MapPlace] {
    try await look(near: location, radius: 200, categories: [.publicTransport])
  }

  static func forRanking(_ places: [MapPlace]) -> [NearbyPlace] {
    places.compactMap { place in
      scenes[MKPointOfInterestCategory(rawValue: place.category)]
        .map { NearbyPlace(scene: $0, name: place.name, distance: place.distance) }
    }
  }

  private static func look(near location: CLLocation, radius: Double, categories: [MKPointOfInterestCategory])
    async throws -> [MapPlace]
  {
    let request = MKLocalPointsOfInterestRequest(center: location.coordinate, radius: radius)
    request.pointOfInterestFilter = MKPointOfInterestFilter(including: categories)
    do {
      return try await MKLocalSearch(request: request).start().mapItems.compactMap { item in
        guard let category = item.pointOfInterestCategory else { return nil }
        let c = if #available(iOS 26, *) { item.location.coordinate } else { item.placemark.coordinate }
        return MapPlace(
          name: item.name ?? "", category: category.rawValue, latitude: c.latitude, longitude: c.longitude,
          distance: location.distance(from: CLLocation(latitude: c.latitude, longitude: c.longitude)))
      }
    } catch let error as MKError where error.code == .placemarkNotFound {
      return []  // Nothing in range is an answer, not a failure.
    }
  }
}
