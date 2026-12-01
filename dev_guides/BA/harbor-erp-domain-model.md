# Harbor-ERP: Conceptual domain model (v0.2)

_Status: draft from the BA session on 2026-11-20. Scope: the shared core and the Purchasing module (the target model, with the delivery phase marked for each entity). This is a business model only. Tables, types, keys and JPA mappings are for you to design._

**Decisions behind this version:**
- Vessel users are linked to vessels through **assignment periods**, with history kept.
- Each vessel has **exactly one** responsible superintendent.
- Delivery ports are **port master data**, identified by UN/LOCODE.
- Requisitions have a **category** from a fixed list.
- The **four-eyes principle** applies to award approvals (BR-27), so tier 1 needs a second purchaser.
- A delivery can be recorded by a **vessel user of that vessel or by a purchaser** (5.22).

## 1. Entities

**Phase** says when an entity is first needed:
- **S:** walking skeleton
- **E2:** split-award epic
- **E3:** tiered-approvals epic
- **E4:** live-exchange-rates epic

| # | Entity | Purpose | Phase |
|---|---|---|---|
| 1 | **User** | A person who uses Harbor-ERP. Keycloak handles their identity and roles. Harbor-ERP keeps a profile so it can link people to vessels, requisitions and approvals. | S |
| 2 | **Vessel** | A ship in the company's fleet | S |
| 3 | **Vessel Assignment** | A period during which a vessel user (master, chief engineer and so on) serves on a vessel | S |
| 4 | **Port** | A port where goods can be delivered | S |
| 5 | **Currency** | A currency that quotes and POs can use | S |
| 6 | **Exchange Rate** | The value of one unit of a currency in USD on a given date | S (entered by hand), E4 (from the live API) |
| 7 | **Supplier** | A company that the office buys from | S |
| 8 | **Item** | An entry in the item catalogue: a store (IMPA code) or a maker's spare part | S |
| 9 | **Requisition** | A vessel's request to buy goods or services | S |
| 10 | **Requisition Line** | One requested item and its quantity | S |
| 11 | **Requisition Status Change** | One step in a requisition's history: who moved it, when, and why | S |
| 12 | **RFQ** | A request for quotation sent to suppliers for one requisition | S |
| 13 | **Quote** | One supplier's answer to an RFQ | S |
| 14 | **Quote Line** | The supplier's price and availability for one requisition line | S |
| 15 | **Award** | The purchaser's decision on which supplier gets which line, submitted for approval | S |
| 16 | **Award Line** | One requisition line and its winning quote line | S (all lines go to one supplier), E2 (split) |
| 17 | **Approval Tier** | A band of awarded value (in USD) and who must approve it | S (one tier), E3 (three tiers) |
| 18 | **Approval Tier Step** | One required approval within a tier, in its fixed order | S (one step), E3 |
| 19 | **Approval** | One approver's decision on an award | S |
| 20 | **Purchase Order** | The order sent to one supplier | S (one per award), E2 (one per winning supplier) |
| 21 | **PO Line** | One ordered item on a purchase order | S |
| 22 | **Delivery** | A record that goods on a purchase order arrived | S (one per PO; partial deliveries come later) |

**Audit fields:** every entity records **created at, created by, last changed at and last changed by**. These aren't repeated in the tables below. All times are stored in UTC.

## 2. Relationships

