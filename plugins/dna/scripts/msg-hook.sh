#!/usr/bin/env bash
# DNA plugin: SessionStart and UserPromptSubmit hook for manager messages.
# Reads only the event name from the hook input (never stores or logs the prompt), asks
# msg-cache.sh render what to say, and prints that JSON. It works from local files only:
# no network call, nothing to sign in to, well under a second. Any problem means no output and
# exit 0, so it can never block a prompt. Errors go to hook.log in the plugin data folder.

set -u

SELF_DIR=$(cd "${BASH_SOURCE[0]%/*}" && pwd)

command -v jq >/dev/null 2>&1 || exit 0
[ -n "${CLAUDE_PLUGIN_DATA:-}" ] || exit 0

event=$(cat | jq -r '.hook_event_name // empty' 2>/dev/null) || exit 0
case "$event" in
  SessionStart | UserPromptSubmit) ;;
  *) exit 0 ;;
esac

log=$CLAUDE_PLUGIN_DATA/hook.log
mkdir -p "$CLAUDE_PLUGIN_DATA" 2>/dev/null
[ -f "$log" ] && [ "$(wc -c <"$log" 2>/dev/null || echo 0)" -gt 100000 ] && : >"$log"
bash "$SELF_DIR/msg-cache.sh" render "$event" 2>>"$log" || true
exit 0
