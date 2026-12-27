import Foundation

/// The detection rules from PLAN.md section 5.
/// `tools/scene-test/score.py` holds the same rules in Python; a test keeps the two in step.
public enum SceneRanker {
  /// How often each place type appears in lookups across seven French cities.
  public static let howCommon: [Scene: Double] = [
    .metroOrBus: 43, .cafe: 122, .bakery: 87, .restaurant: 885, .grocery: 250,
    .pharmacy: 24, .hotel: 210, .sight: 139, .shop: 1502, .street: 27,
  ]

  static let movingSpeed = 25 / 3.6  // metres per second

  /// - Parameters:
  ///   - places: everything within 150 m.
  ///   - transit: transit places within 200 m, from a separate lookup.
  ///   - speed: metres per second. iOS sends a negative number when it does not know.
  ///   - remembered: the scene the user last tapped at this spot.
  public static func rank(
    places: [NearbyPlace], transit: [NearbyPlace], speed: Double?, remembered: Scene? = nil
  ) -> [RankedScene] {
    var scores: [Scene: Double] = [:]
    for place in places {
      guard let common = howCommon[place.scene] else { continue }
      let sigma: Double = place.scene == .metroOrBus ? 40 : 15
      scores[place.scene, default: 0] += exp(-pow(place.distance, 2) / (2 * sigma * sigma)) / (sigma * sigma) / common
    }
    if let remembered {
      // Train stations are still scored as transit at this point.
      scores[remembered == .trainStation ? .metroOrBus : remembered]? *= 3
    }
    let total = scores.values.reduce(0, +)

    // Ties and empty lookups fall back to this order, so "street or park" leads when nothing is near.
    let fallback: [Scene] = [.street, .restaurant, .cafe, .shop, .grocery, .metroOrBus, .bakery, .hotel, .sight, .pharmacy]
    var ranked = fallback.enumerated()
      .map { (order: $0.offset, item: RankedScene(scene: $0.element, confidence: total > 0 ? (scores[$0.element] ?? 0) / total : 0)) }
      .sorted { ($0.item.confidence, -$0.order) > ($1.item.confidence, -$1.order) }
      .map(\.item)

    if let gare = nearestTrainStation(in: transit), gare <= 160,
      let index = ranked.firstIndex(where: { $0.scene == .metroOrBus })
    {
      let old = ranked.remove(at: index)
      let goesFirst = gare <= 75 || index == 0
      ranked.insert(RankedScene(scene: .trainStation, confidence: old.confidence), at: goesFirst ? 0 : min(index, 2))
    }
    // The map may not know the place at all. A remembered scene still gets a spot in the scene bar.
    if let remembered, !ranked.prefix(3).contains(where: { $0.scene == remembered }) {
      let old = ranked.firstIndex { $0.scene == remembered }.map { ranked.remove(at: $0) }
      ranked.insert(old ?? RankedScene(scene: remembered, confidence: 0), at: 1)
    }
    if let speed, speed > movingSpeed {
      ranked.removeAll { $0.scene == .onTheMove }
      ranked.insert(RankedScene(scene: .onTheMove, confidence: 1), at: 0)
    }
    return ranked
  }

  /// What can still be said when the map lookup fails: rule 1, then memory alone.
  public static func rankWithoutMap(speed: Double?, remembered: Scene?) -> [RankedScene] {
    var ranked = remembered.map { [RankedScene(scene: $0, confidence: 0)] } ?? []
    if let speed, speed > movingSpeed {
      ranked.removeAll { $0.scene == .onTheMove }
      ranked.insert(RankedScene(scene: .onTheMove, confidence: 1), at: 0)
    }
    return ranked
  }

  /// Whether to trust the first guess for the whole session.
  /// A station that leads by name counts as sure: its confidence number can be low, but 6 of 7 were right.
  /// (A lone station comes from memory without a map, which is only a hint.)
  public static func isSure(_ ranked: [RankedScene]) -> Bool {
    guard let first = ranked.first else { return false }
    return first.confidence >= 0.7 || (first.scene == .trainStation && ranked.count > 1)
  }

  static func nearestTrainStation(in transit: [NearbyPlace]) -> Double? {
    transit.filter { isTrainStation($0.name) }.map(\.distance).min()
  }

  static func isTrainStation(_ name: String) -> Bool {
    func has(_ pattern: String) -> Bool {
      name.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
    return has(#"\b(gare|tgv)\b"#) && !has("routi[eè]re|taxi")
  }
}