| Relationship | Cardinality | Owner and meaning |
|---|---|---|
| User – Vessel Assignment | 1–N | A user has zero or more assignments over time. |
| Vessel – Vessel Assignment | 1–N | A vessel has zero or more assignments, some at the same time (master and chief engineer). |
| User – Vessel (as superintendent) | 1–N | A superintendent is responsible for zero or more vessels. An active vessel has exactly one. |
| Vessel – Requisition | 1–N | A vessel raises requisitions. A requisition belongs to exactly one vessel. |
| User – Requisition (requested by) | 1–N | A vessel user creates requisitions. |
| Port – Requisition | 1–N | A requisition names one delivery port. |
| Requisition – Requisition Line | 1–N | A requisition **has one or more** lines. A line can't exist without its requisition. |
| Item – Requisition Line | 0..1–N | A line refers to at most one catalogue item. Free-text lines refer to none. |
| Requisition – Requisition Status Change | 1–N | A requisition owns its whole history. |
| Requisition – RFQ | 1–0..1 | An approved requisition gets at most one RFQ. |
| RFQ – Quote | 1–N | An RFQ **has one or more** quotes, one per invited supplier. |
| Supplier – Quote | 1–N | A supplier gives quotes to many RFQs. |
| Currency – Quote | 1–N | A quote is in one currency. |
| Quote – Quote Line | 1–N | A received quote has a line for each requisition line it prices. |
| Requisition Line – Quote Line | 1–N | One requisition line is priced by several suppliers. |
| Requisition – Award | 1–N | Only one award can be pending or approved at a time. Rejected awards stay as history. |
| Award – Award Line | 1–N | An award **has one** award line per requisition line. |
| Quote Line – Award Line | 1–0..N | An award line points to exactly one winning quote line. |
| Approval Tier – Approval Tier Step | 1–N | A tier **has one or more** steps, in a fixed order. |
| Approval Tier – Award | 1–N | Each award falls into exactly one tier when it's submitted. |
| Award – Approval | 1–N | An award **has one** approval per step of its tier. |
| User – Approval (decided by) | 1–N | An approval is decided by one user. Pending approvals have no user yet. |
| Award – Purchase Order | 1–N | An approved award produces one PO per winning supplier. |
| Supplier – Purchase Order | 1–N | A PO goes to exactly one supplier. |
| Purchase Order – PO Line | 1–N | A PO **has one or more** lines. |
| Award Line – PO Line | 1–1 | Each award line becomes exactly one PO line. |
| Purchase Order – Delivery | 1–N | One delivery per PO for now. Partial deliveries come later. |
| Currency – Exchange Rate | 1–N | A currency has one rate per day. |
| Currency – Supplier (default currency) | 1–N | A supplier usually quotes in its default currency. |

## 3. ER diagram

```mermaid
erDiagram
    USER ||--o{ VESSEL_ASSIGNMENT : "is assigned via"
    VESSEL ||--o{ VESSEL_ASSIGNMENT : "is crewed via"
    USER ||--o{ VESSEL : "is superintendent of"
    VESSEL ||--o{ REQUISITION : "raises"
    USER ||--o{ REQUISITION : "requests"
    PORT ||--o{ REQUISITION : "is delivery port of"
    REQUISITION ||--|{ REQUISITION_LINE : "contains"
    ITEM |o--o{ REQUISITION_LINE : "is requested in"
    REQUISITION ||--|{ REQUISITION_STATUS_CHANGE : "has history"
    REQUISITION ||--o| RFQ : "is quoted via"
    RFQ ||--|{ QUOTE : "requests"
    SUPPLIER ||--o{ QUOTE : "submits"
    CURRENCY ||--o{ QUOTE : "prices"
    QUOTE ||--o{ QUOTE_LINE : "contains"
    REQUISITION_LINE ||--o{ QUOTE_LINE : "is priced by"
    REQUISITION ||--o{ AWARD : "is decided by"
    AWARD ||--|{ AWARD_LINE : "contains"
    REQUISITION_LINE ||--o{ AWARD_LINE : "is awarded in"
    QUOTE_LINE ||--o{ AWARD_LINE : "wins"
    APPROVAL_TIER ||--|{ APPROVAL_TIER_STEP : "requires"
    APPROVAL_TIER ||--o{ AWARD : "applies to"
    AWARD ||--|{ APPROVAL : "needs"
    USER |o--o{ APPROVAL : "decides"
    AWARD ||--o{ PURCHASE_ORDER : "results in"
    SUPPLIER ||--o{ PURCHASE_ORDER : "receives"
    CURRENCY ||--o{ PURCHASE_ORDER : "prices"
    PURCHASE_ORDER ||--|{ PO_LINE : "contains"
    AWARD_LINE ||--|| PO_LINE : "becomes"
    PURCHASE_ORDER ||--o{ DELIVERY : "is delivered by"
    CURRENCY ||--o{ EXCHANGE_RATE : "has"
    CURRENCY ||--o{ SUPPLIER : "is default for"
```

