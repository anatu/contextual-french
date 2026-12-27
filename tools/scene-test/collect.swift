// Collects Apple Maps lookups at jittered real places, to test the scene rules.
// Build: swiftc collect.swift -o /tmp/collect   Run: /tmp/collect data/round2.json
// Apple limits lookup rate, so calls are spaced out. A full run takes about five minutes.
import Foundation
import MapKit
setvbuf(stdout, nil, _IOLBF, 0)

let scenes: [(String, [MKPointOfInterestCategory])] = [
  ("station", [.publicTransport]), ("cafe", [.cafe]), ("bakery", [.bakery]), ("restaurant", [.restaurant]),
  ("grocery", [.foodMarket]), ("pharmacy", [.pharmacy]), ("hotel", [.hotel]),
  ("sight", [.museum, .landmark, .nationalMonument, .castle]), ("shop", [.store]), ("park", [.park, .beach])]
let all = scenes.flatMap { $0.1 }
// name, centre, main train station
let cities: [(String, (Double, Double), (Double, Double))] = [
  ("Marseille", (43.2965, 5.3760), (43.3027, 5.3806)), ("Toulouse", (43.6045, 1.4440), (43.6113, 1.4538)),
  ("Nantes", (47.2140, -1.5570), (47.2173, -1.5418)), ("Lille", (50.6370, 3.0630), (50.6365, 3.0709)),
  ("Montpellier", (43.6085, 3.8795), (43.6046, 3.8805)), ("Dijon", (47.3220, 5.0415), (47.3234, 5.0272)),
  ("Avignon", (43.9490, 4.8060), (43.9418, 4.8053))]

func gauss() -> Double { sqrt(-2 * log(Double.random(in: 1e-9...1))) * cos(2 * .pi * Double.random(in: 0...1)) }
func jitter(_ c: CLLocationCoordinate2D, _ s: Double) -> CLLocationCoordinate2D {
  .init(latitude: c.latitude + gauss() * s / 111320, longitude: c.longitude + gauss() * s / (111320 * cos(c.latitude * .pi / 180)))
}
func lookup(_ c: CLLocationCoordinate2D, _ r: Double, _ cats: [MKPointOfInterestCategory]) async -> [MKMapItem] {
  for _ in 0..<4 {
    let q = MKLocalPointsOfInterestRequest(center: c, radius: r); q.pointOfInterestFilter = .init(including: cats)
    do { let x = try await MKLocalSearch(request: q).start(); try? await Task.sleep(for: .seconds(1.15)); return x.mapItems }
    catch { if (error as NSError).code == 4 { try? await Task.sleep(for: .seconds(1.15)); return [] }
      print("rate limited, waiting"); try? await Task.sleep(for: .seconds(15)) }
  }
  return []
}
func rows(_ items: [MKMapItem], from p: CLLocationCoordinate2D) -> [[String: Any]] {
  let here = CLLocation(latitude: p.latitude, longitude: p.longitude)
  return items.compactMap { i in
    guard let k = i.pointOfInterestCategory, let s = scenes.first(where: { $0.1.contains(k) })?.0 else { return nil }
    let c = i.placemark.coordinate
    return ["s": s, "n": i.name ?? "", "d": here.distance(from: CLLocation(latitude: c.latitude, longitude: c.longitude))]
  }
}
var out: [[String: Any]] = []
for (city, centre, gare) in cities {
  let cc = CLLocationCoordinate2D(latitude: centre.0, longitude: centre.1)
  var truths: [(String, String, CLLocationCoordinate2D, Double)] =
    [("train_station", "main station", .init(latitude: gare.0, longitude: gare.1), 60)]
  for (s, cats) in scenes {
    let found = await lookup(cc, 1500, cats).filter { s != "station" || ($0.name ?? "").range(of: "gare", options: .caseInsensitive) == nil }
    if let m = found.randomElement() { truths.append((s, m.name ?? "", m.placemark.coordinate, s == "station" ? 40 : 15)) }
  }
  for (s, name, c, sigma) in truths {
    let p = jitter(c, sigma)
    let near = await lookup(p, 150, all), transit = await lookup(p, 200, [.publicTransport])
    out.append(["city": city, "truth": s, "name": name, "cand": rows(near, from: p), "transit": rows(transit, from: p)])
  }
  print(city, "done, samples so far", out.count)
}
try! JSONSerialization.data(withJSONObject: out).write(to: URL(fileURLWithPath: CommandLine.arguments[1]))
