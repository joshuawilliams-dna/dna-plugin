#!/usr/bin/env bash
# DNA plugin: SessionStart check that a Notion connector is present.
# When Notion is connected, emits one line of additionalContext telling the agent
# to invoke the dna-company-knowledge skill for DNA questions (a second trigger
# next to the skill description). Otherwise prints SessionStart JSON whose
# additionalContext tells the agent to say so, and never to guess company policy.
# When Notion is missing it offers the one-command add of Notion's hosted MCP server
# instead of bundling that server in the plugin: a bundled server shows up beside the
# claude.ai Notion connector (a second entry plus a sign-in warning every session).
# Holds no credentials and makes no network call of its own; it only reads what
# `claude mcp list` reports about the engineer's own connectors.

set -u

emit() {
  # $1 = message for the agent. JSON-escape backslashes and double quotes.
  local msg=${1//\\/\\\\}
  msg=${msg//\"/\\\"}
  printf '{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"%s"}}\n' "$msg"
}

status=unknown
# Test seam for scripts/trigger-suite.sh: an eval sandbox has no Notion connector to
# detect, so the suite sets EVAL_DNA_NOTION_STATUS to the state it wants to test.
# Engineers never set it; any other value is ignored.
case "${EVAL_DNA_NOTION_STATUS:-}" in
  ok|missing|needs_auth|failed) status=$EVAL_DNA_NOTION_STATUS ;;
esac
if [ "$status" = unknown ] && command -v claude >/dev/null 2>&1; then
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
    emit "DNA plugin: the engineer works at DNA.inc. Before advising on their own work situation (manager, client, contract, hours, leave, pay, security), invoke skill dna:dna-company-knowledge. Not for code."
    ;;
  missing)
    emit "DNA plugin: Notion is not connected. On a work or policy question, offer to add it: claude mcp add --transport http --scope user notion https://mcp.notion.com/mcp (run only on a yes), then sign in via /mcp. No advice from memory."
    ;;
  needs_auth)
    emit "DNA plugin: Notion needs sign-in, so DNA's rules can't be read. On work or policy questions say so, point to people@dna.inc or their manager, no advice from memory. Sign in via /mcp."
    ;;
  failed)
    emit "DNA plugin: the Notion connection is down, so DNA's rules can't be read. On work or policy questions say so, point to people@dna.inc or their manager, no advice from memory. Try /mcp, restart."
    ;;
  *)
    emit "DNA plugin: Notion could not be checked. If search and fetch tools are missing, say it is not connected. On work or policy questions point to people@dna.inc or their manager, no advice from memory."
    ;;
esac
exit 0
