---
name: ack
description: "Acknowledge DNA company notices on this machine. Only the engineer can start it, by typing /dna:ack <id> or /dna:ack all; the model cannot. It stops the repeat of those notices. It does not write to Notion."
disable-model-invocation: true
argument-hint: "<id|all>"
allowed-tools: Bash(bash "${CLAUDE_PLUGIN_ROOT}/scripts/msg-cache.sh" *)
---

# Acknowledge DNA notices

The engineer typed: `$ARGUMENTS`

An acknowledgement means "I have seen this", not "I agree". It is stored on this machine only (version 1 writes nothing to Notion) and stops that notice from repeating.

1. If the text above is empty, run `bash "${CLAUDE_PLUGIN_ROOT}/scripts/msg-cache.sh" --data "${CLAUDE_PLUGIN_DATA}" list`, show what it prints, and tell the engineer to run `/dna:ack <id>` or `/dna:ack all`. Stop.
2. If the text is `all`, or one word of 4 to 64 letters, digits, dashes or underscores (the id shown with the notice), run this with that word in single quotes and nothing else added:

   `bash "${CLAUDE_PLUGIN_ROOT}/scripts/msg-cache.sh" --data "${CLAUDE_PLUGIN_DATA}" ack '<word>'`

3. Anything else (spaces, quotes, symbols, more than one word): do not run anything. Say the id was not understood and ask for the id shown with the notice, or `all`.
4. Report the command's one-line answer. Do not read out the notices and do not acknowledge any notice the engineer did not name.
