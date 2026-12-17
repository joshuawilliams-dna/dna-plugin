#!/usr/bin/env python3
"""Helper for scripts/trigger-suite.sh (stdlib only; run it through the .sh).

  build                       regenerate plugins/dna/evals/cases/ from the two jsonl files
  report JSON HALF            count fires per area from a `claude plugin eval --json` file
  add EXPECT AREA PROMPT [PAGE]   append one prompt to the tuning half, then rebuild

The jsonl files are the source of truth; the case folders are generated and are
overwritten on every build. Held-out prompts are never printed by this script.
"""
import json
import os
import re
import shutil
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
EVALS = os.path.join(ROOT, "plugins", "dna", "evals")
CASES = os.path.join(EVALS, "cases")
HALVES = ("tuning", "heldout")
AREAS = (
    "contracts-employment", "client-work", "conduct-relationships",
    "wellbeing-performance", "data-security", "time-money", "off-topic",
)
SKILL_MATCH = r'"skill"\s*:\s*"(?:[\w-]+:)?dna-company-knowledge"'

# Bar per half (task 13): at least 90% of should-fire prompts fire (27 of 30) and
# at most 10% of should-not prompts fire (1 of 18). See need_fire and max_false.


def read_half(half):
    path = os.path.join(EVALS, half + ".jsonl")
    rows = []
    with open(path, encoding="utf-8") as fh:
        for n, line in enumerate(fh, 1):
            line = line.strip()
            if not line:
                continue
            row = json.loads(line)
            if row.get("expect") not in ("fire", "no") or not row.get("prompt"):
                sys.exit("%s line %d: needs prompt and expect fire|no" % (half, n))
            rows.append(row)
    return rows


def case_name(half, idx, row):
    return "%s-%02d-%s-%s" % (half, idx, row["expect"], row.get("area", "none"))


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text)


def build():
    if os.path.isdir(CASES):
        shutil.rmtree(CASES)
    total = 0
    for half in HALVES:
        for idx, row in enumerate(read_half(half), 1):
            name = case_name(half, idx, row)
            d = os.path.join(CASES, half, name)
            tags = [half, row["expect"], row.get("area", "none")]
            write(os.path.join(d, "prompt.md"),
                  "---\ntags: [%s]\nruns: 3\nmax_turns: 1\ntimeout_seconds: 120\n"
                  "allowed_tools: [Skill]\n---\n%s\n" % (", ".join(tags), row["prompt"].strip()))
            if row["expect"] == "fire":
                grader = ("---\ntype: tool_used\ntool: Skill\ninput_match: '%s'\n---\n" % SKILL_MATCH)
                write(os.path.join(d, "graders", "skill-fired.md"), grader)
            else:
                grader = ("---\ntype: tool_used\ntool: Skill\ninput_match: '%s'\n"
                          "min: 0\nmax: 0\narm: both\n---\n" % SKILL_MATCH)
                write(os.path.join(d, "graders", "skill-silent.md"), grader)
            total += 1
    print("built %d cases in %s" % (total, os.path.relpath(CASES, ROOT)))


def run_signal(case_kind, run):
    """True if the skill fired in this run, False if not, None if the run has no verdict."""
    graders = run.get("graders") or []
    if not graders:
        return None
    g = graders[0]
    passed = bool(g.get("passed"))
    return passed if case_kind == "fire" else (not passed)


