---
name: dna-company-knowledge
description: "Check DNA's own rules before answering or advising on the engineer's own work situation at DNA.inc. Everyone using this plugin works for DNA, so apply it even when the question never says policy, DNA or Notion: 'am I allowed', 'what should I do', 'my manager is upset with me', 'where do I log this'; vacaciones, baja, horas extra, nomina. Covers: contract and status (employee, Remote.com, freelancer, ZZP, notice, leaving); leave and sickness (vacation, sick, parental); hours, overtime, Float, Hooray, Timeneye; pay, benefits, expenses, travel, invoices; manager or colleague conflict; performance, feedback, promotion, roll-off; conduct, harassment, stress; client scope, SOW, laptop, accounts and rules; tenure limits, side work, second client; AI tools with client code or data; NDA, IP, naming clients; phishing, lost device, MFA, ESET; offsites, handbook. Reads the Notion People HUB with the engineer's own connector and cites URLs. Not for code, debugging or tool how-to, even on a client repo."
---

# DNA company knowledge (People HUB)

Answer questions about DNA.inc policy and culture from the Notion People HUB, through the engineer's own Notion connector (its search and fetch tools). This skill is read-only.

## Rules

1. **Notion is the only source.** Never answer a policy question from memory, from the web, or from what a company "usually" does. If you did not read it in Notion this turn, you do not know it.
2. **Cite a Notion URL for every claim.** End the answer with a `Sources` list: page title, Notion URL, last-edited date when the page shows one. Pages in the HUB are marked "unverified" in Notion, so call a page the written source, not a verified ruling, and mention the edit date when a rule may have changed.
3. **When the connector lacks access, say so. Do not guess.** That covers: no Notion tools in this session, a sign-in prompt, "not found" or permission errors, and empty results. Say what you tried (the page and its URL), the likely reason, and the next step: connect Notion with the DNA account (see "No Notion connector" below), or ask the People team at people@dna.inc. Never fill the gap with a plausible answer or with another country's rule.
4. **Read-only.** Never create, edit or comment on Notion pages. Do not copy page text into files; quote only the few words that matter.
5. **Share only what the question needs.** The HUB holds colleague directory pages (Team Overview). Do not list personal details about other people.
6. **Never repeat access secrets.** Never repeat passwords, door or intercom codes, wifi keys or logins found on any page, in the answer or in quotes. Say the page holds access details, link it, and tell the engineer to open it.
7. **Do not predict tool behaviour.** When a page is silent on what HoorayHR or Float will accept, show or sync, or on when balances open, say the page is silent and name who to ask (their manager or people@dna.inc). Do not guess the outcome.

## How to answer

1. Pick the page from the routing table below and fetch it by URL with the Notion connector. Call `notion-fetch` with the page URL only. Do not pass a `workspace` argument. If an error says "No connected workspace matches", retry once with the id in the error's `connected_workspaces`. If the page is only an index, follow its links to the right sub-page. If nothing in the table fits, search Notion for the topic and read the best hit before answering.
2. **Country and contract type.** Vacation, sick, parental, special and care leave, pension and employment contract differ per country. If the engineer named a country, use it. If not, answer for the Netherlands and Spain (Madrid) side by side, each with its link, then say Valencia and other countries have their own pages and ask which one applies. Never assume one country.
   - **Contract type.** For any vacation, time-off or expense question, answer NL and Madrid as above, then add a short line for employees hired through Remote.com and one for freelancers and contractors. Use the table rows "Vacation and contract-type policies, outside NL and Spain (Remote.com)", "Contractor / ZZP'er" and "Freelancers / Contractors (invoicing)". Fetch the Remote.com page whenever the question is about where to request time off or where to file an expense, and state what that page says. Do not assume the NL and Madrid steps apply to those hires.
3. Lead with the direct answer in the engineer's language, then conditions and exceptions, then `Sources`.
4. Finish with what you could not confirm, if anything.

## Guard: the engineer's own work situation

Everyone using this plugin works for DNA.inc. When the engineer describes their own situation and asks what to do or whether something is allowed, check what DNA writes before you advise. Answer in their language.

