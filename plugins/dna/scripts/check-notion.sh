#!/usr/bin/env bash
# DNA plugin: SessionStart check that a Notion connector is present.
# When Notion is connected, emits one line of additionalContext telling the agent
# to invoke the dna-company-knowledge skill for DNA questions (a second trigger
# next to the skill description). Otherwise prints SessionStart JSON whose
# additionalContext tells the agent to say so, and never to guess company policy.
# Holds no credentials and makes no network call of its own; it only reads what
# `claude mcp list` reports about the engineer's own connectors.

set -u

emit() {
  # $1 = message for the agent. JSON-escape backslashes and double quotes.
  local msg=${1//\\/\\\\}
  msg=${msg//\"/\\\"}
  printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$msg"
}

CONNECT_HELP="To connect it: claude.ai > Settings > Connectors > Notion, sign in with your DNA account, then restart the session."

status=unknown
if command -v claude >/dev/null 2>&1; then
  out=$(claude mcp list 2>/dev/null) || out=""
  if [ -n "$out" ]; then
    # Server lines look like "<name>: <target> - <status>". Match a server whose
    # name contains "notion" (not Notion Calendar).
    line=$(printf '%s\n' "$out" \
      | grep -iE '^([^:]*notion[^:]*|plugin:[^:]*notion[^:]*(:[^:]*)?):' \
      | grep -vi 'calendar' | head -n 1)
    if [ -z "$line" ]; then
      status=missing
    elif printf '%s' "$line" | grep -qi 'connected' && ! printf '%s' "$line" | grep -qi 'failed'; then
      status=ok
    elif printf '%s' "$line" | grep -qi 'authentication'; then
      status=needs_auth
    else
      status=failed
    fi
  fi
fi

case "$status" in
  ok)
    emit "DNA plugin: for any question about DNA policy, internal tools, security, expenses or offsites, invoke skill dna:dna-company-knowledge before answering."
    ;;
  missing)
    emit "DNA plugin: no Notion connector is configured in this session, so the dna-company-knowledge skill cannot read the People HUB. If the engineer asks a company policy question (vacation, leave, offsites, handbook), tell them Notion is not connected and do not answer from memory or guess. ${CONNECT_HELP}"
    ;;
  needs_auth)
    emit "DNA plugin: the Notion connector is configured but needs sign-in, so the dna-company-knowledge skill cannot read the People HUB yet. If the engineer asks a company policy question, tell them Notion needs sign-in and do not answer from memory or guess. Sign in with the DNA account via /mcp or claude.ai > Settings > Connectors > Notion."
    ;;
  failed)
    emit "DNA plugin: the Notion connector is configured but is not connected right now. If the engineer asks a company policy question, tell them the Notion connection is down and do not answer from memory or guess. Try /mcp to reconnect, then restart the session."
    ;;
  *)
    emit "DNA plugin: could not check the Notion connector from here. Before answering a company policy question with the dna-company-knowledge skill, confirm that Notion search and fetch tools are available in this session. If they are not, tell the engineer Notion is not connected and do not answer from memory or guess. ${CONNECT_HELP}"
    ;;
esac
exit 0
