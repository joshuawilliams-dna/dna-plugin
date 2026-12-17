#!/usr/bin/env bash
# Tests for the DNA time hook (plugins/dna/scripts/time-hook.sh).
#
#   bash tests/time-hook.test.sh
#
# Runs the hook under /bin/bash (3.2 on macOS, the oldest shell it must support) with a
# faked clock (DNA_HOOK_NOW) and fixture profiles, in a throwaway DNA_HOME. Touches no
# real profile and makes no network call. Needs python3 only to parse the JSON output.
# Exits non-zero when any check fails.

set -u
ROOT=$(cd "${BASH_SOURCE[0]%/*}/.." && pwd)
HOOK=$ROOT/plugins/dna/scripts/time-hook.sh
SHIPPED_REAL=$ROOT/plugins/dna/messages/time-hook.conf
SHIPPED=$SHIPPED_REAL   # replaced below by a repeat=stretch copy, so the stretch tests keep testing stretches
FIX=$ROOT/tests/fixtures/time-hook
SHELL_UNDER_TEST=${HOOK_TEST_SHELL:-/bin/bash}
MAX_MS=${HOOK_MAX_MS:-50}
RUNS=${HOOK_TIMING_RUNS:-20}

WORK=$(mktemp -d) || exit 1
trap 'rm -rf "$WORK"' EXIT
sed 's/^repeat=prompt$/repeat=stretch/' "$SHIPPED_REAL" >"$WORK/shipped-stretch.conf"
SHIPPED=$WORK/shipped-stretch.conf
PASS=0
FAIL=0

command -v python3 >/dev/null 2>&1 || { echo "time-hook.test: python3 is required" >&2; exit 1; }
[ -x "$SHELL_UNDER_TEST" ] || { echo "time-hook.test: no shell at $SHELL_UNDER_TEST" >&2; exit 1; }

ok() { PASS=$((PASS + 1)); }
bad() { FAIL=$((FAIL + 1)); printf 'FAIL: %s\n' "$1" >&2; [ -n "${2:-}" ] && printf '      %s\n' "$2" >&2; }

# new_home <profile fixture name | none>: fresh DNA_HOME, sets $H
new_home() {
  H=$(mktemp -d "$WORK/home.XXXXXX")
  if [ "$1" != none ]; then cp "$FIX/$1" "$H/profile.conf"; fi
}

# run <local time>: runs the hook, sets $OUT $ERR $RC. MSGFILE overrides the message file.
run() {
  OUT=$(env DNA_HOME="$H" DNA_HOOK_NOW="$1" DNA_TIME_MESSAGES="${MSGFILE:-$SHIPPED}" \
    "$SHELL_UNDER_TEST" "$HOOK" 2>"$WORK/err")
  RC=$?
  ERR=$(cat "$WORK/err")
}

silent() { # silent <label> <time>
  run "$2"
  if [ "$RC" = 0 ] && [ -z "$OUT" ] && [ -z "$ERR" ]; then ok; else bad "$1: expected silence at $2" "rc=$RC out=${OUT:0:80} err=${ERR:0:80}"; fi
}

message() { # message <label> <time>
  run "$2"
  if [ "$RC" = 0 ] && [ -z "$ERR" ] && [ -n "$OUT" ] && [ "$(printf '%s\n' "$OUT" | wc -l | tr -d ' ')" = 1 ] && field system >/dev/null 2>&1; then
    ok
  else
    bad "$1: expected exactly one JSON message at $2" "rc=$RC out=${OUT:0:80} err=${ERR:0:80}"
  fi
}

# field system|context: the field of the last output, via python's JSON parser.
field() {
  printf '%s' "$OUT" | python3 -c '
import json, sys
d = json.loads(sys.stdin.read())
h = d["hookSpecificOutput"]
assert h["hookEventName"] == "UserPromptSubmit"
print({"system": d["systemMessage"], "context": h["additionalContext"]}[sys.argv[1]], end="")
' "$1"
}

