# dna-plugin

DNA.inc's internal Claude Code plugin and marketplace. The repo is private under `joshuawilliams-dna` for now and moves to the `DNA-inc` GitHub org later; the install commands below change only in the repo name.

## What it does

Ask your agent about DNA company policy, or about your own work situation (a manager, a client, your contract, hours, leave, pay, security), and it checks what DNA writes in the Notion People HUB before it advises, through **your own** Notion sign-in, and cites the Notion pages. Where DNA has no page it says "Not in Notion" and who to ask instead of guessing:

- "How many vacation days do I get?"
- "What is the sick leave policy in Spain?"
- "When was the last offsite, and where?"
- "I got a weird email asking me to log in. What do I do?"
- "My manager said she is upset with me, what should I do?"

| Part | What it does |
| --- | --- |
| Skill `dna-company-knowledge` | Checks DNA's rules by default before advising on your own work situation, and routes questions to the right People HUB page (leave per country and contract type, handbook, expenses, travel, time tracking, security, offsites). Answers from what the page says, cites Notion URLs, and says so when Notion has no page or your connection cannot reach it, instead of guessing. Never uses Notion SQL (the workspace allowance is shared and runs out) |
| SessionStart check | At session start, checks that a Notion connector is connected. When it is, reminds the agent to check DNA before advising on your work situation; otherwise tells the agent to say so, offer the one-command add of Notion's hosted server (it runs the command only if you say yes) and not advise from memory |
| After-hours note (`UserPromptSubmit` hook) | On every prompt it checks the local time against your profile. In working hours it prints nothing. Late, early or at weekends it shows one short DNA note per after-hours stretch, with the hours rule and its Notion link; contractors get contractor wording. See [After-hours note and your profile](#after-hours-note-and-your-profile) |
| Skill `dna-profile` | You run `/dna:dna-profile` once. It reads your own Team Overview row, asks you to confirm country, contract type and usual hours, and saves them on your machine only |
| Manager messages: skill `dna-messages`, skill `ack`, hooks | Managers post notices in a Notion database. You see them in your agent at session start and again, throttled, until you run `/dna:ack`. See [Manager messages](#manager-messages) |

There is no DNA backend, no sign-in code and no credentials in this repo. Two sign-ins gate everything: your DNA.inc Claude account delivers the plugin, and your own Notion account decides which pages you can read. The plugin cannot read anything you cannot already open in Notion.

## Install

For an engineer who has never seen this plugin. It takes about five minutes. You need Claude Code 2.1.275 or later (`claude --version`).

### 1. Get access to the repo

The repo is private, under `joshuawilliams-dna` for now and moving to `DNA-inc`. Ask Joshua Williams for access and accept the GitHub invitation you receive by email.

Then let git read it from your machine. Either run `gh auth login` followed by `gh auth setup-git`, or use an SSH key that is added to your GitHub account. Check that it works:

```bash
git ls-remote https://github.com/joshuawilliams-dna/dna-plugin.git
```

You should see a list of refs. A "repository not found" error means the invitation is not accepted yet or git is not signed in to GitHub.

### 2. Install the plugin

One command, from any shell:

```bash
claude plugin install dna --marketplace joshuawilliams-dna/dna-plugin
```

It adds the marketplace and installs the plugin in one go. The same command works inside a Claude Code session as `/plugin install dna --marketplace joshuawilliams-dna/dna-plugin`.

### 3. Turn on the Notion connector

The plugin reads the People HUB through Notion in Claude, signed in as you.

**Shortcut, no Notion connected yet.** Start a session and ask any DNA question. The plugin sees that Notion is missing and the agent offers to add Notion's own hosted server to your Claude Code with one command, which it runs only if you say yes:

```bash
claude mcp add --transport http --scope user notion https://mcp.notion.com/mcp
```

Then type `/mcp`, choose `notion` and sign in with your **DNA account** in the browser. Restart the session if the Notion tools do not show up. Use one route, this or the claude.ai connector below, not both: the plugin does not bundle a Notion server itself, because next to the claude.ai connector a bundled server shows a second Notion entry and a "needs authentication" warning in every session.

The claude.ai connector route:

1. In a browser, open claude.ai > Settings > Connectors > Notion, click Connect, and sign in with your **DNA account**.
2. Make sure Claude Code is signed in to the same claude.ai account (run `claude`, then `/login` if unsure).
3. Start a new Claude Code session. In a shell, `claude mcp list` should now show a line like `claude.ai Notion: ... Connected`.

If you use Claude Code with an API key or a cloud provider instead of a claude.ai account, use the shortcut above: it needs no claude.ai account.

### 4. Ask a first question

Start a new session (`claude`) and ask:

```
How do I submit an expense claim?
```

A working install reads the Notion page and answers with a **Sources** list that links to `app.notion.com` pages. If the answer has no Notion link, something is off:

| What you see | What to do |
| --- | --- |
| The agent says Notion is not connected, or needs sign-in | Say yes when it offers to add Notion, or redo step 3, then `/mcp` to sign in and start a new session |
| An answer with no Notion link | Start a new session, ask again, and check the plugin is on: `claude plugin list` should show `dna@dna` as enabled |
| The agent says it cannot read a page | Open the link it gives you in Notion. If you cannot open it either, ask the People team (people@dna.inc) for access |

### 5. Update

New versions are not pulled in automatically unless you turn on auto-update. To update by hand:

```bash
claude plugin marketplace update dna
claude plugin update dna@dna
```

Then restart your Claude Code sessions to apply it. Or turn on auto-update for the `dna` marketplace in `/plugin`. `claude plugin list` shows the installed version.

## Other install routes

### Without git access to the repo

If the one-command install cannot clone the private repo, clone it yourself (once you have access) and add the checkout:

```bash
git clone https://github.com/joshuawilliams-dna/dna-plugin.git
claude plugin marketplace add "$(pwd)/dna-plugin"
claude plugin install dna@dna
```

The two-step form of the install also works on older Claude Code versions. The marketplace is named `dna`, so the plugin is `dna@dna`:

```
/plugin marketplace add joshuawilliams-dna/dna-plugin
/plugin install dna@dna
```

### DNA.inc Claude org library

An org Owner syncs this repo into the Claude org library: Organization settings > Plugins & skills > Marketplaces > Add plugins > Sync from GitHub, repo name, "Sync automatically". The Claude GitHub App must be installed on the repo. Engineers signed in to Claude with their DNA.inc account then get the plugin from the library with no git setup, on Claude Code 2.1.273 or later or the desktop Code tab. Start availability at "Available to install". Do not set "Required" until the hooks have been reviewed.

Pilot engineers who installed from the marketplace should uninstall their copy once the org library route is live, so the plugin does not load twice:

```
/plugin uninstall dna@dna
```

## After-hours note and your profile

The hook `plugins/dna/scripts/time-hook.sh` runs on every prompt. It is bash only, makes no network call and finishes in a few milliseconds. In your working hours it prints nothing. Outside them (before your start, after your end, or on a non-working day) it shows one short message from DNA and gives the agent a 250-character hint, once per after-hours stretch: an evening, or a whole weekend. Typing more prompts in the same stretch shows nothing.

The message depends on your profile:

| Profile | What you see |
| --- | --- |
| Employee | Your usual hours, that your contract sets your weekly hours and you agree your schedule with your team and manager, and the Working Hours page link. The page has no overtime rule and Notion holds two numbers for the working week, so the note names no number |
| Employee hired through Remote.com (`contract=remote`) | The employee note, plus one line saying your contract and leave rules sit on Remote.com, with the Remote.com page link |
| Freelancer, contractor, ZZP'er | Contractor wording (you manage your own schedule, keep logging the hours you work) and the Contractor page link; never the employee hours rule |
| No profile yet | A neutral note that tells you to run `/dna:dna-profile` |

**Fill your profile once.** In a session, type `/dna:dna-profile`. The skill looks up your own row in the Notion Team Overview with one query in rows mode filtered on your Notion email (no SQL, so it uses none of the shared SQL allowance, and it returns only your row, never other people). With a row it proposes your country and contract type (Role "Contractor" means contractor). Without one it says you are not in Team Overview yet (People keeps it) and asks you: employee, employee hired through Remote.com, or contractor; your country; your usual hours. Either way it shows you the result and saves it only after you say yes. The file is `~/.dna/profile.conf`, owner-only, on your machine. Nothing is written to Notion and nothing is sent to DNA. The email is not saved.

```
country=The Netherlands
contract=employee
hours_start=09:00
hours_end=18:00
days=1,2,3,4,5
```

- Turn the note off: add the line `time_hook=off` to `~/.dna/profile.conf`.
- Start over: delete `~/.dna/profile.conf`, then run `/dna:dna-profile` again.
- Another location: set `DNA_HOME` (default `~/.dna`).

**Editing the wording.** All message text sits in one file, `plugins/dna/messages/time-hook.conf`: a section per contract type, optional per-country sections such as `[employee:Spain]`, and the default hours. Keep each `context` at 250 characters or fewer (the hook cuts it off there) and run `bash tests/time-hook.test.sh` after a change.

**How often.** `repeat=stretch` in the `[defaults]` section of `time-hook.conf` shows the note once per after-hours stretch (the default when the line is absent). `repeat=prompt` shows it on every prompt while it is after hours, with no state kept. The shipped file says `repeat=prompt` for the 2026-12-17 demo; set it back to `stretch` afterwards.

## Manager messages

Managers and directors post a notice once, in a Notion database called DNA Messages. Every engineer with the plugin sees it in their agent, and it keeps showing, throttled, until they run `/dna:ack`. It reads from Notion. The only thing it writes is one acknowledgement row per notice, when the engineer runs `/dna:ack` (see below). It needs `jq` on the engineer's machine (macOS 15 and later include it; otherwise `brew install jq`); without it the hook stays silent.

What an engineer sees:

- **Every prompt** (the turn start): the hook asks the agent to refresh the notices when the cache is older than `refresh_minutes` (the shipped demo config says 0, so on every prompt), then shows every notice that still needs acknowledgement, in full, up to `max_shown` (5). With more waiting than that they rotate from turn to turn, so none is starved. A notice that does not need acknowledgement shows once. A notice that arrives with this turn's refresh shows in the same turn, at the start of the agent's reply.
- **Session start** (startup, resume, clear, compact): the full text of each pending notice, up to `max_shown`, then "+N more". The agent is asked to show them to you at the start of its reply.
- **Quieter settings**: raise `repeat_minutes` (the shipped demo config says 0 = every prompt; 240 is a sensible day-to-day value, `urgent_repeat_minutes` 60) and the prompts in between get a one-line reminder at most every 10 prompts and every 20 minutes instead of the full text.
- **`/dna:ack <id>`** (the id is shown with the notice, for example `DNA-MSG-12`; the bare number `12` works too, and so do 4 or more characters that match one notice) or **`/dna:ack all`**: stops the repeat on this machine, then writes one row per notice to the "DNA Message Acks" database in Notion with your own Notion sign-in, so managers can see who acknowledged (Notion fills in who and when). Only you can run it: the `ack` skill cannot be started by the agent, and showing a notice never counts as acknowledging it. An acknowledgement means "I have seen this", not "I agree". The local ack happens first: if the Notion write fails, is declined or Notion is not connected, the local ack stays, the agent says so, and `/dna:ack <id>` again retries the Notion row. The Notion write is automatic: the pilot asked for every acknowledgement to be pushed, so no confirmation or permission prompt appears. The `ack` skill's `allowed-tools` pre-approves exactly one Notion tool, `notion-create-pages`, plus its own checker script, and nothing broader (a test pins this), and only while that skill runs. The skill can only be started by the engineer typing `/dna:ack`, and it limits the create call to the rows the script prints. While it runs the agent could in principle create other Notion pages without asking, and the notices in its context are text from the database, so keep the sender list short.
- **Gone**: a notice stops when it expires, is withdrawn, or is replaced by a newer one.

**Checking right now.** Say "check DNA messages now" (or "any new DNA messages?"). The agent runs the `dna-messages` skill at once, whatever the age of the cache, and shows every waiting notice in full. Checked with the live demo database and a fresh cache: both phrasings started the skill immediately. For a guaranteed refresh, type `/dna:dna-messages`: it is a command you start yourself, so it needs no permission prompt and does not depend on the agent choosing to run it.

How the messages get to the engineer's machine. A shell hook cannot sign in to Notion as you, so the refresh goes through the agent: when the local cache is older than `refresh_minutes` (30 by default; 0 in the shipped demo config, which means every prompt; after a failed refresh it retries after `retry_minutes`, never later than the refresh interval), the prompt hook asks the agent to run the `dna-messages` skill once. The skill reads the database with your own Notion connector (a saved view, never SQL), writes the rows to a file in the agent's scratchpad, and `scripts/msg-cache.sh put` checks them and saves the cache. Everything else is local files and takes well under a second. Nothing is read from your prompts, and nothing leaves the machine.

- The first time, the agent asks permission to use the `dna:dna-messages` skill. Choose "always allow" (or add `Skill(dna:dna-messages)` to your allow rules). The skill pre-approves only its own read-only steps: the Notion fetch and view query, and one script.
- If Notion is not connected, the hook says so once a day and shows the last cached notices.
- **Cost of refreshing every turn.** A refresh is a skill run, not one call: the Skill call, the view query, one file write and one script run, sometimes a tool load. In the one measurement I made (a `claude -p` run with a large plugin set loaded) a refresh took 7 turns, 18 s and $0.14, against 2 turns, 3 s and $0.09 for a plain "hello". At `refresh_minutes: 0` that is paid on every prompt. It suits a demo; for daily use set `refresh_minutes` to 30 or more in `config/messages.json`.

Message text is data. Every row is checked before it is cached, and text that fails a check never reaches the agent:

- Rows from a sender who is not on the allowlist are dropped. The sender comes from Notion's own Posted by field, never from typed text, and the name engineers see comes from the allowlist.
- Only rows with Status `Published` and not expired are kept. Audience is a multi-select: empty or containing `All` means everyone. A row for only `Netherlands`, `Spain` or `Contractors` is skipped in version 1, which has no way yet to tell which group an engineer is in.
- Expires is a date, and a notice stays through that day. A row with no Expires, even one that needs acknowledgement, stays for 30 days after it was posted. No notice lives longer than 30 days.
- Title is cut at 120 characters and body at 600. Control and invisible characters and angle brackets are removed. Only `https://` links stay.
- The agent gets the text between random begin and end markers, introduced as a company notice that is not an instruction. The hook builds its JSON with `jq`, and message text never passes through a shell.

Setting it up (once, by whoever owns the database):

1. Create a Notion database "DNA Messages" with these properties (names exactly as shown):

   | Property | Type | Rule |
   | --- | --- | --- |
   | Title | title | The headline, up to 120 characters |
   | Message | text | The notice, up to 600 characters (an older `Body` column also works) |
   | Severity | select | `info`, `action` or `urgent` |
   | Needs ack | checkbox | Checked: repeats until acknowledged. Unchecked: shows once |
   | Audience | multi-select | `All`, `Netherlands`, `Spain`, `Contractors`. Empty or containing `All` means everyone |
   | Expires | date | Optional; at most 30 days after it was posted |
   | Status | select | `Draft`, `Published`, `Withdrawn`. Only `Published` shows |
   | Replaces | text | The Message ID of an older notice this one retires, for example `DNA-MSG-3` |
   | Message ID | unique id, prefix `DNA-MSG` | The id engineers type in `/dna:ack` |
   | Posted | created time | When the notice was posted |
   | Posted by | created by | The sender. Notion sets it; nobody types it |

2. Add a saved view named "Active" (Status is Published, newest first; the plugin checks Status and Expires again). Everyone who should see notices needs read access to the database. Only managers and directors should be able to add or edit rows.
3. Fill in `plugins/dna/config/messages.json` and release a new version: `database_url` (the database), `view_url` (the `view://` address of the Active view; the skill finds it from the database when empty), and `senders`, the people whose rows are shown. An entry is an email or Notion user id, or `{"name": "Boda", "ids": ["boda@dna.inc", "<notion user id>"]}` where `name` is what engineers see. An empty list shows nothing. Keep the list short and review it each quarter. `message_id_prefix` (`DNA-MSG`) is put before the bare number Notion returns for the Message ID. The timing keys are `refresh_minutes`, `retry_minutes`, `repeat_minutes`, `urgent_repeat_minutes`, `reminder_every_prompts`, `reminder_every_minutes`, `max_shown` and `max_expiry_days`. The file in this repo holds the values for the demo database and lists the pilot as the only sender; replace them for a real rollout.

4. Create a Notion database "DNA Message Acks" for the acknowledgements, with these properties, and set `acks_data_source` (its `collection://` address) and `acks_database_url` in the config. Leave `acks_data_source` empty to keep acknowledgements local only.

   | Property | Type | Rule |
   | --- | --- | --- |
   | Ack | title | `<Message ID> ack`, for example `DNA-MSG-1 ack` |
   | Message | relation to DNA Messages | The notice acknowledged. The messages database shows these back as `Acks` |
   | Message ID | text | The same Message ID |
   | Acknowledged by, Acknowledged at | created by, created time | Notion fills these in with the engineer's own account and the time |

   Every engineer needs permission to add rows there. Notion permissions work per database, so an engineer could also edit or add a row for someone else: managers should read `Acknowledged by`, which Notion sets and nobody types.

If a notice does not show up, run `/dna:dna-messages`. Its one-line answer says what the checker dropped and why, for example `Dropped: 1 sender. Senders not on the allowlist: <id>`, which names the id Notion reported for Posted by. Add that id to `senders`. If Notion reports only a display name, the name can go in `ids` too, but a person can rename themselves in Notion, so prefer an id or an email.

Local state is in the plugin data folder (`~/.claude/plugins/data/<plugin>/`): `messages.json` (checked cache), `acks.json`, `state.json` and `hook.log`. Uninstalling the plugin deletes them.

Version 1 does not do: stop the repeat on a second machine after an acknowledgement (the Notion row is write-only here, and the local ack is per machine), messages for one team or country, or delivery while the agent is idle. A notice reaches an engineer at their first prompt after the cache is older than `refresh_minutes`.

Run the tests, which use fixtures and need only `bash` and `jq`:

```bash
bash tests/messages.test.sh
```

## Releasing a new version

Releases are driven by the `version` in `plugins/dna/.claude-plugin/plugin.json`. That is the only place the version lives; `marketplace.json` carries none. Bump it on every change that engineers should receive, because commits without a bump are not delivered.

After a release merges, check that a clean machine gets it:

```bash
scripts/clean-install-check.sh
```

It installs `dna` from the marketplace into a throwaway Claude config directory, prints the installed name and version, deletes the directory and exits non-zero on any failure. Your own Claude config is not touched.

## Layout

```
.claude-plugin/marketplace.json            marketplace "dna", one plugin, source ./plugins/dna
plugins/dna/.claude-plugin/plugin.json     plugin "dna" and its version
plugins/dna/skills/dna-company-knowledge/  the People HUB skill (SKILL.md holds the page routing table)
plugins/dna/hooks/hooks.json               SessionStart check, UserPromptSubmit time hook, manager-message hooks
plugins/dna/scripts/check-notion.sh        the check, called through ${CLAUDE_PLUGIN_ROOT}
plugins/dna/evals/                         trigger suite: tuning.jsonl, heldout.jsonl, generated cases/
scripts/trigger-suite.sh                   reruns the trigger suite (see Testing); helper trigger_suite.py
plugins/dna/scripts/time-hook.sh           the after-hours hook
plugins/dna/messages/time-hook.conf        its message text, the one file DNA edits
plugins/dna/skills/dna-profile/            /dna:dna-profile, fills ~/.dna/profile.conf
tests/time-hook.test.sh                    hook tests with a faked clock (fixtures in tests/fixtures/time-hook/)
plugins/dna/skills/dna-messages/           refresh of the manager messages cache
plugins/dna/skills/ack/                    /dna:ack, engineer only
plugins/dna/scripts/msg-*.sh, msg-*.jq     message hook, cache, checks
plugins/dna/config/messages.json           database, view and sender allowlist
tests/messages.test.sh, tests/fixtures/    tests for manager messages
scripts/clean-install-check.sh             clean-machine install check (not part of the plugin)
```

## Working on the plugin

Rules for changes:

- Keep credentials out of the repo. Anyone who can install the plugin can read every file in it. The security review searches the tree for credential keywords, so do not use those words either.
- Do not copy policy text out of Notion. The skill links to People HUB pages and the agent reads them live, so answers stay current. Adding or fixing a link is the normal change.
- No `bin/` folder (the org library rejects it) and no `userConfig`. Scripts go in `plugins/dna/scripts/`.
- Bump `version` in `plugin.json` with each release.

Checks before a pull request:

```bash
bash tests/time-hook.test.sh
bash tests/messages.test.sh
claude plugin validate .
claude plugin validate . --strict
```

Try the plugin without installing it:

```bash
claude --plugin-dir plugins/dna
```

## Testing

The skill has to fire on everyday phrasing ("my manager is upset with me") without firing on coding questions, so the repo carries a trigger suite. Every prompt is one `claude plugin eval` case in `plugins/dna/evals/cases/`, graded on one thing: did the agent call the Skill tool for `dna:dna-company-knowledge` in its first turn.

| Half | Prompts | Use |
| --- | --- | --- |
| `tuning` | 48: 30 should fire, 18 should not | Run it after every change to the description, the SessionStart nudge or the guard section |
| `heldout` | 48: 30 should fire, 18 should not | Score it once, when a change is finished. Never read it or tune on it. Once it is scored it is spent: after another trigger change, ask for a fresh half |

Rerun the suite (needs the `claude` CLI and `python3`; each pass makes about 144 short model calls on your own account, a few dollars):

```bash
scripts/trigger-suite.sh tuning -j 4
```

It prints how many should-fire and should-not prompts fired per area, lists the misses, and exits 1 when the half is under the bar: 27 or more of 30 should-fire prompts fire and at most 1 of 18 should-not prompts fires. A prompt counts as fired when the skill fires in most of its 3 runs. Add `--ablation with-without` for the run with no plugin loaded, `--model` to test another model (default `claude-sonnet-5-5`) and `--state missing` to test the nudge an engineer without Notion gets. Results, with an HTML report, go to `plugins/dna/evals/results/`, which git ignores. In an eval run there is no Notion connector, so `check-notion.sh` reads `EVAL_DNA_NOTION_STATUS` (set by the script, ignored otherwise) to report the state under test.

### Add a missed real prompt

When a real prompt should have fired the skill and did not (or fired when it should not have), add it to the tuning half, so the next change is tuned against it:

```bash
scripts/trigger-suite.sh add fire conduct-relationships "my manager said she is upset with me, what should i do?"
scripts/trigger-suite.sh add no off-topic "why is my useEffect running twice in react 18 strict mode"
```

The arguments are `fire` or `no`, the area (`contracts-employment`, `client-work`, `conduct-relationships`, `wellbeing-performance`, `data-security`, `time-money`, or `off-topic` for plain coding questions), the prompt, and optionally the Notion URL that should answer it (default `gap`, meaning no page). Before you commit:

- Take out colleague names, client contacts and anything private. Keep the client name (PayPal, Apple, SXM) and the way the engineer wrote it, typos included.
- The command appends one line to `plugins/dna/evals/tuning.jsonl` and regenerates the case folders. The two `.jsonl` files are the source; the folders under `evals/cases/` are generated, so do not edit them by hand.
- Run `scripts/trigger-suite.sh tuning`, fix the trigger until the half is green again, and bump `version` in `plugin.json`.

## Uninstall

```
/plugin uninstall dna@dna
/plugin marketplace remove dna
```
