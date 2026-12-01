# Harbor-ERP: Business rules register

_The master list of every business rule. Tickets, tests and code refer to rules by their ID, for example `BR-22`._

**How the register works:**
- IDs are never reused or renumbered.
- When a rule changes, its row is updated and the change is added to the change log at the end.
- When a rule is dropped, its status becomes **Retired** and the row stays.
- The domain model (`BA/harbor-erp-domain-model.md`, section 6) repeats these rules. If the two ever disagree, this register is the one that's right.

**Status values:**
- **Agreed:** decided and in scope
- **Temporary:** applies only until a later epic replaces it
- **Proposed:** not decided yet
- **Retired:** no longer applies

**Phase values (when the rule first applies):**
- **S:** walking skeleton
- **E2:** split-award epic
- **E3:** tiered-approvals epic
- **E4:** live-exchange-rates epic

## Users and vessels
| ID | Rule | Phase | Status | Since |
|---|---|---|---|---|
| BR-01 | A user's profile is created automatically on their first login, from the Keycloak token data. Roles always come from Keycloak and are never stored in Harbor-ERP. | S | Agreed | 2026-11-20 |
| BR-02 | A user can have at most one vessel assignment at any moment, so assignment periods for the same user never overlap. | S | Agreed | 2026-11-20 |
| BR-03 | Only users with the `vessel-user` role can be assigned to a vessel, and only to an Active vessel. | S | Agreed | 2026-11-20 |
| BR-04 | A vessel user's current vessel is the vessel whose assignment includes today. A vessel user with no current assignment can't create requisitions. | S | Agreed | 2026-11-20 |
| BR-05 | Every Active vessel has exactly one superintendent, who holds the `superintendent` role. | S | Agreed | 2026-11-20 |
| BR-06 | The IMO number must pass the IMO check-digit rule. Multiply the first six digits by 7, 6, 5, 4, 3 and 2, add the results, and the last digit of the sum must equal the seventh digit. | S | Agreed | 2026-11-20 |

## Master data
| ID | Rule | Phase | Status | Since |
|---|---|---|---|---|
| BR-07 | Master data that has been used (vessels, ports, suppliers, items, currencies) is never deleted, only made inactive or blocked. | S | Agreed | 2026-11-20 |
| BR-08 | An IMPA code is unique among IMPA items. A maker part number is unique for its maker. | S | Agreed | 2026-11-20 |
| BR-09 | A port's country matches the first two letters of its UN/LOCODE. | S | Agreed | 2026-11-20 |
| BR-10 | There is at most one exchange rate per currency per day. USD is the base currency and has no rate. | S | Agreed | 2026-11-20 |

## Requisitions
| ID | Rule | Phase | Status | Since |
|---|---|---|---|---|
| BR-11 | Vessel users see and create requisitions only for their current vessel. Superintendents see the requisitions of the vessels they're responsible for. Purchasing roles, the Fleet Director and Top Management see all requisitions. | S | Agreed | 2026-11-20 |
| BR-12 | A requisition can be edited only while it's Draft or Returned. To be submitted, it needs at least one line and a "required by" date after today. | S | Agreed | 2026-11-20 |
| BR-13 | Only the vessel's superintendent can approve, return or reject a Submitted requisition. Returning or rejecting needs a comment. | S | Agreed | 2026-11-20 |
| BR-14 | Every status change is recorded in the requisition's history and is never changed or deleted afterwards. | S | Agreed | 2026-11-20 |

## RFQs and quotes
| ID | Rule | Phase | Status | Since |
|---|---|---|---|---|
| BR-15 | An RFQ can be opened only for an Approved requisition. Opening it moves the requisition to Quoting. | S | Agreed | 2026-11-20 |
| BR-16 | Only Active suppliers can be asked to quote. A supplier is asked at most once per RFQ. | S | Agreed | 2026-11-20 |
| BR-17 | A Received quote has a currency, a valid-until date and at least one quote line. All its prices are in that one currency. | S | Agreed | 2026-11-20 |
| BR-18 | Quote lines can only price lines of the RFQ's own requisition. | S | Agreed | 2026-11-20 |

## Awards and approvals
| ID | Rule | Phase | Status | Since |
|---|---|---|---|---|
| BR-19 | A requisition has at most one award that is Pending approval or Approved. | S | Agreed | 2026-11-20 |
| BR-20 | An award covers every line of the requisition. Each line's winning quote line must come from a Received quote that is still valid and is marked Available. | S | Agreed | 2026-11-20 |
| BR-21 | All award lines must go to the same supplier. | S | Temporary (removed in E2) | 2026-11-20 |
| BR-22 | The award total in USD is the sum of quantity × unit price × the rate on the submission day. That total decides the approval tier. The tier is based on the requisition total, never on each PO separately. | S | Agreed | 2026-11-20 |
| BR-23 | Approval tiers are contiguous bands with no gaps or overlaps, and only the highest tier has no upper limit. Seed values in USD: tier 1 up to 5,000 (Purchaser); tier 2 up to 25,000 (Purchasing Manager); tier 3 above 25,000 (Purchasing Manager → Fleet Director → Top Management). | E3 (S has one tier) | Agreed | 2026-11-20 |
| BR-24 | Approval steps are decided strictly in order. Only the current step is Pending, and the next step opens when the current one is Approved. | S | Agreed | 2026-11-20 |
| BR-25 | Tier 3 always ends with `top-management`: the owner gives the final approval. | E3 | Agreed | 2026-11-20 |
| BR-26 | A rejection at any step rejects the whole award (a comment is required) and moves the requisition back to Quoting. The purchaser can then submit a new award. | S | Agreed | 2026-11-20 |
| BR-27 | Four-eyes principle: the person who submitted an award can't approve any step of it, and one person can't approve two steps of the same award, even if they hold both roles. | S | Agreed | 2026-11-20 |

## Purchase orders and delivery
| ID | Rule | Phase | Status | Since |
|---|---|---|---|---|
| BR-28 | When the last step is approved, the system immediately issues one PO per winning supplier and moves the requisition to Ordered. | S | Agreed | 2026-11-20 |
| BR-29 | A PO's exchange rate is fixed when it's issued and never changes afterwards. The same applies to its prices and totals. | S | Agreed | 2026-11-20 |
| BR-30 | A delivery can be recorded only for an Issued PO, by a vessel user currently assigned to the requisition's vessel or by a purchaser. Recording it marks the PO as Delivered. | S | Agreed | 2026-11-20 |
| BR-31 | When every PO of a requisition is Delivered, the requisition moves to Closed. | S | Agreed | 2026-11-20 |
| BR-32 | The purchasing manager can cancel a requisition only while it's Approved or Quoting, and must give a comment. Once there's an approved award, the requisition can no longer be cancelled in the MVP. | S | Agreed | 2026-11-20 |

## Change log
| Date | Change |
|---|---|
| 2026-11-20 | Register created with BR-01 to BR-32 from domain model v0.2. BR-27 (four-eyes) and BR-30 (deliveries recorded by the vessel or a purchaser) confirmed. |
