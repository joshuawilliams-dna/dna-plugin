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
| SessionStart check | At session start, checks that a Notion connector is connected. When it is, reminds the agent to check DNA before advising on your work situation; otherwise tells the agent to tell you how to connect Notion and to send you to people@dna.inc, not advise from memory |
| After-hours note (`UserPromptSubmit` hook) | On every prompt it checks the local time against your profile. In working hours it prints nothing. Late, early or at weekends it shows one short DNA note per after-hours stretch, with the hours rule and its Notion link; contractors get contractor wording. See [After-hours note and your profile](#after-hours-note-and-your-profile) |
| Skill `dna-profile` | You run `/dna:dna-profile` once. It reads your own Team Overview row, asks you to confirm country, contract type and usual hours, and saves them on your machine only |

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

1. In a browser, open claude.ai > Settings > Connectors > Notion, click Connect, and sign in with your **DNA account**.
2. Make sure Claude Code is signed in to the same claude.ai account (run `claude`, then `/login` if unsure).
3. Start a new Claude Code session. In a shell, `claude mcp list` should now show a line like `claude.ai Notion: ... Connected`.

If you use Claude Code with an API key or a cloud provider instead of a claude.ai account, add a Notion MCP server yourself (see Notion's MCP documentation) and sign in through `/mcp`.

### 4. Ask a first question

Start a new session (`claude`) and ask:

```
How do I submit an expense claim?
```

A working install reads the Notion page and answers with a **Sources** list that links to `app.notion.com` pages. If the answer has no Notion link, something is off:

| What you see | What to do |
| --- | --- |
| The agent says Notion is not connected, or needs sign-in | Redo step 3, then start a new session |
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
| Freelancer, contractor, ZZP'er | Contractor wording (you manage your own schedule, keep logging the hours you work) and the Contractor page link; never the employee hours rule |
| No profile yet | A neutral note that tells you to run `/dna:dna-profile` |

**Fill your profile once.** In a session, type `/dna:dna-profile`. The skill finds your own row in the Notion Team Overview (it searches for your Notion name, opens only the row with that title and checks the row's Email is yours; search and fetch only, no queries; it never lists other people), proposes your country and contract type (Role "Contractor" means contractor), asks for your usual hours, shows you the result, and saves it only after you say yes. The file is `~/.dna/profile.conf`, owner-only, on your machine. Nothing is written to Notion and nothing is sent to DNA. The email is not saved.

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
plugins/dna/hooks/hooks.json               SessionStart check and UserPromptSubmit time hook
plugins/dna/scripts/check-notion.sh        the check, called through ${CLAUDE_PLUGIN_ROOT}
plugins/dna/evals/                         trigger suite: tuning.jsonl, heldout.jsonl, generated cases/
scripts/trigger-suite.sh                   reruns the trigger suite (see Testing); helper trigger_suite.py
plugins/dna/scripts/time-hook.sh           the after-hours hook
plugins/dna/messages/time-hook.conf        its message text, the one file DNA edits
plugins/dna/skills/dna-profile/            /dna:dna-profile, fills ~/.dna/profile.conf
tests/time-hook.test.sh                    hook tests with a faked clock (fixtures in tests/fixtures/time-hook/)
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