has() { case $1 in *"$2"*) return 0 ;; *) return 1 ;; esac; }

expect() { # expect <label> <command...>
  local label=$1; shift
  if "$@"; then ok; else bad "$label"; fi
}

WH=157c981da5b181ed9c83c73183b37967
CT=1a4c981da5b18082b166d16c175a6501
REMOTE_PAGE=149c981da5b180e4babedfffbd2cd2ea

# Fri 2026-12-18 ... Mon 2026-12-21. 2026-12-16 is a Wednesday.
# ---------------------------------------------------------------- shipped message file
section_ok() {
  grep -q "^\[employee\]" "$SHIPPED" && grep -q "^\[contractor\]" "$SHIPPED" \
    && grep -q "^\[remote\]" "$SHIPPED" && grep -q "^\[unknown\]" "$SHIPPED" && grep -q "^\[defaults\]" "$SHIPPED"
}
expect "shipped messages: sections defaults, employee, remote, contractor, unknown" section_ok
remote_short() { # employee text plus the remote line stays under 420 characters
  awk '/^\[/ { sec = $0 } sec == "[employee]" && /^system=/ { e = length($0) - 7 } sec == "[remote]" && /^system_append=/ { a = length($0) - 14 } END { exit !(e + 1 + a <= 420) }' "$SHIPPED"
}
expect "shipped remote message (employee text plus one line) is 420 characters or less" remote_short
no_number() { ! grep -v '^#' "$SHIPPED" | grep -qE '37[.,]5|\b40\b|\b36\b|hours a week|hours per week'; }
expect "shipped messages state no weekly-hours number (Notion has two)" no_number
ctx_fits() { awk '/^context=/ { v = substr($0, 9); gsub(/\{start\}|\{end\}/, "00:00", v); if (length(v) > 250) bad = 1 } END { exit bad }' "$SHIPPED"; }
expect "every shipped context fits in 250 characters without being cut off" ctx_fits
sys_short() { awk '/^system=/ { v = substr($0, 8); gsub(/\{start\}|\{end\}/, "00:00", v); if (length(v) > 300) bad = 1 } END { exit bad }' "$SHIPPED"; }
expect "every shipped system message is 300 characters or less" sys_short

