# Harbor-ERP: Product definition (v0.6)

_Status: agreed in the BA session on 2026-11-20. v0.4 replaced the `general-manager` role with `fleet-director` and added `top-management`. v0.5 set the base package to `org.viators.harbor`. v0.6 (2026-11-30) adds links to the related documents, including the non-functional requirements._

## Naming
| Where | Name |
|---|---|
| Product | Harbor-ERP |
| Java base package | `org.viators.harbor` (Java package names can't contain hyphens) |
| Jira project key | `HRB` (branches are named after the ticket key, for example `HRB-12`) |
| GitHub repository, Keycloak realm, Docker Compose project | `harbor-erp` |

## Vision
Harbor-ERP is a marine ERP built as a learning project. It's a **modular monolith**: a shared core plus business modules. The first module is **Purchasing**. Vessels request what they need and the office buys it, with clear approvals, competing supplier quotes and a full audit trail.

## Context and guardrails
- Modelled on a ship-management company with its own fleet and about 50–60 office staff. Its real ERP is Danaos. Harbor-ERP is a **learning project, not a replacement**.
- **No real company data.** All vessels, suppliers, people and prices are fake. Crew data is personal data under GDPR.
- Keep it in a personal repository. Check the employment contract's clause on side projects and IP before making it public.
- **Single organisation** (no multi-tenancy).

## Users and Keycloak roles
Keycloak role names are lowercase and hyphenated. The display names are what the UI shows.

| Keycloak role | Display name | Who | Permissions |
|---|---|---|---|
| `vessel-user` | Vessel User | Master, chief engineer | Create and submit requisitions for **their own vessel only** |
| `superintendent` | Superintendent | Technical superintendent | Approve, reject or return requisitions for **their assigned vessels** |
| `purchaser` | Purchaser | Purchasing staff | Run RFQs (requests for quotation), record quotes, award. Approves awards in tier 1. |
| `purchasing-manager` | Purchasing Manager | Head of purchasing | Approves awards in tiers 2 and 3. Sees all purchasing data. |
| `fleet-director` | Fleet Director | Fleet director | Approves awards in tier 3 |
| `top-management` | Top Management | The company's owner | Approves **every** award in tier 3 (the final signature) |
| `admin` | Admin | IT | Master data: vessels, suppliers, item catalogue, assigning users to vessels, approval tiers |

The rules on **own vessel** and **assigned vessels** are data-level access checks on top of roles.

## Target purchasing process
1. A **vessel user** drafts a requisition (line items from the item catalogue or free text, urgency, delivery port) and submits it.
2. The **superintendent** approves it, rejects it or returns it for changes.
3. A **purchaser** opens an **RFQ** for the approved requisition and chooses the suppliers to ask.
4. The purchaser records each supplier's **quote**, per line and in the supplier's currency.
5. The purchaser compares the quotes in USD at the current rate and **awards each line** to a supplier. One requisition can be split across several suppliers.
6. The award goes to **approval by tier**, based on the requisition's total awarded value in USD.
7. Once it's approved, the system issues **one purchase order per winning supplier**. Each PO stores the exchange rate it used.
8. **Delivery** is recorded for each PO. The requisition closes when every PO has been delivered.

## Business rules decided
- **Base currency is USD.** Quotes and POs can be in any supported currency.
- **Approval tiers** (USD, admin-configurable):
  | Tier | Awarded total | Approvals needed |
  |---|---|---|
  | 1 | ≤ 5,000 | Purchaser |
  | 2 | ≤ 25,000 | Purchasing Manager |
  | 3 | > 25,000 | Purchasing Manager → Fleet Director → Top Management |
- In tier 3, **Top Management always gives the final approval**. The award isn't approved until all three have approved. A rejection at any step rejects the award.
- The tier is decided by the **requisition's total awarded value**, not each PO separately, so splitting a purchase can't get around an approval.
- **Exchange rates:** quote comparisons use the current rate. The rate is **frozen on the PO when it's issued** and never changes afterwards.
- Line items refer to an **item catalogue** (an IMPA code or maker part number, plus a unit). Free-text lines are also allowed.

## Delivery order (each step leaves a working app)
1. **Walking skeleton:** the shared core (vessels, suppliers, item catalogue, users), plus requisition → superintendent approval → RFQ → quotes → award of the whole requisition to **one** supplier → PO → delivery. It uses **exchange rates entered by an admin** and **one approval limit**.
2. **Epic: split award.** Award per line, with one PO per winning supplier.
3. **Epic: tiered approvals.** Configurable bands, a chain of approvals in a fixed order for tier 3, and the `fleet-director` and `top-management` roles.
4. **Epic: live exchange rates.** An external rates API through `RestClient`, with caching, a fallback when the API is down, and stubbed API tests.

## Later epics (backlog)
- Email notifications (Spring Mail + Mailpit)
- File uploads (quote PDFs, delivery notes)
- Live updates (Server-Sent Events or WebSocket), such as "approval waiting for you"
- Reports and CSV export (spend by vessel, supplier and period)
- Partial deliveries
- Vessel budgets
- A supplier portal, with suppliers as external Keycloak users who submit quotes themselves
- A planned maintenance (PMS) module, linking spare parts to vessel equipment

## Out of scope
- Invoices, payments and accounting
- Syncing between ship and office (all users are assumed to be online in a browser)
- Integration with Danaos
- Multiple tenants
- Real company data

## To check with colleagues
Some steps are based on typical industry practice. Check these with your company's purchasing team:
- Who raises requisitions: the vessel directly, or the office on the vessel's behalf?
- Is there an urgency or priority classification, and does it change the process?
- How many suppliers usually get an RFQ? Is there a minimum number of quotes?
- Does the superintendent see prices, or only approve what is needed?
- How are deliveries arranged (port agent, forwarder)? Is that worth modelling?
- Tier 3: do approvals happen strictly in the order Purchasing Manager → Fleet Director → Top Management, or can they happen in any order?
- Edge case: if a PO is issued some time after approval, could the rate move enough to change the tier? Proposal: issue the POs immediately on final approval.

## Related documents
- `BA/harbor-erp-domain-model.md`: entities, relationships, data dictionary and ER diagram
- `BA/harbor-erp-nfr.md`: non-functional requirements (NFR-01 to NFR-25)
- `Tracking/business-rules.md`: the master list of business rules (BR-xx)
- `Tracking/progress.md`: milestones, decision log and open items

## "Current app" section for the project instructions
- **Name:** Harbor-ERP (marine ERP, learning project)
- **One-line vision:** Vessels request what they need and the office buys it, with clear approvals, competing quotes and a full audit trail.
- **Base package:** `org.viators.harbor`
- **Jira project key:** `HRB` (replaces `PP` in the examples)
- **User roles (Keycloak):** `vessel-user`, `superintendent`, `purchaser`, `purchasing-manager`, `fleet-director`, `top-management`, `admin`
- **MVP features:** the shared core (vessels, suppliers, item catalogue, assigning users to vessels) and the walking skeleton of the purchasing flow (requisition → superintendent approval → RFQ → quotes → award → PO → delivery), followed by the split-award, tiered-approval and live-rate epics
- **Out of scope:** accounting and invoices, ship–office sync, Danaos integration, multi-tenancy, real data
