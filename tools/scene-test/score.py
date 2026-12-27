"""Scores the scene rules in PLAN.md section 5 against collected lookups.
Usage: python3 score.py test.json [weights.json]   weights.json supplies how common each place type is.
       python3 score.py --dump                     writes data/expected.json for the Swift parity test."""
import collections, json, math, pathlib, re, sys

GARE = re.compile(r"\bgare\b|\btgv\b", re.I)
NOT_GARE = re.compile(r"routi[eè]re|taxi", re.I)
SCENES = ["station", "cafe", "bakery", "restaurant", "grocery", "pharmacy", "hotel", "sight", "shop", "park"]


def rank(sample, base, gare_rule=True):
    """Returns [(share, scene)], best first."""
    score = {}
    for s in SCENES:
        sigma = 40 if s == "station" else 15
        near = [c["d"] for c in sample["cand"] if c["s"] == s]
        score[s] = sum(math.exp(-d * d / (2 * sigma**2)) / sigma**2 for d in near) / max(base[s], 1)
    total = sum(score.values()) or 1
    ranked = sorted(((v / total, s) for s, v in score.items()), reverse=True)
    if not gare_rule:
        return ranked
    gares = [c["d"] for c in sample.get("transit", []) if GARE.search(c["n"]) and not NOT_GARE.search(c["n"])]
    if gares and min(gares) <= 160:
        index = next(i for i, r in enumerate(ranked) if r[1] == "station")
        share = ranked.pop(index)[0]
        ranked.insert(0 if min(gares) <= 75 else min(index, 2), (share, "train_station"))
    return ranked


def wilson(k, n):
    p, z = k / n, 1.96
    mid, half = (p + z * z / 2 / n) / (1 + z * z / n), z * math.sqrt(p * (1 - p) / n + z * z / 4 / n / n) / (1 + z * z / n)
    return f"{k}/{n} {p:.0%} [{mid - half:.0%} to {mid + half:.0%}]"


def dump():
    folder = pathlib.Path(__file__).parent / "data"
    rounds = [json.loads((folder / f"round{i}.json").read_text()) for i in (1, 2)]
    base = collections.Counter(c["s"] for d in rounds[0] for c in d["cand"])
    cases = []
    for d in rounds[0] + rounds[1]:
        ranked = rank(d, base)
        cases.append({"cand": d["cand"], "transit": d.get("transit", []), "top": [s for _, s in ranked[:3]], "confidence": ranked[0][0]})
    (folder / "expected.json").write_text(json.dumps(cases))
    print("wrote", len(cases), "cases")


if __name__ == "__main__":
    if sys.argv[1:] == ["--dump"]:
        sys.exit(dump())
    data = json.load(open(sys.argv[1]))
    base = collections.Counter(c["s"] for d in json.load(open(sys.argv[2] if len(sys.argv) > 2 else sys.argv[1])) for c in d["cand"])
    print("weights", dict(base))
    for rule in (False, True):
        first = top3 = 0
        per = collections.defaultdict(lambda: [0, 0, 0])
        for d in data:
            names = [s for _, s in rank(d, base, rule)]
            ok = {d["truth"]} if rule else {"station" if d["truth"] == "train_station" else d["truth"]}
            a, b = names[0] in ok, bool(ok & set(names[:3]))
            first += a; top3 += b
            per[d["truth"]][0] += 1; per[d["truth"]][1] += a; per[d["truth"]][2] += b
        print("with train station rule" if rule else "without", "| first", wilson(first, len(data)), "| top 3", wilson(top3, len(data)))
        print("   type: [n, first, top 3]", dict(per))
    false = [(d["city"], d["truth"], d["name"]) for d in data if d["truth"] != "train_station" and rank(d, base)[0][1] == "train_station"]
    print("wrongly called train station first:", false)