# ---------------------------------------------------------------- the four profiles
profile_suite() { # profile_suite <name> <fixture|none> <start> <end> <before-start> <last-in-hours> <kind>
  local name=$1 fixture=$2 start=$3 end=$4 pre=$5 last=$6 kind=$7 s c
  new_home "$fixture"

  silent "$name: Wednesday midday is silent" 2026-12-16T12:00
  silent "$name: $start sharp is in hours" "2026-12-16T$start"
  silent "$name: $last is still in hours" "2026-12-16T$last"
  message "$name: $end is after hours" "2026-12-16T$end"
  s=$(field system); c=$(field context)

  expect "$name: additionalContext is 250 characters or less" test "${#c}" -le 250
  expect "$name: no placeholder left in the message" bash -c '! printf "%s%s" "$1" "$2" | grep -q "[{}]"' _ "$s" "$c"
  case $kind in
    employee)
      expect "$name: employee message links the Working Hours page" has "$s" "$WH"
      expect "$name: employee message names the usual hours $start-$end" has "$s" "$start-$end"
      expect "$name: employee message says nothing about contractors" bash -c '! printf "%s" "$1" | grep -qi contractor' _ "$s"
      expect "$name: employee message has no Remote.com line" bash -c '! printf "%s%s" "$1" "$2" | grep -q "$3"' _ "$s" "$c" "$REMOTE_PAGE"
      ;;
    remote)
      expect "$name: remote message keeps the employee wording and Working Hours link" has "$s" "$WH"
      expect "$name: remote message names the usual hours $start-$end" has "$s" "$start-$end"
      expect "$name: remote message adds the Remote.com page link" has "$s" "$REMOTE_PAGE"
      expect "$name: remote context points to the Remote.com page" has "$c" "$REMOTE_PAGE"
      expect "$name: remote message says nothing about contractors" bash -c '! printf "%s" "$1" | grep -qi contractor' _ "$s"
      ;;
    contractor)
      expect "$name: contractor message links the Contractor page" has "$s" "$CT"
      expect "$name: contractor message never links Working Hours" bash -c '! printf "%s%s" "$1" "$2" | grep -q "$3"' _ "$s" "$c" "$WH"
      expect "$name: contractor wording has no overtime rule" bash -c '! printf "%s%s" "$1" "$2" | grep -qi overtime' _ "$s" "$c"
      expect "$name: contractor message says they manage their own schedule" has "$s" "manage your own schedule"
      expect "$name: contractor message has no Remote.com line" bash -c '! printf "%s%s" "$1" "$2" | grep -q "$3"' _ "$s" "$c" "$REMOTE_PAGE"
      ;;
    unknown)
      expect "$name: no-profile message points to /dna:dna-profile" has "$s" "/dna:dna-profile"
      expect "$name: no-profile message states no overtime rule" bash -c '! printf "%s" "$1" | grep -qi overtime' _ "$s"
      expect "$name: no-profile message links neither hours page" bash -c '! printf "%s" "$1" | grep -qE "$2|$3"' _ "$s" "$WH" "$CT"
      ;;
  esac

  # Same stretch: later that evening, next morning before start. Silent.
  silent "$name: repeat the same evening is silent" 2026-12-16T22:30
  silent "$name: next morning, still the same stretch" 2026-12-17T06:00
  silent "$name: next morning just before start, still the same stretch" "2026-12-17T$pre"
  silent "$name: next day in hours" 2026-12-17T12:00
  # A new stretch the next evening: one message again.
  message "$name: next evening is a new stretch" "2026-12-17T$end"
  silent "$name: and silent on its repeat" "2026-12-17T$end"

  # Weekend: Friday evening starts one stretch that runs to Monday morning.
  new_home "$fixture"
  message "$name: Friday evening" "2026-12-18T$end"
  silent "$name: Saturday is the same stretch" 2026-12-19T10:00
  silent "$name: Sunday is the same stretch" 2026-12-20T15:00
  silent "$name: Monday early is the same stretch" 2026-12-21T07:30
  silent "$name: Monday in hours" 2026-12-21T12:00
  message "$name: Monday evening starts a new stretch" "2026-12-21T$end"

  # First prompt of the day is early morning, or a weekend morning, with no history.
  new_home "$fixture"
  message "$name: first prompt Thursday 06:00" 2026-12-17T06:00
  silent "$name: Thursday 06:30 same stretch" 2026-12-17T06:30
  new_home "$fixture"
  message "$name: first prompt Saturday" 2026-12-19T10:00
  silent "$name: Sunday after the Saturday message" 2026-12-20T10:00
  new_home "$fixture"
  message "$name: first prompt Monday 07:00" 2026-12-21T07:00
}

profile_suite "NL employee" profile-nl-employee.conf 09:00 18:00 08:59 17:59 employee
profile_suite "Madrid employee" profile-madrid-employee.conf 09:00 18:00 08:59 17:59 employee
profile_suite "Remote.com employee" profile-remote.conf 09:00 18:00 08:59 17:59 remote
profile_suite "contractor" profile-contractor.conf 10:00 19:00 09:59 18:59 contractor
profile_suite "no profile" none 09:00 18:00 08:59 17:59 unknown

# ---------------------------------------------------------------- country overrides
MSGFILE=$FIX/messages-country.conf
new_home profile-madrid-employee.conf; message "country file: Madrid" 2026-12-16T22:00; m=$(field system)
expect "Spain override is used for a Spanish employee" has "$m" "TEST-SPAIN employee text 09:00-18:00 in Spain"
new_home profile-nl-employee.conf; message "country file: NL" 2026-12-16T22:00; n=$(field system)
expect "NL employee gets the generic employee text" has "$n" "GENERIC employee text 09:00-18:00"
new_home profile-contractor.conf; message "country file: contractor" 2026-12-16T22:00; k=$(field system)
expect "contractor gets the contractor text, not an employee override" has "$k" "GENERIC contractor text"
MSGFILE=