## 4. Requisition lifecycle

```mermaid
stateDiagram-v2
    [*] --> Draft : vessel user creates
    Draft --> Submitted : vessel user submits
    Submitted --> Approved : superintendent approves
    Submitted --> Returned : superintendent returns (comment)
    Submitted --> Rejected : superintendent rejects (comment)
    Returned --> Submitted : vessel user resubmits
    Draft --> Cancelled : vessel user cancels
    Returned --> Cancelled : vessel user cancels
    Approved --> Quoting : purchaser opens RFQ
    Quoting --> AwaitingApproval : purchaser submits award
    AwaitingApproval --> Quoting : any approver rejects
    AwaitingApproval --> Ordered : final approval, POs issued
    Approved --> Cancelled : purchasing manager cancels (comment)
    Quoting --> Cancelled : purchasing manager cancels (comment)
    Ordered --> Closed : all POs delivered
    Rejected --> [*]
    Cancelled --> [*]
    Closed --> [*]
```

## 5. Data dictionary

### 5.1 User
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Keycloak ID | The user's ID in Keycloak | Yes | Yes | UUID issued by Keycloak | — | `5f0c…a91e` |
| Username | Login name | Yes | Yes | As in Keycloak | — | `n.papadakis` |
| Full name | Name shown in the UI | Yes | No | 2–100 characters | — | Nikos Papadakis |
| Email | Work email | Yes | Yes | Valid email address | — | n.papadakis@harbor.test |
| Active | Whether the user can still act in Harbor-ERP | Yes | No | Yes / No | Yes | Yes |

Roles are **not** stored in Harbor-ERP. Keycloak is the only source of roles.

### 5.2 Vessel
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Name | Registered name of the ship | Yes | Yes | 2–100 characters | — | MV Aegean Star |
| IMO number | Permanent international ship ID | Yes | Yes | 7 digits with a valid IMO check digit | — | 9321483 |
| Code | Short code used in document numbers | Yes | Yes | 3 uppercase letters | — | AGS |
| Type | Kind of vessel | Yes | No | Bulk carrier, Tanker, Container ship, General cargo, Other | — | Bulk carrier |
| Flag | Country of registration | Yes | No | ISO 3166-1 alpha-2 | — | MT |
| Status | Whether the vessel is in the fleet | Yes | No | Active, Inactive | Active | Active |
| Superintendent | Who is responsible for the vessel | Yes, if Active | No | A user with the `superintendent` role | — | Giorgos Lekkas |

### 5.3 Vessel Assignment
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| User | Who serves on board | Yes | No | A user with the `vessel-user` role | — | Nikos Papadakis |
| Vessel | Which vessel | Yes | No | An Active vessel | — | MV Aegean Star |
| Position | Rank on board | Yes | No | Master, Chief Officer, Chief Engineer, Second Engineer | — | Chief Engineer |
| Start date | First day on board | Yes | No | Date | — | 2026-09-01 |
| End date | Last day on board. Empty means still on board. | No | No | Date, on or after the start date | Empty | 2027-01-15 |

### 5.4 Port
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| UN/LOCODE | International port code | Yes | Yes | 2-letter country code + 3 letters or digits | — | GRPIR |
| Name | Port name | Yes | No | 2–100 characters | — | Piraeus |
| Country | Country of the port | Yes | No | ISO 3166-1 alpha-2, matches the first 2 letters of the code | — | GR |
| Active | Whether it can be chosen on new requisitions | Yes | No | Yes / No | Yes | Yes |

### 5.5 Currency
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Code | Currency code | Yes | Yes | ISO 4217, 3 uppercase letters | — | EUR |
| Name | Currency name | Yes | No | 2–50 characters | — | Euro |
| Active | Whether it can be used on new quotes | Yes | No | Yes / No | Yes | Yes |

