"""Two checks the TypeSafe skill asks for, run on yesman's own data.

A. Is the verdict a judgment of its own, or just its bars? Compares the model's
   `verdict` with a score assembled from the three bars in code.
B. Does a companion Noul catch the "nothing fits" case better than an `other`
   option in `kind`? Asks a 10-way `kind` (no `other`) plus `fits`.

Usage: python3 eval/skill_check.py [--limit N]
"""

import argparse
import glob
import json
import statistics
import time
from datetime import datetime, timezone
from pathlib import Path

from probe import KIND_CRITERIA, USD_PER_TOKEN, api_key, ask, load_set

ROOT = Path(__file__).resolve().parent.parent

# Sign of each bar for the decision, when it has one. 0 stays out of the score.
VALENCE = {
    "purchase": {"will_use": 1, "impulse": -1},
    "money": {"reversible": 1, "afford_loss": 1, "others_money": -1},
    "work": {"control": 1, "fear": -1},
    "study": {"toward_goal": 1, "affordable": 1},
    "relationship": {"control": 1, "hot": -1},
    "confront": {"my_business": 1, "could_harm": -1},
    "time": {"postponable": -1},
    "risk": {"catastrophic": -1, "reversible": 1},
    "habit": {"toward_goal": 1, "will_stick": 1},
    "move": {"reversible": 1, "ties": -1},
    "other": {"control": 1},
}

KIND_QUESTION = {
    "type": "choice",
    "instructions": "What kind of decision is `question`? Judge by what the user "
                    "is weighing, not by where it happens.",
    "criteria": KIND_CRITERIA,
}

FITS_QUESTION = {
    "type": "noul",
    "instructions": "Does `question` describe a real decision the user could act on?",
}

BAND = lambda v: "yes" if v > 0.6 else "no" if v < 0.4 else "maybe"


def latest(pattern: str) -> Path:
    return Path(sorted(glob.glob(str(ROOT / "eval" / "results" / pattern)))[-1])


def pearson(xs: list[float], ys: list[float]) -> float:
    mx, my = statistics.mean(xs), statistics.mean(ys)
    num = sum((x - mx) * (y - my) for x, y in zip(xs, ys))
    den = (sum((x - mx) ** 2 for x in xs) * sum((y - my) ** 2 for y in ys)) ** 0.5
    return num / den if den else 0.0


def derived_verdict(kind: str, answers: dict) -> float | None:
    """Mean of the signed bars, with a negative bar counted as 1 - p."""
    signed = [(name, sign) for name, sign in VALENCE.get(kind, {}).items()]
    values = []
    for name, sign in signed:
        answer = answers.get(f"{kind}_{name}")
        if not answer or answer.get("noul") is None:
            continue
        value = answer["noul"]
        values.append(value if sign > 0 else 1 - value)
    return statistics.mean(values) if values else None


def check_a() -> None:
    path = latest("*-fanout.json")
    model, derived, per_kind = [], [], {}
    for row in json.load(open(path)):
        kind = row["response"]["answers"]["kind"]["choice"]
        verdict = row["response"]["answers"]["verdict"]["noul"]
        score = derived_verdict(kind, row["response"]["answers"])
        if score is None:
            continue
        model.append(verdict)
        derived.append(score)
        per_kind.setdefault(kind, []).append(abs(verdict - score))

    same_band = sum(BAND(m) == BAND(d) for m, d in zip(model, derived))
    print(f"A. verdict vs bars  ({path.name}, {len(model)} answers)")
    print(f"   correlation r = {pearson(model, derived):+.2f}")
    print(f"   mean |verdict - bars| = {statistics.mean(abs(m - d) for m, d in zip(model, derived)):.2f}")
    print(f"   same band = {same_band}/{len(model)}")
    for kind, deltas in sorted(per_kind.items()):
        print(f"   {kind:<13} n={len(deltas):<3} mean delta {statistics.mean(deltas):.2f}")