1. Match the situation to a row below and fetch that page by URL (`notion-fetch`). No row fits: `notion-search` the topic words, never the engineer's story, and read the best hit.
2. Never use Notion SQL (`notion-query-data-sources`): the allowance is shared by the whole workspace and runs out. Fetch, search, or list a database through its view.
3. Answer under 150 words in all, links included. What DNA writes (one line per rule, each page linked inline in place of a Sources list), then the next step, and stop: no offer of more help. Stay inside the page: no legal or HR rulings, no predicting what a manager, client or People will decide.
   - **Name no colleagues.** When a page lists contacts (External Trust person, Team Overview), link the page and say it lists them. Never write their names.
4. Page silent or no row: one line, "Not in Notion", and who to ask (last column). Never fill the gap with general knowledge, another country's rule or what companies usually do.
5. Their manager, their performance, harassment, stress: the first next step is people@dna.inc or the External Trust person (link its page). Never send the engineer first to their manager or to whoever the problem is about, even if a page describes a conversation with them; that route may come later, never first. Brief and calm, and do not repeat the story back.
6. Client rules come from the client. Where DNA's page is silent, say so and tell the engineer to ask their engagement or program manager.

| Situation | Read (Routing table names, or the URL) | Not in Notion: say |
| --- | --- | --- |
| Contract and status | Employment contract (Remote.com), Contractor / ZZP'er, Remote.com policies | Notice, ending or leaving, NDA clauses, side work, visa and tax abroad: manager or people@dna.inc. Who directs a contractor's work: People, no ruling |
| Leave and sickness | Vacation, sick, parental, special, care leave, per country | Valencia unreadable; Remote.com hires follow Remote.com; balances are in HoorayHR |
| Hours, overtime, tracking | Working Hours, Time Tracking, [PayPal Onboarding](https://app.notion.com/p/2fcc981da5b180a3bedbc1a3becfb32e) | Overtime pay: ask People. Pages disagree on hours and tools: show both, ask People |
| Pay, expenses, travel, invoices | Compensation, Expenses Claim, Travel, Freelancers / Contractors | Payroll errors: People |
| Manager or colleague conflict | Workplace Behaviour, Growth Conversations, External Trust person | No page covers an unhappy manager: people@dna.inc or the trust person |
| Performance, feedback, career | Growth Conversations, Peer Feedback, Promotions, Growth at DNA.inc | Improvement plans, dismissal, client feedback forms, roll-off reasons: people@dna.inc |
| Conduct, harassment, stress | External Trust person, Workplace Behaviour, Safety & Health, [Supporting Your Well-Being](https://app.notion.com/p/149c981da5b180a3beabc93a39f0ba39) | No internal contact, disciplinary steps or mental-health service named: people@dna.inc or the trust person |
| Client scope, SOW, commitments | None (the two pages that sound relevant are empty drafts) | SOW and change requests are in the client contract: engagement or program manager |
| Client laptop, accounts, rules | Security guidelines, Company Property, PayPal Onboarding, [Salesforce EMEA countries](https://app.notion.com/p/3b3c981da5b1809aaae7da0baed0c917) | Other clients: nothing; SiriusXM policy page is a draft: engagement manager |
| Tenure, roll-off, side work, second client | [PayPal tenure limits](https://app.notion.com/p/42fc981da5b1805796fcf9b1b717187e), [SiriusXM exclusions](https://app.notion.com/p/430c981da5b1802f8063dab625539f0b), [SiriusXM offboarding](https://app.notion.com/p/342c981da5b180a39803cbb02874c4e5) | What to do at a limit, other clients, side work, a client's job offer: manager or people@dna.inc |
| AI tools with client code or data | Security guidelines (AI section), [Engineering Ways of Working](https://app.notion.com/p/271c981da5b1803fa6aad125d18746c0), [AI usage @ PayPal](https://app.notion.com/p/2afc981da5b1808dbd65ec2977607c6c) | Per-client data rules elsewhere: engagement manager |
| NDA, IP, naming clients | Security guidelines (three data classes) | No NDA, IP or client-contract text: manager or people@dna.inc |
| Phishing, lost device, accounts, MFA | Security guidelines, [Support portal](https://app.notion.com/p/380c981da5b180628990e30e1491c957) | Incident policy is a Google Doc this plugin cannot read: say so, link the portal page |
| Offsites, handbook, accounts | Offsites, Handbook, Accounts | none |

No Notion connector: for these situations say so and give the same fallback. Do not advise from memory.

## Routing table

All URLs are Notion pages in the DNA workspace. Country guideline pages live in the People Guidelines database; its index page is https://app.notion.com/p/149c981da5b18093b892f8d4549c425a

### Leave and contracts (per country)

| Topic | URL |
| --- | --- |
| Vacation, Netherlands | https://app.notion.com/p/149c981da5b180ecba57c33bde70707e |
| Vacation, Spain (Madrid) | https://app.notion.com/p/149c981da5b1800b80cde3890eadfacb |
| Vacation, Valencia (separate Notion workspace, see Special cases) | https://www.notion.so/elmeunebot/Employee-handbook-Valencia-1c8d80fdc6288003912af4a521130a00 |
| Vacation and contract-type policies, outside NL and Spain (Remote.com) | https://app.notion.com/p/149c981da5b180e4babedfffbd2cd2ea |
| Employment contract, outside NL and Spain (Remote.com) | https://app.notion.com/p/149c981da5b180e8aa9dfca86aca1fff |
| Sick leave, Netherlands | https://app.notion.com/p/149c981da5b1805eb4d9e16e089eb3ea |
| Sick leave, Spain | https://app.notion.com/p/149c981da5b180cba9ffe5b00cb13c7a |
| Parental leave, Netherlands | https://app.notion.com/p/149c981da5b180b9ad7bc60555be3db3 |
| Parental leave, Spain | https://app.notion.com/p/149c981da5b180ccad06f0f0a65663e2 |
| Special leave, Netherlands | https://app.notion.com/p/149c981da5b18042b621d9113ebd8d68 |
| Special leave, Spain | https://app.notion.com/p/149c981da5b1802abf9bd3306e40711a |
| Care leave, Netherlands | https://app.notion.com/p/149c981da5b1807f9ffecc8ebf3fddc3 |
| Pension, Netherlands | https://app.notion.com/p/1b9c981da5b180838257e97aea2b06b2 |

### Working at DNA

| Topic | URL |
| --- | --- |
| People HUB home (wiki database, start here when unsure) | https://app.notion.com/p/157c981da5b180408718d47f8fb3a858 |
| HR policy index (People Guidelines) | https://app.notion.com/p/149c981da5b18093b892f8d4549c425a |
| This Handbook | https://app.notion.com/p/157c981da5b181bbbef1d38a400e27d5 |
| Accounts (tools and logins, onboarding) | https://app.notion.com/p/157c981da5b181768f05f52f687ea142 |
| Your Personal Information | https://app.notion.com/p/157c981da5b181b8b497cea16bbd4b66 |
| Working Hours | https://app.notion.com/p/157c981da5b181ed9c83c73183b37967 |
| Time Tracking | https://app.notion.com/p/2e6c981da5b181059615cb2ec19efc4f |
| Company Property | https://app.notion.com/p/157c981da5b181d5a334d597fdadcfe8 |
| Safety & Health | https://app.notion.com/p/149c981da5b1801696fbc34230c773e5 |
| Security guidelines | https://app.notion.com/p/46741726c2ca44b1909d955a8273b552 |
| Workplace Behaviour | https://app.notion.com/p/149c981da5b180e29722ee96e1b28f49 |
| Slack Usage Guidelines | https://app.notion.com/p/12fc981da5b1805ab777f06c4ff142dd |
| LinkedIn Guidelines | https://app.notion.com/p/225c981da5b180238858ca44c10fc7b7 |
| External Trust person | https://app.notion.com/p/1cec981da5b180f0aca5c6eb5978b07f |

### Money, travel and expenses

| Topic | URL |
| --- | --- |
| Compensation at DNA (benefits list) | https://app.notion.com/p/9c65ca6c574a4398afeadab692921ccf |
| Expenses Claim | https://app.notion.com/p/1d1c981da5b180759472c737c3606f2f |
| Travel | https://app.notion.com/p/1a4c981da5b180439ad2d3aaede130a9 |
| Travel, visiting clients | https://app.notion.com/p/9f94c29bf3b241559f6ab51054c01fbb |
| Travel, visiting colleagues | https://app.notion.com/p/a95fcee499c447a7b353bef7f1895696 |
| Travel, BlueBiz loyalty program | https://app.notion.com/p/14be9e4d4f324dce8803524d7eb3868a |
| Contractor / ZZP'er | https://app.notion.com/p/1a4c981da5b18082b166d16c175a6501 |
| Freelancers / Contractors (invoicing) | https://app.notion.com/p/157c981da5b181518ceacfaf75a55ffc |

### Growth and company

| Topic | URL |
| --- | --- |
| Growth at DNA.inc | https://app.notion.com/p/094fbd7851d048e188e2beda0ef238cb |
| Growth Conversations | https://app.notion.com/p/bed0eb96009748299128a8d464d108ce |
| Promotions at DNA | https://app.notion.com/p/d6746192ad084fb4a01bc1e6d3ec2749 |
| Peer Feedback | https://app.notion.com/p/10ac981da5b1806aaefec7ff54830e64 |
| Company Structure | https://app.notion.com/p/157c981da5b181bab529e7db4dc42cc1 |
| Our Values | https://app.notion.com/p/157c981da5b181339efcf0cc126168ee |
| Vision, Mission, BHAG | https://app.notion.com/p/157c981da5b1813595dbf4754f4e2149 |
| OKR's 2025 | https://app.notion.com/p/196c981da5b180e2959eec44ede22822 |
| Open Positions | https://app.notion.com/p/157c981da5b181bf80b6eb9bc89fb258 |
| Team Overview (database) | https://app.notion.com/p/a597f16d901049bf9dd95cab5a169208 |

### Culture and offsites

| Topic | URL |
| --- | --- |
| Offsites (index, recording folders, database of past offsites) | https://app.notion.com/p/115c981da5b18044a1b2d452037d1818 |
| Agenda | https://app.notion.com/p/009ef12bfdda41228ce4bc71637ef0e3 |
| DNA Calendar | https://app.notion.com/p/139c981da5b18047adb7ded73c45af10 |
| Show and Tell sessions | https://app.notion.com/p/1d1c981da5b1805f81b5dc6303760358 |
| Visiting Amsterdam, door access guide | https://app.notion.com/p/11ac981da5b180bd9154e1d8f939c86d |

## Special cases

- **Valencia vacation.** The policy sits in a separate Notion workspace. Try to fetch it. If the connector returns not found or no access, say so, give the link, tell the engineer to open it themselves or ask the People team, and do not substitute the Madrid or Netherlands rules.
- **HUB "For Managers" section.** One block on the HUB home page may be unreadable to the connector. Same handling as Valencia.
- **Offsites.** The Offsites page is an index plus a database of past offsites (data source `collection://5a1ba3d4-a73b-4e1b-a880-79d9bff7af62`); never query it with SQL: fetch the data source or list it through its database view for dates, places and organizers. The newest offsite may not be in it yet. Recordings sit in Google Drive and cannot be read from Notion: link the Offsites page and say so.
- **Databases.** The People Guidelines database (`collection://03941586-eea2-404a-82ae-e0399e2ca578`) and the People HUB wiki database (`collection://157c981d-a5b1-81db-b99a-000b5fd2d839`) are never queried with SQL: fetch the pages, or list a database through its view (the wiki's view is `view://157c981d-a5b1-8191-ab58-000c4c9b6099`).
- **Personal data is not in Notion.** Leave balances and requests, logged hours, payslips, pension and benefit accounts live in HoorayHR, Float and the payroll and benefit portals listed on the Accounts page. This plugin cannot read them. For "how many days do I have left" explain the rule from Notion, say the balance is not available here, and point to the Accounts page.
- **Policy changes are announced in Slack** (#general). If the Slack connector is also connected and a rule may be newer than its Notion page, check there, and label that part of the answer as Slack with its link. Never merge the two silently.

## When sources disagree

Two Notion pages, or Notion and Slack, can say different things (for example the tools used for time tracking). Show both statements with their URLs and dates, say which is newer, and recommend confirming with the People team. Do not choose one silently.

## No Notion connector

If no Notion tools are available in this session, a SessionStart note from this plugin has already said so. Tell the engineer plainly that Notion is not connected, then offer the one-step connect:

1. Ask: "Add Notion to your Claude Code now?" Only after they say yes, run `claude mcp add --transport http --scope user notion https://mcp.notion.com/mcp` with your Bash tool. It adds Notion's own hosted server and changes nothing else.
2. Tell them to type `/mcp`, choose `notion` and sign in with the DNA account in the browser. If the Notion tools do not show up afterwards, restart the session.
3. Prefer claude.ai? Settings > Connectors > Notion, DNA account, then restart the session.

Never offer the add when Notion tools are already in the session, or when a claude.ai Notion connector exists: that would give two Notion servers. If Notion is added but not signed in, only step 2 is needed. Until Notion works, do not answer from anything else.