### 5.6 Exchange Rate
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Currency | Which currency | Yes | Yes, with the rate date | Any currency except USD | — | EUR |
| Rate date | The day the rate applies to | Yes | Yes, with the currency | Date | Today | 2026-11-20 |
| Rate to USD | Value of 1 unit of the currency in USD | Yes | No | Greater than 0, up to 6 decimals | — | 1.084250 |
| Source | Where the rate came from | Yes | No | Manual, API | Manual (S), API (E4) | Manual |

### 5.7 Supplier
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Code | Short supplier reference | Yes | Yes | `SUP-` + 4 digits, assigned by the system | Next number | SUP-0042 |
| Name | Company name | Yes | Yes | 2–150 characters | — | Piraeus Marine Supplies SA |
| Country | Country of the company | Yes | No | ISO 3166-1 alpha-2 | — | GR |
| Email | Address that RFQs go to | Yes | No | Valid email address | — | sales@pms.test |
| Phone | Contact phone | No | No | International format | — | +30 210 000 0000 |
| Default currency | Currency the supplier usually quotes in | Yes | No | An active currency | USD | EUR |
| Status | Whether the supplier can be asked for quotes | Yes | No | Active, Blocked | Active | Active |

### 5.8 Item
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Code type | What kind of code identifies the item | Yes | No | IMPA, Maker part | — | IMPA |
| Code | IMPA code or the maker's part number | Yes | See BR-08 | IMPA: 6 digits. Maker part: 1–40 characters. | — | 232101 |
| Maker | Manufacturer, for maker parts | Yes, if code type is Maker part | See BR-08 | 2–100 characters | — | MAN Energy Solutions |
| Description | What the item is | Yes | No | 2–200 characters | — | Rope, polypropylene, 24mm |
| Unit | Unit of measure | Yes | No | PCS, SET, KG, LTR, MTR, BOX, ROLL, PAIR | — | ROLL |
| Category | Kind of goods | Yes | No | Same list as the requisition category | — | Stores |
| Active | Whether it can be chosen on new requisitions | Yes | No | Yes / No | Yes | Yes |

### 5.9 Requisition
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Number | Business reference | Yes | Yes | `REQ-<vessel code>-<year>-<4-digit sequence>`, assigned when created | Next number | REQ-AGS-2026-0017 |
| Vessel | Vessel that needs the goods | Yes | No | The requester's current vessel | Requester's vessel | MV Aegean Star |
| Title | Short summary | Yes | No | 3–120 characters | — | Deck stores Q4 |
| Category | Kind of goods | Yes | No | Spare parts, Stores, Provisions, Chemicals & lubes, Services | — | Stores |
| Urgency | How quickly it's needed | Yes | No | Normal, Urgent | Normal | Normal |
| Delivery port | Where the goods should be delivered | Yes | No | An active port | — | GRPIR |
| Required by | Latest useful delivery date | Yes | No | A date after the submission date | — | 2026-12-15 |
| Status | Current lifecycle state | Yes | No | Draft, Submitted, Returned, Rejected, Approved, Quoting, Awaiting approval, Ordered, Closed, Cancelled | Draft | Submitted |
| Requested by | Vessel user who created it | Yes | No | A user | Current user | Nikos Papadakis |
| Submitted at | When it was last submitted | No | No | Date and time (UTC) | Empty | 2026-11-20 09:14 |
| Remarks | Extra information for the office | No | No | Up to 1,000 characters | Empty | Needed before dry-dock |

### 5.10 Requisition Line
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Line number | Position within the requisition | Yes | Yes, within the requisition | 1, 2, 3 … | Next number | 3 |
| Item | Catalogue item, if any | No | No | An active item | Empty | IMPA 232101 |
| Description | What is requested | Yes | No | 2–200 characters. Copied from the item if one is chosen. | Item description | Rope, polypropylene, 24mm |
| Quantity | How much is needed | Yes | No | Greater than 0, up to 3 decimals | — | 4 |
| Unit | Unit of measure | Yes | No | Same list as Item. Taken from the item if one is chosen. | Item unit | ROLL |
| Remarks | Extra details (size, drawing number) | No | No | Up to 500 characters | Empty | Blue colour |