def check_b(limit: int | None) -> None:
    key = api_key()
    items = load_set("context")[:limit]
    rows, tokens, started = [], 0, time.time()
    for item in items:
        for lang in ("uk", "en", "es", "fr"):
            state = item.get(lang)
            if state is None:
                continue
            response, _ = ask(key, state, {"kind": KIND_QUESTION, "fits": FITS_QUESTION})
            answers = response["answers"]
            kind = answers["kind"]["choice"]
            fits = answers["fits"]["noul"]
            tokens += response["usage"]["input_tokens"]
            rows.append({"id": item["id"], "lang": lang, "nonsense": item["nonsense"],
                         "kind": kind, "fits": fits, "state": state,
                         "response": response})
            print(f"{item['id']} {lang}  {kind:<13} fits {fits:.2f}")

    real = [row for row in rows if not row["nonsense"]]
    junk = [row for row in rows if row["nonsense"]]
    print(f"\nB. 10 kinds + null Noul  ({len(rows)} answers, {time.time() - started:.0f}s)")
    print(f"   fits on real questions: mean {statistics.mean(r['fits'] for r in real):.2f}"
          f", below 0.5: {sum(r['fits'] < 0.5 for r in real)}/{len(real)}")
    if junk:
        print(f"   fits on nonsense:       mean {statistics.mean(r['fits'] for r in junk):.2f}"
              f", values {[round(r['fits'], 2) for r in junk]}")

    old = latest("*-fanout.json")
    previous = {(row["id"], row["lang"]): row["response"]["answers"]["kind"]["choice"]
                for row in json.load(open(old))}
    agree = sum(1 for row in rows if previous.get((row["id"], row["lang"])) == row["kind"])
    print(f"   same kind as the 11-way choice: {agree}/{len(rows)}")
    from collections import Counter
    print(f"   kinds used: {dict(Counter(row['kind'] for row in rows))}")

    cost = tokens * USD_PER_TOKEN
    print(f"   {tokens} tokens, ${cost:.5f}")
    out = ROOT / "eval" / "results" / f"{datetime.now(timezone.utc):%Y%m%dT%H%M%SZ}-kindcheck.json"
    out.write_text(json.dumps(rows, ensure_ascii=False, indent=2))
    print(f"   raw: {out.relative_to(ROOT)}")


def check_c(limit: int | None) -> None:
    """The jaggedness page says a Choice leans toward the option listed first.
    Same request, but the criteria are in reverse order."""
    key = api_key()
    items = load_set("context")[:limit]
    shuffled = dict(reversed(list(KIND_CRITERIA.items())))
    question = dict(KIND_QUESTION, criteria=shuffled)
    first = next(iter(shuffled))
    rows = []
    for item in items:
        for lang in ("uk", "en", "es", "fr"):
            state = item.get(lang)
            if state is None:
                continue
            response, _ = ask(key, state, {"kind": question})
            rows.append({"id": item["id"], "lang": lang, "nonsense": item["nonsense"],
                         "kind": response["answers"]["kind"]["choice"]})
    previous = {(row["id"], row["lang"]): row["response"]["answers"]["kind"]["choice"]
                for row in json.load(open(latest("*-fanout.json")))}
    agree = sum(1 for r in rows if previous.get((r["id"], r["lang"])) == r["kind"])
    print(f"\nC. choice option order (reversed, first option is `{first}`)")
    print(f"   same kind as the normal order: {agree}/{len(rows)}")
    moved = sum(1 for r in rows if r["kind"] == first)
    print(f"   answers landing on the new first option: {moved}/{len(rows)}")
    flips = [f"{r['id']} {r['lang']}: {previous.get((r['id'], r['lang']))} -> {r['kind']}"
             for r in rows if previous.get((r["id"], r["lang"])) != r["kind"]]
    for line in flips[:12]:
        print("  ", line)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--limit", type=int)
    parser.add_argument("--skip-b", action="store_true")
    parser.add_argument("--order", action="store_true", help="only the option-order check")
    args = parser.parse_args()
    if args.order:
        check_c(args.limit)
        return
    check_a()
    if not args.skip_b:
        check_b(args.limit)


if __name__ == "__main__":
    main()