# ---------------------------------------------------------------- remote falls back to employee text
MSGFILE=$FIX/messages-remote.conf
new_home profile-remote.conf; message "remote file: Remote.com hire" 2026-12-16T22:00; r=$(field system)
expect "remote without own text uses the employee text plus its appended line" test "$r" = "GENERIC employee text 09:00-18:00 PLUS-REMOTE-LINE"
expect "remote without own context falls back to the employee context" test "$(field context)" = "GENERIC employee context"
MSGFILE=$FIX/messages-country.conf
new_home none; printf 'contract=remote\ncountry=Spain\n' >"$H/profile.conf"; message "country file: Remote.com hire in Spain" 2026-12-16T22:00
expect "remote falls back to the employee country override" has "$(field system)" "TEST-SPAIN employee text"
MSGFILE=

# ---------------------------------------------------------------- quoting and length
MSGFILE=$FIX/messages-edge.conf
new_home profile-nl-employee.conf; message "edge file: quotes, backslash, tab" 2026-12-16T22:00
e=$(field system); c=$(field context)
expect "quotes and backslash survive JSON escaping" has "$e" 'He said "hours" and a back\slash'
expect "edge fixture context really is over 250 characters" test "$(grep '^context=' "$FIX/messages-edge.conf" | awk '{print length($0) - 8}')" -gt 250
expect "an over-long context is cut to exactly 250 characters" test "${#c}" -eq 250
MSGFILE=

# ---------------------------------------------------------------- hostile or broken input
new_home none
printf 'country=$(touch %s/pwned)\ncontract=employee; touch %s/pwned2\nhours_start=09:00\n' "$WORK" "$WORK" >"$H/profile.conf"
message "hostile profile is only data" 2026-12-16T22:00
expect "hostile profile ran no command" bash -c '[ ! -e "$1/pwned" ] && [ ! -e "$1/pwned2" ]' _ "$WORK"
expect "a contract value that is not employee or contractor counts as unknown" has "$(field system)" "/dna:dna-profile"

new_home none
printf 'contract=employee\r\ncountry=Spain\r\n' >"$H/profile.conf"
message "CRLF profile" 2026-12-16T22:00
expect "CRLF profile still reads as an employee" has "$(field system)" "$WH"

new_home none; printf 'contract=employee\nhours_start=25:00\nhours_end=18:00\n' >"$H/profile.conf"
message "invalid hour in profile" 2026-12-16T22:00
expect "invalid hours fall back to the defaults" has "$(field system)" "09:00-18:00"
new_home none; printf 'contract=employee\nhours_start=18:00\nhours_end=09:00\n' >"$H/profile.conf"
message "start after end" 2026-12-16T22:00
expect "start after end falls back to the defaults" has "$(field system)" "09:00-18:00"
new_home none; printf 'contract=employee\ndays=abc\n' >"$H/profile.conf"
silent "bad days value falls back to Monday to Friday, midday in hours" 2026-12-16T12:00
message "bad days value, Saturday is after hours" 2026-12-19T12:00

new_home none; printf 'contract=employee\ndays=1,2,3,4\n' >"$H/profile.conf"
message "four-day week: Friday is after hours" 2026-12-18T12:00
silent "four-day week: Saturday is the same stretch" 2026-12-19T12:00
silent "four-day week: Monday in hours" 2026-12-21T12:00
new_home none; printf 'contract=employee\ndays=1,2,3,4\n' >"$H/profile.conf"
message "four-day week: Thursday evening" 2026-12-17T18:30
silent "four-day week: Friday is the same stretch" 2026-12-18T12:00