### 5.11 Requisition Status Change
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| From status | Status before the change | No (empty for the first entry) | No | Requisition statuses | — | Submitted |
| To status | Status after the change | Yes | No | Requisition statuses | — | Returned |
| Changed by | Who made the change | Yes | No | A user | Current user | Giorgos Lekkas |
| Changed at | When the change happened | Yes | No | Date and time (UTC) | Now | 2026-11-20 10:02 |
| Comment | Reason for the change | Yes, for Returned, Rejected and Cancelled | No | Up to 1,000 characters | Empty | Please add drawing numbers |

### 5.12 RFQ
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Number | Business reference | Yes | Yes | `RFQ-<year>-<5-digit sequence>` | Next number | RFQ-2026-00031 |
| Requisition | Requisition being quoted | Yes | Yes | An Approved requisition | — | REQ-AGS-2026-0017 |
| Quote deadline | Last day for suppliers to answer | Yes | No | Today or later | Today + 5 days | 2026-11-25 |
| Status | State of the RFQ | Yes | No | Open, Closed, Cancelled | Open | Open |

### 5.13 Quote
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Supplier | Supplier asked to quote | Yes | Yes, within the RFQ | An Active supplier | — | SUP-0042 |
| Status | Supplier's answer | Yes | No | Requested, Received, Declined | Requested | Received |
| Supplier reference | The supplier's own quote number | No | No | Up to 50 characters | Empty | Q-88124 |
| Currency | Currency of all prices on the quote | Yes, once Received | No | An active currency | Supplier's default | EUR |
| Valid until | Last day the prices are valid | Yes, once Received | No | Date | — | 2026-12-20 |
| Received on | When the quote arrived | Yes, once Received | No | Date | Today | 2026-11-22 |
| Remarks | Supplier's conditions or notes | No | No | Up to 1,000 characters | Empty | Delivery ex-warehouse Piraeus |

### 5.14 Quote Line
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Requisition line | Line being priced | Yes | Yes, within the quote | A line of the same requisition | — | Line 3 |
| Available | Whether the supplier can supply it | Yes | No | Yes / No | Yes | Yes |
| Unit price | Price per unit in the quote's currency | Yes, if available | No | 0 or more, up to 4 decimals | — | 37.50 |
| Lead time (days) | Days until the supplier can deliver | No | No | 0 or more, whole days | Empty | 3 |
| Remarks | Alternative offered, brand and so on | No | No | Up to 500 characters | Empty | Equivalent brand: Lankhorst |

### 5.15 Award
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Requisition | Requisition being awarded | Yes | No (one active per requisition, BR-19) | A requisition in Quoting | — | REQ-AGS-2026-0017 |
| Status | Approval state | Yes | No | Pending approval, Approved, Rejected | Pending approval | Pending approval |
| Total (USD) | Awarded value at the rates of the submission day | Yes | No | Greater than 0, 2 decimals | Calculated | 31,480.00 |
| Tier | Approval tier the total falls into | Yes | No | An active tier | Calculated | Tier 3 |
| Submitted by | Purchaser who submitted it | Yes | No | A user with the `purchaser` role | Current user | Maria Kosta |
| Submitted at | When it was submitted | Yes | No | Date and time (UTC) | Now | 2026-11-23 11:40 |

### 5.16 Award Line
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Requisition line | Line being awarded | Yes | Yes, within the award | A line of the awarded requisition | — | Line 3 |
| Winning quote line | Chosen supplier price | Yes | No | A quote line for the same requisition line, from a Received quote, marked Available | — | SUP-0042, line 3 |
| Amount (USD) | Line value used for comparison and the tier | Yes | No | Calculated: quantity × unit price × rate | Calculated | 162.66 |

### 5.17 Approval Tier
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Tier number | Order of the tier | Yes | Yes | 1, 2, 3 … | — | 2 |
| Upper limit (USD) | Highest total this tier covers. Empty means no limit. | No (only the highest tier has none) | Yes | Greater than 0 | — | 25,000.00 |
| Active | Whether the tier is in use | Yes | No | Yes / No | Yes | Yes |