def report(json_path, half):
    with open(json_path, encoding="utf-8") as fh:
        data = json.load(fh)
    rows = read_half(half)
    by_name = {case_name(half, i, r): r for i, r in enumerate(rows, 1)}
    show_prompts = half != "heldout"

    per_prompt = []
    for case in data.get("cases", []):
        row = by_name.get(case["name"])
        if row is None:
            sys.exit("case %s is not in %s.jsonl: rebuild the cases" % (case["name"], half))
        if case.get("promptMarkdown", "").strip() != row["prompt"].strip():
            sys.exit("case %s differs from its jsonl line: rebuild the cases" % case["name"])
        runs = (case.get("arms") or {}).get("with") or []
        signals = [run_signal(row["expect"], r) for r in runs]
        valid = [s for s in signals if s is not None]
        fired = sum(1 for s in valid if s)
        per_prompt.append({
            "name": case["name"], "row": row, "runs": len(runs), "valid": len(valid),
            "signal_fired": fired,
            "fired": len(valid) > 0 and fired * 2 > len(valid),
            "errors": len(runs) - len(valid),
        })

    if len(per_prompt) != len(rows):
        print("WARNING: %d of %d prompts ran (a --case filter or an aborted run)" % (len(per_prompt), len(rows)))

    # "fired" above means the verdict signal. For a fire case that is the skill
    # firing; for a no case it is the skill firing too (the grader is inverted in
    # run_signal), so both read as "the skill fired in a majority of runs".
    areas = {}
    for p in per_prompt:
        a = areas.setdefault(p["row"].get("area", "none"), {"fire": [0, 0], "no": [0, 0]})
        k = p["row"]["expect"]
        a[k][1] += 1
        a[k][0] += 1 if p["fired"] else 0

    n_fire = sum(1 for p in per_prompt if p["row"]["expect"] == "fire")
    n_no = sum(1 for p in per_prompt if p["row"]["expect"] == "no")
    got_fire = sum(1 for p in per_prompt if p["row"]["expect"] == "fire" and p["fired"])
    got_false = sum(1 for p in per_prompt if p["row"]["expect"] == "no" and p["fired"])
    need_fire = (9 * n_fire + 9) // 10   # at least 90%, rounded up (30 -> 27)
    max_false = n_no // 10               # at most 10%, rounded down (18 -> 1)
    ok_fire = got_fire >= need_fire
    ok_no = got_false <= max_false

    suite = data.get("suite", {})
    print()
    print("trigger suite: %s half | ablation %s | cost $%.2f | %ss"
          % (half, suite.get("ablation", "?"), data.get("costUsd", 0), data.get("durationSeconds", "?")))
    print("a prompt counts as fired when the skill fired in a majority of its runs")
    print()
    print("%-24s %-18s %s" % ("area", "should fire", "should not fire (fired = bad)"))
    for area in sorted(areas):
        f = areas[area]["fire"]
        n = areas[area]["no"]
        print("%-24s %-18s %s" % (
            area,
            ("%d/%d fired" % tuple(f)) if f[1] else "-",
            ("%d/%d fired" % tuple(n)) if n[1] else "-"))
    print()
    print("should-fire prompts that fired:   %d/%d  (bar: %d or more)  %s"
          % (got_fire, n_fire, need_fire, "PASS" if ok_fire else "FAIL"))
    print("should-not prompts that fired:    %d/%d  (bar: %d at most)  %s"
          % (got_false, n_no, max_false, "PASS" if ok_no else "FAIL"))
    runs_total = sum(p["valid"] for p in per_prompt)
    runs_fired = sum(p["signal_fired"] for p in per_prompt)
    errs = sum(p["errors"] for p in per_prompt)
    print("runs with a verdict: %d, skill fired in %d of them; runs with no verdict: %d"
          % (runs_total, runs_fired, errs))

    misses = [p for p in per_prompt
              if (p["row"]["expect"] == "fire" and not p["fired"])
              or (p["row"]["expect"] == "no" and (p["fired"] or 0 < p["signal_fired"]))]
    if misses:
        print()
        print("misses (fire: did not fire; no: fired in at least one run):")
        for p in misses:
            kind = "MISS " if p["row"]["expect"] == "fire" else "FALSE"
            line = "  %s %s fired %d/%d" % (kind, p["name"], p["signal_fired"], p["valid"])
            if show_prompts:
                line += "  | " + re.sub(r"\s+", " ", p["row"]["prompt"])[:140]
            print(line)
    if not show_prompts:
        print("(held-out prompts are not printed)")
    sys.exit(0 if (ok_fire and ok_no and len(per_prompt) == len(rows)) else 1)


def add(expect, area, prompt, page):
    if expect not in ("fire", "no"):
        sys.exit("EXPECT must be fire or no")
    if area not in AREAS:
        sys.exit("AREA must be one of: " + ", ".join(AREAS))
    prompt = prompt.strip()
    existing = {r["prompt"].strip().lower() for h in HALVES for r in read_half(h)}
    if prompt.lower() in existing:
        sys.exit("that prompt is already in the suite")
    row = {"prompt": prompt, "expect": expect, "area": area,
           "page": page or "gap", "topic": "-", "origin": "real"}
    with open(os.path.join(EVALS, "tuning.jsonl"), "a", encoding="utf-8") as fh:
        fh.write(json.dumps(row, ensure_ascii=False) + "\n")
    print("added to tuning.jsonl (area %s, expect %s)" % (area, expect))
    build()


def main(argv):
    if len(argv) >= 2 and argv[1] == "build":
        build()
    elif len(argv) == 4 and argv[1] == "report":
        report(argv[2], argv[3])
    elif len(argv) in (5, 6) and argv[1] == "add":
        add(argv[2], argv[3], argv[4], argv[5] if len(argv) == 6 else None)
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main(sys.argv)
