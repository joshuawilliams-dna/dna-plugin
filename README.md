# dna-plugin

DNA.inc's internal Claude Code plugin and marketplace. The repo is private under `joshuawilliams-dna` for now and moves to the `DNA-inc` GitHub org later; the install commands below change only in the repo name.

## What v0 does

Ask your agent about DNA company policy and it reads the answer from the Notion People HUB, through **your own** Notion sign-in, and cites the Notion pages:

- "How many vacation days do I get?"
- "What is the sick leave policy in Spain?"
- "When was the last offsite, and where?"
- "Where is the handbook?"

| Part | What it does |
| --- | --- |
| Skill `dna-company-knowledge` | Routes questions to the right People HUB page (leave per country, handbook, expenses, travel, security, offsites), answers from what the page says, cites Notion URLs, and says so when your Notion connection cannot reach a page instead of guessing |
| SessionStart check | At session start, checks that a Notion connector is connected. Silent when it is; otherwise tells the agent to tell you how to connect Notion |

There is no DNA backend, no sign-in code and no credentials in this repo. Two sign-ins gate everything: your DNA.inc Claude account delivers the plugin, and your own Notion account decides which pages you can read. The plugin cannot read anything you cannot already open in Notion.

## Before you start

Connect Notion in Claude with your DNA account: claude.ai > Settings > Connectors > Notion. Claude Code signed in to the same claude.ai account picks the connector up. If you use Claude Code with an API key or a cloud provider instead, add a Notion MCP server yourself (see Notion's MCP documentation) and sign in through `/mcp`.

## Install (path A: from this marketplace)

One command in Claude Code (2.1.275 or later):

```
/plugin install dna --marketplace joshuawilliams-dna/dna-plugin
```

Or the two-step form, which also works on older versions. The marketplace is named `dna`, so the plugin is `dna@dna`:

```
/plugin marketplace add joshuawilliams-dna/dna-plugin
/plugin install dna@dna
```

From a shell:

```bash
claude plugin marketplace add joshuawilliams-dna/dna-plugin && claude plugin install dna@dna
```

The repo is private, so Claude Code needs git read access to it: run `gh auth login`, then `gh auth setup-git`, or use an SSH key that can read the repo. Without that, clone it and add the checkout:

```bash
git clone https://github.com/joshuawilliams-dna/dna-plugin.git
claude plugin marketplace add "$(pwd)/dna-plugin"
claude plugin install dna@dna
```

Start a new session and ask a policy question.

## Install (path B: DNA.inc Claude org library)

An org Owner syncs this repo into the Claude org library: Organization settings > Plugins & skills > Marketplaces > Add plugins > Sync from GitHub, repo name, "Sync automatically". The Claude GitHub App must be installed on the repo. Engineers signed in to Claude with their DNA.inc account then get the plugin from the library with no git setup, on Claude Code 2.1.273 or later or the desktop Code tab. Start availability at "Available to install". Do not set "Required" until the hooks have been reviewed.

Pilot engineers on path A should uninstall their copy once path B is live, so the plugin does not load twice:

```
/plugin uninstall dna@dna
```

## Update

Releases are driven by the `version` in `plugins/dna/.claude-plugin/plugin.json`. That is the only place the version lives; `marketplace.json` carries none. Bump it on every change that engineers should receive, because commits without a bump are not delivered.

```
/plugin marketplace update dna
/plugin update dna@dna
```

or turn on auto-update for the marketplace in `/plugin`.

## Layout

```
.claude-plugin/marketplace.json            marketplace "dna", one plugin, source ./plugins/dna
plugins/dna/.claude-plugin/plugin.json     plugin "dna" and its version
plugins/dna/skills/dna-company-knowledge/  the People HUB skill (SKILL.md holds the page routing table)
plugins/dna/hooks/hooks.json               SessionStart check
plugins/dna/scripts/check-notion.sh        the check, called through ${CLAUDE_PLUGIN_ROOT}
```

## Working on the plugin

Rules for changes:

- Keep credentials out of the repo. Anyone who can install the plugin can read every file in it. The security review searches the tree for credential keywords, so do not use those words either.
- Do not copy policy text out of Notion. The skill links to People HUB pages and the agent reads them live, so answers stay current. Adding or fixing a link is the normal change.
- No `bin/` folder (the org library rejects it) and no `userConfig`. Scripts go in `plugins/dna/scripts/`.
- Bump `version` in `plugin.json` with each release.

Checks before a pull request:

```bash
claude plugin validate .
claude plugin validate . --strict
```

Try the plugin without installing it:

```bash
claude --plugin-dir plugins/dna
```

## Uninstall

```
/plugin uninstall dna@dna
/plugin marketplace remove dna
```
