#!/usr/bin/env bash
# Trigger suite for the dna plugin: does the skill fire when it should?
#
#   scripts/trigger-suite.sh tuning            48 prompts, use while changing the trigger
#   scripts/trigger-suite.sh heldout           48 prompts, score ONCE at the end of a change
#   scripts/trigger-suite.sh add fire AREA "prompt text" [NOTION_PAGE_URL]
#                                              add a missed real prompt to the tuning half
#
# Every prompt is one `claude plugin eval` case under plugins/dna/evals/cases/,
# graded on whether the Skill tool called dna:dna-company-knowledge in the first
# turn. The cases are generated from plugins/dna/evals/tuning.jsonl and heldout.jsonl
# on every run. Prints fire and no-fire counts per area and exits 1 when a half
# misses the bar (27 of 30 should-fire prompts fire, at most 1 of 18 should-not).
#
# Options (after the half):
#   -j N            runs at once, 1 to 8 (default 4)
#   --runs N        runs per prompt (default 3; a prompt fires when most runs fire)
#   --ablation M    none (default: faster, cheaper) or with-without (adds the no-plugin arm)
#   --model ID      model to test with (default claude-sonnet-5-5)
#   --state S       SessionStart nudge to test: ok (default), missing, needs_auth, failed
#   --case GLOB     only cases whose name matches, e.g. 'tuning-1*'
#
# Needs the claude CLI (2.1.269 or later) and python3. Each run is a real model
# call on your own account: a tuning pass is about 144 short runs.

set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
helper=(python3 -I "$root/scripts/trigger_suite.py")

die() { echo "trigger-suite: $*" >&2; exit 2; }
command -v claude >/dev/null 2>&1 || die "the claude CLI is not on PATH"
command -v python3 >/dev/null 2>&1 || die "python3 is not on PATH"

[ $# -ge 1 ] || { sed -n '2,24p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }

if [ "$1" = add ]; then
  shift
  [ $# -ge 3 ] || die 'usage: trigger-suite.sh add fire|no AREA "prompt" [NOTION_PAGE_URL]'
  "${helper[@]}" add "$@"
  echo "Reminder: take out colleague names and anything private before you commit."
  exit 0
fi

half=$1; shift
case "$half" in tuning|heldout) ;; *) die "first argument must be tuning or heldout (or add)";; esac

jobs=4 runs=3 ablation=none model=claude-sonnet-5-5 state=ok casefilter=""
while [ $# -gt 0 ]; do
  case "$1" in
    -j) jobs=${2:?-j needs a number}; shift 2;;
    --runs) runs=${2:?--runs needs a number}; shift 2;;
    --ablation) ablation=${2:?}; shift 2;;
    --model) model=${2:?}; shift 2;;
    --state) state=${2:?}; shift 2;;
    --case) casefilter=${2:?}; shift 2;;
    *) die "unknown option: $1";;
  esac
done
case "$ablation" in none|with-without) ;; *) die "--ablation must be none or with-without";; esac
case "$state" in ok|missing|needs_auth|failed) ;; *) die "--state must be ok, missing, needs_auth or failed";; esac

"${helper[@]}" build

stamp=$(date +%Y%m%d-%H%M%S)
out="$root/plugins/dna/evals/results/$half-$stamp"
mkdir -p "$out"

# The eval sandbox has no Notion connector, so the plugin's SessionStart check
# would always report "missing". This variable makes it report the state under
# test instead (see check-notion.sh).
export EVAL_DNA_NOTION_STATUS=$state

args=("./plugins/dna" --tag "$half" -j "$jobs" --runs "$runs" --ablation "$ablation"
      --model "$model" --trust-plugin --no-publish
      --output-dir "$out" --json "$out/result.json" --report "$out/report.html")
[ -n "$casefilter" ] && args+=(--case "$casefilter")

echo "trigger-suite: $half | model $model | nudge state $state | $runs runs per prompt | -j $jobs | ablation $ablation"
# `claude plugin eval` exits 1 when a case is under its threshold; the bar here is
# the one in the report, so ignore that code and fail on the report instead.
claude plugin eval "${args[@]}" >"$out/eval.log" 2>&1 || true
[ -s "$out/result.json" ] || { tail -20 "$out/eval.log" >&2; die "no result file; see $out/eval.log"; }

echo "results: ${out#"$root"/}/"
"${helper[@]}" report "$out/result.json" "$half"
