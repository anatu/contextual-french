import Foundation
import Testing

@testable import Core

@Suite struct SceneRankerTests {
  func place(_ scene: Scene, _ distance: Double, _ name: String = "") -> NearbyPlace {
    NearbyPlace(scene: scene, name: name, distance: distance)
  }

  @Test func nothingNearbyIsStreet() {
    #expect(SceneRanker.rank(places: [], transit: [], speed: nil).first?.scene == .street)
  }

  @Test func rarePlaceBeatsCommonPlaceAtTheSameDistance() {
    let ranked = SceneRanker.rank(places: [place(.shop, 10), place(.pharmacy, 10)], transit: [], speed: nil)
    #expect(ranked.first?.scene == .pharmacy)
  }

  @Test(arguments: [(27.0, true), (24.0, false), (-3.6, false)])
  func onlyRealSpeedCountsAsMoving(kmh: Double, moving: Bool) {
    let ranked = SceneRanker.rank(places: [place(.cafe, 5)], transit: [], speed: kmh / 3.6)
    #expect((ranked.first?.scene == .onTheMove) == moving)
  }

  @Test func closeTrainStationLeads() {
    let ranked = SceneRanker.rank(places: [place(.cafe, 2)], transit: [place(.metroOrBus, 70, "Gare de Lyon")], speed: nil)
    #expect(ranked.first?.scene == .trainStation)
  }

  @Test func fartherTrainStationStaysInTheTopThree() {
    let near = [place(.cafe, 2), place(.shop, 5), place(.restaurant, 5), place(.hotel, 30)]
    let ranked = SceneRanker.rank(places: near, transit: [place(.metroOrBus, 150, "Gare du Nord")], speed: nil)
    #expect(ranked.first?.scene == .cafe)
    #expect(ranked.prefix(3).contains { $0.scene == .trainStation })
    #expect(!ranked.contains { $0.scene == .metroOrBus })
  }

  @Test func rememberedSceneIsAHintNotAnOverride() {
    let near = [place(.cafe, 20), place(.bakery, 18)]
    #expect(SceneRanker.rank(places: near, transit: [], speed: nil).first?.scene == .bakery)
    #expect(SceneRanker.rank(places: near, transit: [], speed: nil, remembered: .cafe).first?.scene == .cafe)
    let onTop = SceneRanker.rank(places: [place(.cafe, 60), place(.bakery, 1)], transit: [], speed: nil, remembered: .cafe)
    #expect(onTop.first?.scene == .bakery)
  }

  @Test(arguments: Scene.allCases) func rememberedSceneIsAlwaysOffered(scene: Scene) {
    let near = [place(.pharmacy, 2), place(.hotel, 5), place(.bakery, 5)]
    let ranked = SceneRanker.rank(places: near, transit: [place(.metroOrBus, 150, "Gare du Nord")], speed: nil, remembered: scene)
    #expect(ranked.prefix(3).contains { $0.scene == scene })
    #expect(Set(ranked.map(\.scene)).count == ranked.count)
  }

  @Test func withoutAMapOnlySpeedAndMemoryCount() {
    #expect(SceneRanker.rankWithoutMap(speed: -1, remembered: nil).isEmpty)
    #expect(SceneRanker.rankWithoutMap(speed: nil, remembered: .cafe).map(\.scene) == [.cafe])
    #expect(SceneRanker.rankWithoutMap(speed: 30, remembered: .cafe).map(\.scene) == [.onTheMove, .cafe])
  }

  @Test func stationLeadingByNameCountsAsSure() {
    let near = [place(.cafe, 5), place(.bakery, 5)]
    let ranked = SceneRanker.rank(places: near, transit: [place(.metroOrBus, 70, "Gare de Lyon")], speed: nil)
    #expect(ranked[0].confidence < 0.7 && SceneRanker.isSure(ranked))
    #expect(!SceneRanker.isSure(SceneRanker.rank(places: near, transit: [], speed: nil)))
    #expect(!SceneRanker.isSure(SceneRanker.rankWithoutMap(speed: nil, remembered: .trainStation)))
    #expect(!SceneRanker.isSure([]))
  }

  @Test(arguments: [
    ("Gare de Lyon", true), ("Avignon TGV", true), ("Châtelet", false), ("Garennes", false),
    ("Gare Routière Saint-Charles", false), ("Station Taxis Gare Saint Jean", false),
  ])
  func trainStationNames(name: String, expected: Bool) {
    #expect(SceneRanker.isTrainStation(name) == expected)
  }
}

/// Checks that Swift and `score.py` agree. The lookup data is not in git, so this runs only where it exists:
/// python3 tools/scene-test/score.py --dump
@Suite struct ParityTests {
  struct Case: Decodable {
    struct Place: Decodable { var s, n: String; var d: Double }
    var cand, transit: [Place]
    var top: [String]
    var confidence: Double
  }
  static let file = URL(filePath: #filePath).deletingLastPathComponent()
    .appending(path: "../../../tools/scene-test/data/expected.json").standardized

  @Test(.enabled(if: FileManager.default.fileExists(atPath: file.path)))
  func matchesPython() throws {
    let cases = try JSONDecoder().decode([Case].self, from: Data(contentsOf: Self.file))
    #expect(cases.count > 100)
    let names: [String: Scene] = ["station": .metroOrBus, "park": .street]
    func convert(_ p: Case.Place) -> NearbyPlace {
      NearbyPlace(scene: names[p.s] ?? Scene(rawValue: p.s)!, name: p.n, distance: p.d)
    }
    for item in cases {
      let ranked = SceneRanker.rank(places: item.cand.map(convert), transit: item.transit.map(convert), speed: nil)
      #expect(ranked.prefix(3).map(\.scene) == item.top.map { names[$0] ?? Scene(rawValue: $0)! })
      #expect(abs(ranked[0].confidence - item.confidence) < 1e-6)
    }
  }
}