new_home profile-nl-employee.conf; printf 'time_hook=off\n' >>"$H/profile.conf"
silent "time_hook=off keeps the hook quiet at night" 2026-12-16T23:00
expect "time_hook=off writes no state" test ! -e "$H/time-hook.state"

new_home profile-nl-employee.conf
for t in garbage "" 2026-13-40T99:99 "2026-12-16"; do
  OUT=$(env DNA_HOME="$H" DNA_HOOK_NOW="$t" DNA_TIME_MESSAGES="$SHIPPED" "$SHELL_UNDER_TEST" "$HOOK" 2>&1 </dev/null); RC=$?
  # An empty DNA_HOOK_NOW falls through to the real clock, so only the exit code is fixed there.
  if [ "$RC" = 0 ]; then ok; else bad "bad clock value '$t' must exit 0" "rc=$RC"; fi
  case $t in garbage | 2026-13-40T99:99 | 2026-12-16) [ -z "$OUT" ] && ok || bad "bad clock value '$t' must print nothing" "$OUT" ;; esac
done

OUT=$(env DNA_HOME="$H" DNA_HOOK_NOW=2026-12-16T22:00 DNA_TIME_MESSAGES="$WORK/missing.conf" "$SHELL_UNDER_TEST" "$HOOK" 2>&1); RC=$?
if [ "$RC" = 0 ] && [ -z "$OUT" ]; then ok; else bad "missing message file must be silent" "rc=$RC out=$OUT"; fi

OUT=$(env DNA_HOME=/dev/null/nope DNA_HOOK_NOW=2026-12-16T22:00 DNA_TIME_MESSAGES="$SHIPPED" "$SHELL_UNDER_TEST" "$HOOK" 2>&1); RC=$?
if [ "$RC" = 0 ] && [ -z "$OUT" ]; then ok; else bad "state that cannot be saved must stay silent, not repeat" "rc=$RC out=${OUT:0:80}"; fi

# The default message path resolves from the plugin root, and the real clock works.
new_home profile-nl-employee.conf
OUT=$(env -u DNA_TIME_MESSAGES DNA_HOME="$H" CLAUDE_PLUGIN_ROOT="$ROOT/plugins/dna" DNA_HOOK_NOW=2026-12-16T22:00 "$SHELL_UNDER_TEST" "$HOOK" 2>&1); RC=$?
if [ "$RC" = 0 ] && has "$OUT" "$WH"; then ok; else bad "default message file under CLAUDE_PLUGIN_ROOT" "rc=$RC out=${OUT:0:80}"; fi
new_home profile-nl-employee.conf
OUT=$(env -u DNA_HOOK_NOW DNA_HOME="$H" DNA_TIME_MESSAGES="$SHIPPED" "$SHELL_UNDER_TEST" "$HOOK" 2>&1); RC=$?
if [ "$RC" = 0 ] && { [ -z "$OUT" ] || printf '%s' "$OUT" | python3 -c 'import json,sys; json.loads(sys.stdin.read())' 2>/dev/null; }; then ok; else bad "real clock run is silent or valid JSON" "rc=$RC out=${OUT:0:80}"; fi

# ---------------------------------------------------------------- the profile file mode and state
new_home profile-nl-employee.conf
run 2026-12-16T22:00
expect "state file records the stretch" grep -q '^stretch=' "$H/time-hook.state"
expect "state file is private (owner only)" bash -c '[ "$(stat -f %Lp "$1" 2>/dev/null || stat -c %a "$1")" = 600 ]' _ "$H/time-hook.state"

# ---------------------------------------------------------------- weekday arithmetic vs python
python3 - >"$WORK/weekdays.txt" <<'EOF'
import datetime
ranges = [("1999-12-29", "2000-01-04"), ("2000-02-26", "2000-03-03"), ("2024-02-26", "2024-03-04"),
          ("2026-12-26", "2027-01-05"), ("2100-02-25", "2100-03-03"), ("2026-03-26", "2026-04-02")]
