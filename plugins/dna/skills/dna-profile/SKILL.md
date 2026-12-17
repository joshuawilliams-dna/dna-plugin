---
name: dna-profile
description: Set up the engineer's DNA profile (country, contract type, usual hours) for the DNA after-hours note. Run once with /dna:dna-profile.
disable-model-invocation: true
---

# DNA profile

Fill the engineer's DNA profile once, from their own row in the Notion Team Overview, confirm it with them, and save it on this machine. The DNA time hook (`scripts/time-hook.sh`) reads it to pick the right message outside working hours. Be brief: a few lines per step, no preamble.

The profile file is `${DNA_HOME:-$HOME/.dna}/profile.conf`. It never leaves this machine: this skill writes nothing to Notion and sends nothing to DNA.

## Rules

1. **Own row only.** Read the engineer's own Team Overview row and nothing else. Never list, browse, fetch or name other people's rows. Of the row use only `Country` and `Role`. Never repeat the email, phone, age or any other field.
2. **Rows mode, never SQL.** Call `notion-query-data-sources` only with `mode: "rows"`, the one Email filter below and `limit` 1. Never `mode: "sql"` (the workspace's SQL allowance is shared and runs out), never a query without that filter, never a second filter. Use `notion-get-self` for the engineer's email.
3. **Read-only.** Never create, edit or comment on Notion pages.
4. **The engineer confirms before anything is saved.** Notion can be out of date. Show what you found, let them correct it, save only after a clear yes.
5. **Do not store the email.** The file holds country, contract, hours and days only.

## Steps

1. **Existing profile.** If `${DNA_HOME:-$HOME/.dna}/profile.conf` exists, show its values and ask whether to redo it. If not, go on.
2. **Look up the row** (skip to step 3 when no Notion tools are available, and say so):
   1. Call `notion-get-self` for the engineer's Notion email. If it returns none, ask the engineer for their DNA email address, once.
   2. Call `notion-query-data-sources` with exactly this `data` (rows mode: no SQL allowance used, and it returns only the row whose Email matches):

      ```json
      {"mode": "rows", "data_source_url": "collection://e9f9d993-df3f-4676-87ee-16f67e04ec95",
       "filter": {"type": "group", "operator": "and", "filters": [
         {"type": "property", "property": "Email", "propertyType": "email",
          "operator": "string_is", "value": {"type": "exact", "value": "<the engineer's email>"}}]},
       "filter_properties": ["Country", "Role", "Email"], "limit": 1}
      ```

   3. No row: retry once with the email in lower case. Still none: the engineer is not in Team Overview yet (People keeps it). Say so in one line and go to step 3.
   4. One row: read `Country` (one value) and `Role` (a list) from it and nothing else.
3. **Propose, then ask.** Ask in one message. With a row, propose from it; without one, ask all three:
   - **Contract type**, one of: employee; employee hired through Remote.com; contractor, freelancer or ZZP'er. With a row, propose `contractor` when `Role` contains "Contractor", else employee; Notion does not say who was hired through Remote.com, so always ask.
   - **Country**: the row's `Country` value as written in Notion, or ask.
   - **Usual hours**: default `09:00-18:00`, Monday to Friday. Ask for their own hours and working days if different.
4. **Confirm.** Show the four values (country, contract type, hours, days) and ask: "Save this on this machine?" Save only after a clear yes. If they change something, show it again.
5. **Save.** Check the values first: contract is `employee`, `remote` (employee hired through Remote.com) or `contractor`; hours are 24-hour `HH:MM` with start before end; days are ISO weekday numbers 1 (Monday) to 7, comma separated; country is letters, spaces, hyphens and apostrophes only. Then write the file with Bash, owner-only:

   ```bash
   dir="${DNA_HOME:-$HOME/.dna}"; umask 077; mkdir -p -m 700 "$dir"
   printf 'country=%s\ncontract=%s\nhours_start=%s\nhours_end=%s\ndays=%s\nconfirmed=%s\n' \
     "<country>" "<employee|remote|contractor>" "<HH:MM>" "<HH:MM>" "<1,2,3,4,5>" "$(date +%F)" > "$dir/profile.conf"
   ```

6. **Tell the engineer**, in a few lines: what was saved and where; that it stays on this machine; that outside their usual hours the plugin shows one short DNA note per evening or weekend (for a Remote.com hire it also points to the Remote.com page); that adding the line `time_hook=off` to the file turns the note off, and deleting the file resets everything.
