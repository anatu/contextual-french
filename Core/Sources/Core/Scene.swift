/// The 12 scenes from PLAN.md section 4.
public enum Scene: String, CaseIterable, Codable, Sendable {
  case trainStation = "train_station"
  case metroOrBus = "metro_bus"
  case onTheMove = "on_the_move"
  case cafe, bakery, restaurant, grocery, shop, pharmacy, hotel, sight
  case street

  public var title: String {
    switch self {
    case .trainStation: "Train station"
    case .metroOrBus: "Metro or bus stop"
    case .onTheMove: "On the move"
    case .cafe: "Café"
    case .bakery: "Bakery"
    case .restaurant: "Restaurant"
    case .grocery: "Grocery or market"
    case .shop: "Shop"
    case .pharmacy: "Pharmacy"
    case .hotel: "Hotel"
    case .sight: "Museum or sight"
    case .street: "Street or park"
    }
  }
}

/// One place from a map lookup. Transit places all arrive as `.metroOrBus`; the ranker spots train stations by name.
public struct NearbyPlace: Codable, Equatable, Sendable {
  public var scene: Scene
  public var name: String
  public var distance: Double

  public init(scene: Scene, name: String, distance: Double) {
    self.scene = scene
    self.name = name
    self.distance = distance
  }
}

public struct RankedScene: Codable, Equatable, Sendable {
  public var scene: Scene
  /// Share of the total score, 0 to 1.
  public var confidence: Double

  public init(scene: Scene, confidence: Double) {
    self.scene = scene
    self.confidence = confidence
  }
}