The seed values from the product definition are: tier 1 up to 5,000; tier 2 up to 25,000; tier 3 with no limit.

### 5.18 Approval Tier Step
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Step order | Order in which approvals happen | Yes | Yes, within the tier | 1, 2, 3 … | — | 2 |
| Approver role | Role that must approve at this step | Yes | Yes, within the tier | `purchaser`, `purchasing-manager`, `fleet-director`, `top-management` | — | `fleet-director` |

The seed steps are:
- **Tier 1:** `purchaser`
- **Tier 2:** `purchasing-manager`
- **Tier 3:** `purchasing-manager` → `fleet-director` → `top-management`

### 5.19 Approval
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Step order | Which step of the tier this is | Yes | Yes, within the award | Copied from the tier step | — | 2 |
| Approver role | Role required | Yes | No | Copied from the tier step | — | `fleet-director` |
| Decision | State of this step | Yes | No | Waiting, Pending, Approved, Rejected | Waiting (Pending for step 1) | Approved |
| Decided by | User who decided | Yes, once decided | No | A user with the approver role | Empty | Andreas Vlachos |
| Decided at | When the decision was made | Yes, once decided | No | Date and time (UTC) | Empty | 2026-11-23 15:05 |
| Comment | Reason or note | Yes, for Rejected | No | Up to 1,000 characters | Empty | Too expensive, ask a third supplier |

### 5.20 Purchase Order
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Number | Business reference sent to the supplier | Yes | Yes | `PO-<year>-<5-digit sequence>` | Next number | PO-2026-00102 |
| Supplier | Supplier the order goes to | Yes | No | The winning supplier | — | SUP-0042 |
| Currency | Order currency | Yes | No | The quote's currency | Quote currency | EUR |
| Exchange rate to USD | Rate frozen when the PO is issued | Yes | No | Greater than 0, up to 6 decimals. Never changes. | Rate on the issue date | 1.084250 |
| Total | Order total in its currency | Yes | No | Sum of the line totals | Calculated | 4,350.00 |
| Total (USD) | Order total in USD at the frozen rate | Yes | No | Total × rate | Calculated | 4,716.49 |
| Delivery port | Where to deliver | Yes | No | The requisition's port | Requisition port | GRPIR |
| Issued at | When the PO was issued | Yes | No | Date and time (UTC) | Now | 2026-11-23 15:06 |
| Status | State of the order | Yes | No | Issued, Delivered, Cancelled | Issued | Issued |

### 5.21 PO Line
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Line number | Position on the PO | Yes | Yes, within the PO | 1, 2, 3 … | Next number | 1 |
| Description | What is ordered | Yes | No | From the requisition line | Copied | Rope, polypropylene, 24mm |
| Quantity | Ordered quantity | Yes | No | From the requisition line | Copied | 4 |
| Unit | Unit of measure | Yes | No | From the requisition line | Copied | ROLL |
| Unit price | Price per unit in the PO currency | Yes | No | From the winning quote line | Copied | 37.50 |
| Line total | Quantity × unit price | Yes | No | Calculated, 2 decimals | Calculated | 150.00 |

### 5.22 Delivery
| Attribute | Business meaning | Required | Unique | Allowed values / format | Default | Example |
|---|---|---|---|---|---|---|
| Delivered on | Date the goods arrived | Yes | No | On or after the PO issue date, not in the future | Today | 2026-12-02 |
| Received by | Who confirmed receipt | Yes | No | A vessel user of the requisition's vessel, or a purchaser | Current user | Nikos Papadakis |
| Remarks | Condition notes, missing items | No | No | Up to 1,000 characters | Empty | 1 roll damaged |

## 6. Business rules and invariants

Each rule has an ID so that tickets can refer to it.

