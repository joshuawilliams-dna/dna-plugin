---
name: dna-profile
description: Set up the engineer's DNA profile (country, contract type, usual hours) for the DNA after-hours note. Run once with /dna:dna-profile.
disable-model-invocation: true
---

# DNA profile

Fill the engineer's DNA profile once, from their own row in the Notion Team Overview, confirm it with them, and save it on this machine. The DNA time hook (`scripts/time-hook.sh`) reads it to pick the right message outside working hours. Be brief: a few lines per step, no preamble.

The profile file is `${DNA_HOME:-$HOME/.dna}/profile.conf`. It never leaves this machine: this skill writes nothing to Notion and sends nothing to DNA.

## Rules

1. **Own row only.** Read the engineer's own Team Overview row and nothing else. Never list, browse, fetch or name other people's rows, and do not repeat the names that search results show. Of the row use only `Country` and `Role`. Never repeat the email, phone, age or any other field.
2. **No Notion SQL.** Do not call `notion-query-data-sources` and do not run SQL: the workspace's query allowance is shared and runs out. Use `notion-get-self`, `notion-search` and `notion-fetch` only.
3. **Read-only.** Never create, edit or comment on Notion pages.
4. **The engineer confirms before anything is saved.** Notion can be out of date. Show what you found, let them correct it, save only after a clear yes.
5. **Do not store the email.** The file holds country, contract, hours and days only.

## Steps

1. **Existing profile.** If `${DNA_HOME:-$HOME/.dna}/profile.conf` exists, show its values and ask whether to redo it. If not, go on.
2. **Look up the row** (skip to step 3 when no Notion tools are available, and say so). Search results never carry the Email field, and a search always returns some rows even when nobody matches, so match on the row title and verify the email on the one page you open:
   1. Call `notion-get-self` for the engineer's Notion name and email.
   2. Call `notion-search` with the engineer's name as `query`, `data_source_url` set to `collection://e9f9d993-df3f-4676-87ee-16f67e04ec95` (Team Overview), `page_size` 5 and `max_highlight_length` 0.
   3. Pick the one result whose title is exactly the engineer's name. Never fetch, open, list or mention any other result. If no title matches, or two do, go to step 3 and ask.
   4. `notion-fetch` that one page. Continue only when its `Email` equals the engineer's email (ignore case); otherwise drop the row, say no matching row was found, and go to step 3. Read `Country` (one value) and `Role` (a list) and nothing else.
3. **Propose, then ask.** Ask in one message:
   - **Contract type**: `contractor` when `Role` contains "Contractor", else `employee`. Ask them to confirm: employee (including hired through Remote.com), or contractor, freelancer or ZZP'er.
   - **Country**: the row's `Country` value as written in Notion, or ask.
   - **Usual hours**: default `09:00-18:00`, Monday to Friday. Ask for their own hours and working days if different.
4. **Confirm.** Show the four values (country, contract type, hours, days) and ask: "Save this on this machine?" Save only after a clear yes. If they change something, show it again.
5. **Save.** Check the values first: contract is `employee` or `contractor`; hours are 24-hour `HH:MM` with start before end; days are ISO weekday numbers 1 (Monday) to 7, comma separated; country is letters, spaces, hyphens and apostrophes only. Then write the file with Bash, owner-only:

   ```bash
   dir="${DNA_HOME:-$HOME/.dna}"; umask 077; mkdir -p -m 700 "$dir"
   printf 'country=%s\ncontract=%s\nhours_start=%s\nhours_end=%s\ndays=%s\nconfirmed=%s\n' \
     "<country>" "<employee|contractor>" "<HH:MM>" "<HH:MM>" "<1,2,3,4,5>" "$(date +%F)" > "$dir/profile.conf"
   ```

6. **Tell the engineer**, in a few lines: what was saved and where; that it stays on this machine; that outside their usual hours the plugin shows one short DNA note per evening or weekend; that adding the line `time_hook=off` to the file turns the note off, and deleting the file resets everything.
