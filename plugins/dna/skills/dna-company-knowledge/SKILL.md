---
name: dna-company-knowledge
description: "Use this skill for any question about how things work at DNA.inc, even when it sounds generic or never says 'DNA', before answering from general knowledge. It reads the Notion People HUB through the engineer's own Notion connector and cites page URLs. DNA tools: Hooray / HoorayHR (time off, sick leave, expense claims), Float and Timeneye (logging hours, internal time buckets, the Planning team), Remote.com (hired through Remote: where to request leave or file expenses), Perk (booking travel). Topics: vacation, holidays, sick, parental, special and care leave per country and contract type (employee, Remote.com hire, freelancer, contractor, ZZP'er); reimbursements, receipts and travel costs, visiting clients or colleagues; working hours, pension, benefits, accounts, onboarding, handbook, values, offsites; security situations: a phishing or suspicious email, message or login page, a lost laptop or phone, a hacked account, passwords and password managers, 2FA and MFA, reporting an incident."
---

# DNA company knowledge (People HUB)

Answer questions about DNA.inc policy and culture from the Notion People HUB, through the engineer's own Notion connector (its search, fetch and query tools). This skill is read-only.

## Rules

1. **Notion is the only source.** Never answer a policy question from memory, from the web, or from what a company "usually" does. If you did not read it in Notion this turn, you do not know it.
2. **Cite a Notion URL for every claim.** End the answer with a `Sources` list: page title, Notion URL, last-edited date when the page shows one. Pages in the HUB are marked "unverified" in Notion, so call a page the written source, not a verified ruling, and mention the edit date when a rule may have changed.
3. **When the connector lacks access, say so. Do not guess.** That covers: no Notion tools in this session, a sign-in prompt, "not found" or permission errors, and empty results. Say what you tried (the page and its URL), the likely reason, and the next step: connect Notion with the DNA account (claude.ai Settings > Connectors), or ask the People team at people@dna.inc. Never fill the gap with a plausible answer or with another country's rule.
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
- **Offsites.** The Offsites page is an index plus a database of past offsites (data source `collection://5a1ba3d4-a73b-4e1b-a880-79d9bff7af62`); the database accepts queries, so list or filter it for dates, places and organizers. The newest offsite may not be in it yet. Recordings sit in Google Drive and cannot be read from Notion: link the Offsites page and say so.
- **Databases.** The People Guidelines database (`collection://03941586-eea2-404a-82ae-e0399e2ca578`) accepts queries. The People HUB wiki database (`collection://157c981d-a5b1-81db-b99a-000b5fd2d839`) rejects SQL: list it through its view (`view://157c981d-a5b1-8191-ab58-000c4c9b6099`) or fetch pages directly.
- **Personal data is not in Notion.** Leave balances and requests, logged hours, payslips, pension and benefit accounts live in HoorayHR, Float and the payroll and benefit portals listed on the Accounts page. This plugin cannot read them. For "how many days do I have left" explain the rule from Notion, say the balance is not available here, and point to the Accounts page.
- **Policy changes are announced in Slack** (#general). If the Slack connector is also connected and a rule may be newer than its Notion page, check there, and label that part of the answer as Slack with its link. Never merge the two silently.

## When sources disagree

Two Notion pages, or Notion and Slack, can say different things (for example the tools used for time tracking). Show both statements with their URLs and dates, say which is newer, and recommend confirming with the People team. Do not choose one silently.

## No Notion connector

If no Notion tools are available in this session, a SessionStart note from this plugin has already said so. Tell the engineer plainly that Notion is not connected and how to connect it (claude.ai Settings > Connectors > Notion, signing in with the DNA account; then restart the session). Do not answer from anything else.