**Users and vessels**
- **BR-01:** A user's profile is created automatically on their first login, from the Keycloak token data. Roles always come from Keycloak.
- **BR-02:** A user can have **at most one assignment at any moment**, so assignment periods for the same user never overlap.
- **BR-03:** Only users with the `vessel-user` role can be assigned to a vessel, and only to an Active vessel.
- **BR-04:** A vessel user's **current vessel** is the vessel whose assignment includes today. A vessel user with no current assignment can't create requisitions.
- **BR-05:** Every Active vessel has exactly one superintendent, who holds the `superintendent` role.
- **BR-06:** The IMO number must pass the IMO check-digit rule. Multiply the first six digits by 7, 6, 5, 4, 3 and 2, add the results, and the last digit of the sum must equal the seventh digit.

**Master data**
- **BR-07:** Master data that has been used (vessels, ports, suppliers, items, currencies) is never deleted, only made inactive or blocked. History must stay readable.
- **BR-08:** An IMPA code is unique among IMPA items. A maker part number is unique for its maker.
- **BR-09:** A port's country matches the first two letters of its UN/LOCODE.
- **BR-10:** There is at most one exchange rate per currency per day. USD is the base currency and has no rate.

**Requisitions**
- **BR-11:** Vessel users see and create requisitions only for their **current vessel**. Superintendents see the requisitions of **the vessels they're responsible for**. Purchasing roles, the Fleet Director and Top Management see all requisitions.
- **BR-12:** A requisition can be edited only while it's Draft or Returned. To be submitted, it needs at least one line and a "required by" date after today.
- **BR-13:** Only the vessel's superintendent can approve, return or reject a Submitted requisition. Returning or rejecting needs a comment.
- **BR-14:** Every status change is recorded in the requisition's history and is never changed or deleted afterwards.

**RFQs and quotes**
- **BR-15:** An RFQ can be opened only for an Approved requisition. Opening it moves the requisition to Quoting.
- **BR-16:** Only Active suppliers can be asked to quote. A supplier is asked at most once per RFQ.
- **BR-17:** A Received quote has a currency, a valid-until date and at least one quote line. All its prices are in that one currency.
- **BR-18:** Quote lines can only price lines of the RFQ's own requisition.

**Awards and approvals**
- **BR-19:** A requisition has at most one award that is Pending approval or Approved.
- **BR-20:** An award covers **every** line of the requisition. Each line's winning quote line must come from a Received quote that is still valid and is marked Available.
- **BR-21:** **Walking skeleton only:** every award line must go to the same supplier. The split-award epic (E2) removes this rule.
- **BR-22:** The award total in USD is the sum of quantity × unit price × the rate on the submission day. That total decides the tier. The tier is based on the **requisition total, never per PO**.
- **BR-23:** Approval tiers are contiguous bands with no gaps or overlaps, and only the highest tier has no upper limit.
- **BR-24:** Approval steps are decided **strictly in order**. Only the current step is Pending, and the next step opens when the current one is Approved.
- **BR-25:** Tier 3 always ends with `top-management`.
- **BR-26:** A rejection at any step rejects the whole award (a comment is required) and moves the requisition back to Quoting. The purchaser can then submit a new award.
- **BR-27 (four-eyes principle):** the person who submitted an award can't approve any step of it, and one person can't approve two steps of the same award, even if they hold both roles.

**Purchase orders and delivery**
- **BR-28:** When the last step is approved, the system immediately issues **one PO per winning supplier** and moves the requisition to Ordered.
- **BR-29:** A PO's exchange rate is fixed when it's issued and never changes afterwards. The same applies to its prices and totals.
- **BR-30:** A delivery can be recorded only for an Issued PO, by a vessel user currently assigned to the requisition's vessel or by a purchaser. Recording it marks the PO as Delivered.
- **BR-31:** When every PO of a requisition is Delivered, the requisition moves to Closed.
- **BR-32:** The purchasing manager can cancel a requisition only while it's Approved or Quoting, and must give a comment. Once there's an approved award, the requisition can no longer be cancelled in the MVP.

## 7. Open points
- **Requisition numbers:** the vessel code and year are in the number, and the sequence restarts every year. Confirm this matches how your company numbers them.
- **Item unit list and requisition categories:** check them against Danaos at work and adjust.
