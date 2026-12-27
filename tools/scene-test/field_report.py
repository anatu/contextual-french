"""Scores a file exported from the Phase 0 app and applies the gate in PLAN.md section 11.
Usage: python3 field_report.py field-test.json"""
import collections, json, math, statistics, sys

import score

CATEGORY = {"PublicTransport": "station", "Cafe": "cafe", "Bakery": "bakery", "Restaurant": "restaurant",
            "FoodMarket": "grocery", "Pharmacy": "pharmacy", "Hotel": "hotel", "Store": "shop", "Museum": "sight",
            "Landmark": "sight", "NationalMonument": "sight", "Castle": "sight", "Park": "park", "Beach": "park"}
APP_NAME = {"metro_bus": "station", "street": "park"}
FRANCE = {"station": 43, "cafe": 122, "bakery": 87, "restaurant": 885, "grocery": 250, "pharmacy": 24,
          "hotel": 210, "sight": 139, "shop": 1502, "park": 27}
MOVING = 25 / 3.6


def metres(fix, place):
    y = (place["latitude"] - fix["latitude"]) * 111320
    x = (place["longitude"] - fix["longitude"]) * 111320 * math.cos(math.radians(fix["latitude"]))
    return math.hypot(x, y)


def rows(places, fix):
    return [{"s": CATEGORY[p["category"].replace("MKPOICategory", "")], "n": p["name"], "d": metres(fix, p)}
            for p in places if p["category"].replace("MKPOICategory", "") in CATEGORY]


def rescore(reading, base, fix):
    names = [s for _, s in score.rank({"cand": rows(reading["places"], fix), "transit": rows(reading["transit"], fix)}, base)]
    return (["on_the_move"] if fix["speed"] > MOVING else []) + names


def hit(names, reading, fix):
    """Position of the truth in the top 3, or None. Outside France the two transit scenes count as one."""
    truth = APP_NAME.get(reading["truth"], reading["truth"])
    in_france = 41 <= fix["latitude"] <= 51.2 and -5.3 <= fix["longitude"] <= 9.6
    ok = {truth} if in_france or truth not in ("station", "train_station") else {"station", "train_station"}
    return next((i for i, n in enumerate(names[:3]) if n in ok), None)


def main(path):
    log = json.load(open(path))
    readings = log["readings"]
    home = [r for r in readings if r["truth"] == "none"]
    failed = [r for r in readings if r.get("lookupError")]
    scored = [r for r in readings if r not in home and r not in failed]
    print(f"{log['device']}, iOS {log['system']}, French voices: {', '.join(log['frenchVoices']) or 'none'}")
    print(f"{len(readings)} opens: {len(scored)} scored, {len(home)} home or none, {len(failed)} failed lookups")
    if not scored:
        return
    local = collections.Counter({s: 1 for s in FRANCE})
    for r in readings:
        local.update(p["s"] for p in rows(r["places"], r["fixes"][r["usedFix"]]))

    used = lambda r: r["fixes"][r["usedFix"]]
    best = lambda r: min(r["fixes"], key=lambda f: f["accuracy"])
    shown = lambda r: [APP_NAME.get(g["scene"], g["scene"]) for g in r["guesses"]]
    variants = {"as shown in the app": [hit(shown(r), r, used(r)) for r in scored],
                "with counts from this city": [hit(rescore(r, local, used(r)), r, used(r)) for r in scored],
                "with the most accurate position": [hit(rescore(r, FRANCE, best(r)), r, best(r)) for r in scored]}
    for name, hits in variants.items():
        print(f"\n{name}\n  first  {score.wilson(hits.count(0), len(hits))}\n  top 3  {score.wilson(sum(h is not None for h in hits), len(hits))}")

    hits = variants["as shown in the app"]
    by_truth = collections.defaultdict(list)
    for r, h in zip(scored, hits):
        by_truth[r["truth"]].append(h)
    print("\nby scene: opens, right first, top 3")
    for truth, h in sorted(by_truth.items()):
        print(f"  {truth:14} {len(h):3} {h.count(0):3} {sum(x is not None for x in h):3}")
    print("\nmisses")
    for r, h in zip(scored, hits):
        if h is None:
            print(f"  {r['openedAt']}  {r['truth']}, guessed {', '.join(shown(r)[:3])}, accuracy {used(r)['accuracy']:.0f} m")

    times = [r["secondsToGuess"] for r in scored]
    print(f"\ntime to guess: median {statistics.median(times):.1f} s, slowest {max(times):.1f} s, within 3 s {sum(t <= 3 for t in times)}/{len(times)}")
    print(f"position error reported: median {statistics.median(used(r)['accuracy'] for r in scored):.0f} m")

    first, top = hits.count(0) / len(hits), sum(h is not None for h in hits) / len(hits)
    spots = []
    for r in readings:
        here = used(r)
        if not any(t == r["truth"] and metres(f, here) < 75 for t, f in spots):
            spots.append((r["truth"], here))
    enough = len(readings) >= 40 and len(spots) >= 20
    verdict = "PASS" if first >= .5 and top >= .85 else "FAIL"
    print(f"\nGATE: {verdict if enough else f'not enough data yet ({len(readings)} of 40 opens, {len(spots)} of 20 places), currently {verdict}'}")


if __name__ == "__main__":
    main(sys.argv[1])
