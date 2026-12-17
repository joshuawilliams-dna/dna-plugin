#!/usr/bin/env bash
# DNA plugin: UserPromptSubmit hook. Shows one short DNA message when the engineer
# works outside their usual hours, once per after-hours stretch (or on every prompt when
# the message file says repeat=prompt). In working hours it prints nothing.
#
# Bash only, no network, no jq or python. One `date` call per run, everything else is
# bash builtins, so it stays far under 50 ms. It never fails a prompt: every problem
# ends in a silent exit 0.
#
# Reads (local files only):
#   $DNA_HOME/profile.conf     country, contract (employee, remote, contractor), hours;
#                              written by /dna:dna-profile
#   messages/time-hook.conf    the message text; DNA edits this file
# Writes:
#   $DNA_HOME/time-hook.state  which after-hours stretch was already announced
#
# Profile and message files are parsed line by line, never sourced or evaluated.
#
# Test overrides: DNA_HOME (default ~/.dna), DNA_HOOK_NOW (local time, YYYY-MM-DDTHH:MM),
# DNA_TIME_MESSAGES (path of the message file).

set -u
umask 077

[ -n "${DNA_HOME:-}" ] || [ -n "${HOME:-}" ] || exit 0
DNA_HOME=${DNA_HOME:-$HOME/.dna}
ROOT=${CLAUDE_PLUGIN_ROOT:-${BASH_SOURCE[0]%/*}/..}
MESSAGES=${DNA_TIME_MESSAGES:-$ROOT/messages/time-hook.conf}
PROFILE=$DNA_HOME/profile.conf
STATE=$DNA_HOME/time-hook.state

[ -r "$MESSAGES" ] || exit 0

# --- profile -----------------------------------------------------------------------
contract=unknown country='' p_start='' p_end='' p_days='' off=''
if [ -r "$PROFILE" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%$'\r'}
    case $line in
      contract=*) contract=${line#contract=} ;;
      country=*) country=${line#country=} ;;
      hours_start=*) p_start=${line#hours_start=} ;;
      hours_end=*) p_end=${line#hours_end=} ;;
      days=*) p_days=${line#days=} ;;
      time_hook=*) off=${line#time_hook=} ;;
    esac
  done <"$PROFILE"
fi
[ "$off" = off ] && exit 0
case $contract in employee | remote | contractor) ;; *) contract=unknown ;; esac
country=${country//[^A-Za-z .\'-]/}

# --- messages ----------------------------------------------------------------------
d_start='' d_end='' d_days='' d_repeat='' s_system='' s_context='' s_append='' g_system='' g_context='' g_append=''
f_s_system='' f_s_context='' f_g_system='' f_g_context=''
section=''
while IFS= read -r line || [ -n "$line" ]; do
  line=${line%$'\r'}
  case $line in
    '' | '#'*) continue ;;
    '['*']') section=${line#\[}; section=${section%\]}; continue ;;
    *=*) ;;
    *) continue ;;
  esac
  key=${line%%=*}
  val=${line#*=}
  if [ "$section" = defaults ]; then
    case $key in start) d_start=$val ;; end) d_end=$val ;; days) d_days=$val ;; repeat) d_repeat=$val ;; esac
  elif [ -n "$country" ] && [ "$section" = "$contract:$country" ]; then
    case $key in system) s_system=$val ;; context) s_context=$val ;; system_append) s_append=$val ;; esac
  elif [ "$section" = "$contract" ]; then
    case $key in system) g_system=$val ;; context) g_context=$val ;; system_append) g_append=$val ;; esac
  elif [ "$contract" = remote ] && [ -n "$country" ] && [ "$section" = "employee:$country" ]; then
    case $key in system) f_s_system=$val ;; context) f_s_context=$val ;; esac
  elif [ "$contract" = remote ] && [ "$section" = employee ]; then
    case $key in system) f_g_system=$val ;; context) f_g_context=$val ;; esac
  fi
done <"$MESSAGES"
# A Remote.com hire gets the employee text for any key its own sections lack.
system=${s_system:-${g_system:-${f_s_system:-$f_g_system}}}
context=${s_context:-${g_context:-${f_s_context:-$f_g_context}}}
[ -n "$system" ] || exit 0
append=${s_append:-$g_append}
[ -z "$append" ] || system="$system $append"

# --- hours: profile, then message-file defaults, then built-in ---------------------
time_re='^([01][0-9]|2[0-3]):([0-5][0-9])$'
days_re='^[1-7](,[1-7])*$'
start=${p_start:-$d_start}; start=${start:-09:00}
end=${p_end:-$d_end};       end=${end:-18:00}
days=${p_days:-$d_days};    days=${days:-1,2,3,4,5}
[[ $start =~ $time_re ]] || start=09:00
[[ $end =~ $time_re ]] || end=18:00
[[ $days =~ $days_re ]] || days=1,2,3,4,5
smin=$((10#${start%:*} * 60 + 10#${start#*:}))
emin=$((10#${end%:*} * 60 + 10#${end#*:}))
if [ "$smin" -ge "$emin" ]; then
  start=09:00 end=18:00 smin=540 emin=1080
fi
dayset=",$days,"

# --- now: one date call, then pure arithmetic --------------------------------------
now=${DNA_HOOK_NOW:-}
[ -n "$now" ] || now=$(date +%Y-%m-%dT%H:%M 2>/dev/null) || exit 0
dt_re='^([0-9]{4})-([0-9]{2})-([0-9]{2})[T ]([0-9]{2}):([0-9]{2})'
[[ $now =~ $dt_re ]] || exit 0
y=$((10#${BASH_REMATCH[1]})) mo=$((10#${BASH_REMATCH[2]})) d=$((10#${BASH_REMATCH[3]}))
hh=$((10#${BASH_REMATCH[4]})) mm=$((10#${BASH_REMATCH[5]}))
[ "$mo" -ge 1 ] && [ "$mo" -le 12 ] && [ "$d" -ge 1 ] && [ "$d" -le 31 ] || exit 0
[ "$hh" -le 23 ] && [ "$mm" -le 59 ] || exit 0
mins=$((hh * 60 + mm))

# Days since 1970-01-01 (proleptic Gregorian), then ISO weekday (1 = Monday).
yy=$((mo <= 2 ? y - 1 : y))
era=$((yy / 400))
yoe=$((yy - era * 400))
mp=$(((mo + 9) % 12))
doy=$(((153 * mp + 2) / 5 + d - 1))
doe=$((yoe * 365 + yoe / 4 - yoe / 100 + doy))
today=$((era * 146097 + doe - 719468))
wd=$((((today + 3) % 7 + 7) % 7 + 1))

# --- in hours: silent --------------------------------------------------------------
workday=0
case $dayset in *",$wd,"*) workday=1 ;; esac
if [ "$workday" = 1 ] && [ "$mins" -ge "$smin" ] && [ "$mins" -lt "$emin" ]; then
  exit 0
fi

# --- which after-hours stretch: it starts when the last working period ended -------
if [ "$workday" = 1 ] && [ "$mins" -ge "$emin" ]; then
  stretch=$today
else
  stretch=''
  k=1
  while [ "$k" -le 7 ]; do
    pwd_=$((((wd - 1 - k) % 7 + 7) % 7 + 1))
    case $dayset in *",$pwd_,"*) stretch=$((today - k)); break ;; esac
    k=$((k + 1))
  done
  [ -n "$stretch" ] || exit 0
fi

last=''
if [ -r "$STATE" ]; then
  while IFS= read -r line || [ -n "$line" ]; do
    case $line in stretch=*) last=${line#stretch=} ;; esac
  done <"$STATE"
fi
# repeat=stretch (default): one message per after-hours stretch. repeat=prompt: the message
# shows on every prompt while it is after hours, and no state is kept.
if [ "$d_repeat" != prompt ]; then
  [ "$last" = "$stretch" ] && exit 0

  # Record before printing. If the state cannot be written the message would repeat on
  # every prompt, so stay silent instead.
  [ -d "$DNA_HOME" ] || mkdir -p -m 700 "$DNA_HOME" 2>/dev/null || exit 0
  printf 'stretch=%s\nshown=%s\n' "$stretch" "$now" >"$STATE" 2>/dev/null || exit 0
fi

# --- print -------------------------------------------------------------------------
# fill: placeholders in, JSON string content out, result in $filled (no subshell).
fill() {
  filled=$1
  filled=${filled//'{start}'/$start}
  filled=${filled//'{end}'/$end}
  filled=${filled//'{country}'/$country}
  filled=${filled:0:${2:-100000}}
  filled=${filled//\\/\\\\}
  filled=${filled//\"/\\\"}
  filled=${filled//$'\t'/ }
}
fill "$system"
out_system=$filled
fill "$context" 250
printf '{"systemMessage":"%s","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"%s"}}\n' \
  "$out_system" "$filled"
exit 0
