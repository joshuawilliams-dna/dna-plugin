---
name: ack
description: "Acknowledge DNA company notices on this machine. Only the engineer can start it, by typing /dna:ack <id> or /dna:ack all; the model cannot. It stops the repeat of those notices. It does not write to Notion."
disable-model-invocation: true
argument-hint: "<id|all>"
allowed-tools: Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/msg-cache.sh" *) mcp__claude_ai_Notion__notion-create-pages
---

# Acknowledge DNA notices

The engineer typed: `$ARGUMENTS`

An acknowledgement means "I have seen this", not "I agree". It is stored on this machine first, which stops the notice repeating here. Then one row is written to the DNA Message Acks database in Notion, with your own Notion sign-in, so managers can see who has acknowledged. Nothing else is written to Notion.

1. If the text above is empty, run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/msg-cache.sh" --data "${CLAUDE_PLUGIN_DATA}" list`, show what it prints, and tell the engineer to run `/dna:ack <id>` or `/dna:ack all`. Stop.
2. If the text is `all`, or one word of 1 to 64 letters, digits, dashes or underscores (the id shown with the notice, for example `DNA-MSG-1`, or just its number), run this with that word in single quotes and nothing else added:

   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/msg-cache.sh" --data "${CLAUDE_PLUGIN_DATA}" ack '<word>'`

3. Anything else (spaces, quotes, symbols, more than one word): do not run anything. Say the id was not understood and ask for the id shown with the notice, or `all`.
4. If the command's answer lists lines starting with `ROW`, record them in Notion with **one** `notion-create-pages` call, automatically: the engineer already asked for this by typing `/dna:ack`, and the call is pre-approved for this skill, so do not ask for confirmation. `/dna:ack all` makes the same single call with one page per `ROW` line. Use the parent data source id the answer names, one page per `ROW` line, with exactly these properties and nothing else: `"Ack"` is `<handle> ack`, `"Message"` is a list holding the page address from the line, `"Message ID"` is the handle. Take the values only from the `ROW` lines. Do not fetch the database first, add no page content, and do not read or quote any notice text.
   - If the call succeeds, run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/msg-cache.sh" --data "${CLAUDE_PLUGIN_DATA}" synced <the page ids from the ROW lines>` and say the acknowledgement is recorded in Notion.
   - If the write fails, is declined or Notion is not connected, do not retry and do not undo anything. Say in one line: acknowledged on this machine, recording it in Notion failed (the short reason), and `/dna:ack <id>` again retries the Notion row.
5. Report the command's one-line answer. Do not read out the notices and do not acknowledge any notice the engineer did not name.