for a, b in ranges:
    d, end = datetime.date.fromisoformat(a), datetime.date.fromisoformat(b)
    while d <= end:
        print(d.isoformat(), 1 if d.weekday() < 5 else 0)
        d += datetime.timedelta(days=1)
EOF
new_home profile-nl-employee.conf
wrong=''
while read -r day work; do
  : >"$H/time-hook.state"
  run "${day}T12:00"
  if [ "$work" = 1 ] && [ -z "$OUT" ]; then :; elif [ "$work" = 0 ] && [ -n "$OUT" ]; then :; else wrong="$wrong $day"; fi
done <"$WORK/weekdays.txt"
if [ -z "$wrong" ]; then ok; else bad "weekday arithmetic disagrees with python on:$wrong"; fi

# ---------------------------------------------------------------- repeat=prompt (the shipped setting for the demo)
expect "shipped message file sets repeat=prompt for the demo" grep -q '^repeat=prompt$' "$SHIPPED_REAL"
new_home profile-nl-employee.conf
MSGFILE=$SHIPPED_REAL
message "repeat=prompt: after hours, first prompt shows the note" 2026-12-16T22:00
message "repeat=prompt: the next prompt shows it again" 2026-12-16T22:05
message "repeat=prompt: and the one after" 2026-12-16T22:06
message "repeat=prompt: on a weekend too" 2026-12-19T10:00
silent "repeat=prompt: in working hours it is still silent" 2026-12-16T12:00
expect "repeat=prompt keeps no state, so an unwritable state folder cannot silence it" test ! -e "$H/time-hook.state"
MSGFILE=

# ---------------------------------------------------------------- timing: whole process, 50 ms
avg_ms() { # avg_ms <prep command or :> <env assignments...>; runs RUNS times, prints average ms
  local prep=$1 t i; shift
  TIMEFORMAT=%3R
  t=$( { time for ((i = 0; i < RUNS; i++)); do $prep; env "$@" "$SHELL_UNDER_TEST" "$HOOK" >/dev/null 2>&1; done; } 2>&1 )
  t=${t/./}; t=$((10#$t))
  echo $((t / RUNS))
}
new_home profile-nl-employee.conf
m_hours=$(avg_ms : DNA_HOME="$H" DNA_HOOK_NOW=2026-12-16T12:00 DNA_TIME_MESSAGES="$SHIPPED")
reset() { : >"$H/time-hook.state"; }
m_msg=$(avg_ms reset DNA_HOME="$H" DNA_HOOK_NOW=2026-12-16T22:00 DNA_TIME_MESSAGES="$SHIPPED")
run 2026-12-16T22:00
m_rep=$(avg_ms : DNA_HOME="$H" DNA_HOOK_NOW=2026-12-16T22:30 DNA_TIME_MESSAGES="$SHIPPED")
m_real=$(avg_ms : DNA_HOME="$H" DNA_TIME_MESSAGES="$SHIPPED")
printf 'timing (avg of %s runs, whole process): in hours %s ms, message %s ms, repeat %s ms, real clock %s ms\n' "$RUNS" "$m_hours" "$m_msg" "$m_rep" "$m_real"
for pair in "in hours:$m_hours" "message:$m_msg" "repeat:$m_rep" "real clock:$m_real"; do
  if [ "${pair#*:}" -lt "$MAX_MS" ]; then ok; else bad "timing: ${pair%%:*} averages ${pair#*:} ms, limit $MAX_MS ms"; fi
done

# ---------------------------------------------------------------- no network, no jq, no python in the hook
expect "hook has no network call and no jq, python or node" bash -c '! grep -vE "^\s*#" "$1" | grep -qE "\b(curl|wget|nc|ncat|ssh|python3?|jq|node|claude)\b|/dev/tcp"' _ "$HOOK"

printf '%s passed, %s failed\n' "$PASS" "$FAIL"
[ "$FAIL" = 0 ]
