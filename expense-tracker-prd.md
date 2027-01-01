# Personal Expense Tracker — Product Requirements Document

**Version 2.2 | Native iOS MVP | December 30, 2026**<br>
**Product owner:** Richard Absin  
**Implementation status:** In progress<br>
**Current milestone:** M4 (core simulator gate verified; M5 next)

## 1. Product vision and tenets

A personal iPhone app that gives its owner a trustworthy, understandable view of spending habits over time. The primary outcome is understanding where money goes and how spending changes, so the user can make informed decisions about future purchases. The owner currently logs expenses in a Google Sheet every few days. The app should make individual transaction entry fast enough to encourage more frequent tracking while preserving the useful categories and financial conventions of the existing tracker. A few friends may install their own independent copies.

| ID | Product tenet | Implication |
|---|---|---|
| PT-001 | Visibility drives better spending decisions | Prioritize trustworthy and explorable spending analytics. FR-004, FR-005, FR-006, FR-008, FR-010. |
| PT-002 | Capture should be effortless | Quick individual entry, sensible defaults, useful suggestions, minimal steps. FR-001, FR-002, FR-003, FR-009. |
| PT-003 | Net spend is the meaningful figure | Reflect reimbursements, credit-card benefits and exceptional purchases correctly. FR-004, FR-005, FR-007, FR-008. |
| PT-004 | Deliver a working personal MVP | Native iPhone, offline, empty initial ledger, small audience. NFR-001, NFR-006; defer P1/P2. |
| PT-005 | The user controls interpretation and retention | Keep the complete ledger, allow budget exceptions and export data. FR-002, FR-008, FR-011. |
| ID | Engineering tenet |
|---|---|
| ET-001 | Reuse a single authoritative financial calculation model across views, filters, drill-downs and exports. |
| ET-002 | Build verifiable vertical increments. Test domain behavior and integration at milestone boundaries, including empty, historical and negative spending cases. |
| ET-003 | Keep the implementation as simple as the product permits. Prefer native iOS facilities and local persistence; add abstractions only when they solve a real problem. |
| ET-004 | Keep user data intact during retries, edits, upgrades and failures. |
| ET-005 | Trace material changes and evidence through stable identifiers. Agents own reversible implementation details and escalate changes to established product contracts. |

### Outcome measures

A user can log a typical purchase in seconds, understand budget status upon opening the app, compare weekly and monthly category spending, retain a credible ledger including exceptions, and export it. These are qualitative MVP outcomes; no arbitrary performance or test coverage target is required.

## 2. How to use this PRD across sessions

This document is the source of truth for product scope, behavior, decisions, milestone delivery and acceptance. IDs live with their contracts and never change because of reordering, priority changes or refactoring. Allocate the next unused number for new contracts. If a contract is removed or replaced, retain its ID, mark it **Superseded** or **Removed**, name the replacement if any, and record the decision and revision. Do not recycle IDs.

### 2.1 Identifier system

| Prefix | Meaning | Format |
|---|---|---|
| M | Implementation milestone | M1 |
| FR | Functional requirement | FR-001 |
| NFR | Non-functional requirement | NFR-001 |
| US | User story | US-001 |
| AC | Acceptance criterion | AC-001.1 |
| INV | Domain or architectural invariant | INV-001 |
| ADR | Architectural decision record | ADR-001 |
| D | Product decision or clarified assumption | D-001 |
| PT | Product tenet | PT-001 |
| ET | Engineering tenet | ET-001 |
| PUSHBACK | Concern requiring evaluation | PUSHBACK-001 |

Acceptance criteria are defined under their parent FR or NFR. `AC-001.x` belongs to FR-001; the `AC-101.x` series belongs to NFR-001, and so forth. An AC may exercise another contract through integration, but has one primary parent. IDs referenced in code reviews, commits, test names, change requests or milestone records refer to these definitions.

### 2.2 Status and evidence

The requirement register in §4 and milestone register in §9 are the authoritative delivery trackers. Use these states for requirements and milestones:

| Status | Meaning |
|---|---|
| Not started | Approved for its priority, with no implementation evidence recorded. |
| In progress | Work is underway; incomplete or unverified. |
| Blocked | An identified dependency or decision prevents completion; record its ID/reason. |
| Verified | Associated acceptance criteria pass and milestone definition of done is met for this item. Record evidence. |
| Deferred | Outside the current release scope; the contract and ID remain available. |
| Superseded / Removed | Historical contract; reference the change decision. |

For each implemented requirement, record a commit or working-tree reference and test/UI evidence in the register or a linked milestone record. For each AC, record Pass, Fail, or Not run with an evidence reference when it is addressed. A passing unit test alone does not make a feature Verified if its end-to-end path remains unverified. Mark an entire milestone Verified only when all required scope and its gate pass. P1/P2 remain Deferred while implementing P0.

### 2.3 Session handoff procedure

At the start of each implementation session read this PRD, latest handoff and unresolved decisions or pushbacks. Inspect repository state and confirm the current milestone and precise remaining requirements/ACs. At the end of a session update affected statuses and append a concise handoff entry using §11. Preserve previous entries. Record what was implemented, what was tested, what remains, any blockers and the next actionable step. Update the PRD revision and decision log only when the product contract changes, rather than for every code commit.

Prefer keeping this document and its implementation records version-controlled alongside the project once the repository exists. References may be repository-relative paths, commit hashes, pull requests or reproducible test commands. Agents can store bulky test artifacts externally and link to them from this document. Existing implementation status fields must be carried forward when revising the PRD.

### 2.4 Authority and progression

- The product owner approves material changes to goals, priorities, product assumptions, invariants, acceptance criteria or scope. Use a D, ADR or PUSHBACK entry as appropriate and attach the owner's actual decision.
- Agents can autonomously choose reversible technical implementation details within established contracts. Record consequential choices in ADRs and their status; no additional user approval is required for routine in-scope implementation or milestone progression.
- A milestone gate requires the validation specified for that milestone, including automated and agent-performed UI checks where applicable. Request owner input when a material product decision or genuine product judgment is outstanding. User validation scenarios may be performed by the owner or demonstrated through the app; only M7 has an explicit release acceptance review by the owner. If physical-device access is unavailable, distinguish simulator verification from outstanding on-device validation.
- A Proposed assumption is available as a clearly identified provisional working choice when reversible. It is not an owner-approved contract. Escalate when its implications are material or contested. Scope or acceptance changes require explicit approval and a recorded decision before they take effect.
- Do not mark work complete based on plans or code existence. Record observable behavior and specific remaining validation gaps. No arbitrary test coverage percentage is imposed.

## 3. User stories and traceability

| ID | User story | Requirements |
|---|---|---|
| US-001 | As a user logging purchases every few days, I want to record each transaction quickly, with a helpful category suggestion, so the ledger stays current. | FR-001, FR-003 |
| US-002 | As a user maintaining a complete record, I want to search and correct entries or record credits so my ledger and insights reflect real spending. | FR-002, FR-007 |
| US-003 | As a user with a monthly spending limit, I want to immediately know my remaining budget and when I exceed it. | FR-004, FR-005, FR-008 |
| US-004 | As a data-driven user, I want to compare spending across weeks, months and categories and drill down into the underlying transactions. | FR-005, FR-006, FR-010 |
| US-005 | As a user who occasionally makes large purchases, I want to identify them and optionally exclude unusual costs from my budget, while still seeing total spending. | FR-008 |
| US-006 | As a traveler or event attendee, I want to see total and categorized event spending across months. | FR-010 |
| US-007 | As a user with recurring expenses that vary, I want reminders and editable confirmations before they affect my budget. | FR-009 |
| US-008 | As a user who wants a personal archive, I want an export I can retain independently of the app. | FR-011, FR-015 |
| US-009 | As a user catching up on expenses, I want to import a statement image and approve extracted, categorized charges without creating accidental duplicates. | FR-012, FR-013 |

## 4. Requirement register — product priority and delivery status

Rank within each tier expresses product importance, not implementation order. Milestones in §9 are dependency-driven. P0 is essential to the MVP; P1 is a high-value follow-up; P2 is a lower-priority candidate or longer-term enhancement. The register is maintained during implementation. A dash in Evidence means no implementation evidence exists yet.

| Priority / rank | ID | Requirement | Milestone | Status | Evidence |
|---|---|---|---|---|---|
| P0 / 1 | FR-005 | Overview, spending breakdown and drill-down | M3 | In progress | M3 core and M4 inclusion gate verified in §11. M6 recurring queue integration remains |
| P0 / 2 | FR-006 | Historical trends and filters | M3 | Verified | M3 core and auxiliary metrics, M4 inclusion toggle and filtered drill-downs verified in §11 |
| P0 / 3 | FR-001 | Individual expense entry and category taxonomy | M1 | In progress | M1 base entry verified in §11; future event/inclusion fields remain |
| P0 / 4 | FR-004 | Monthly budget and history | M1 | Verified | AC-004.1–AC-004.2 passed; M1 simulator gate and visual verification §11 |
| P0 / 5 | FR-007 | Credits and reimbursements | M1 | In progress | M1 base credit flows verified in §11; later exclusion/event integrations remain |
| P0 / 6 | FR-002 | Ledger search, filters, editing and deletion | M1–M5 | In progress | M1 ledger/search/date/category/correction paths verified in §11; later filters remain |
| P0 / 7 | FR-003 | On-device category suggestions | M2 | In progress | M2 simulator/local implementation verified, AC-003.1 passes and AC-003.2 behavior passes locally; actual disconnected-device validation remains |
| P0 / 8 | FR-008 | Large purchases, budget exclusions and combined spending | M4 | In progress | M4 core gate verified: V3 threshold/classification, budget inclusion, Big Buys/combined totals and filter/toggle integration. M6 recurring-template exemption remains |
| P0 / 9 | FR-010 | Event labels and event analytics | M5 | Not started | — |
| P0 / 10 | FR-009 | Monthly recurring expense confirmation | M6 | Not started | — |
| P0 / 11 | FR-011 | CSV export | M7 | Not started | — |
| P0 / 12 | NFR-001 | Native, offline, local-only operation | M1–M7 | In progress | M1–M2 local-only Release launch, no account and local deterministic suggestions; network-disconnected device test outstanding |
| P0 / 13 | NFR-002 | Financial calculation consistency and precision | M1–M7 | In progress | M1–M3 exact cents, credit allocation, date boundaries, budget/chart/detail reconciliation and comparison metrics verified; later integration remains |
| P0 / 14 | NFR-003 | Durable and consistent data | M1–M7 | In progress | M1 durable relaunch and actual read-only rollback/retry; M2 populated V1-to-V2 migration verified |
| P0 / 15 | NFR-004 | Native-feeling, adaptive interface | M1–M7 | In progress | M1–M3 iPhone 18 Pro Max light and iPhone 17e dark accessibility-medium UI checks passed, including chart labels and drill-downs |
| P0 / 16 | NFR-005 | Responsiveness and usable empty/error states | M1–M7 | In progress | M1 1,096 synthetic transactions and failed-save feedback verified |
| P0 / 17 | NFR-006 | Small, personal release scope and clean initial ledger | M1–M7 | In progress | M1 clean Release startup verified; M2 reviewed generic seed mappings, private PDF excluded from bundle/Git; M7 device install pending |
| P1 / 1 | FR-012 | Statement image import and review | Future | Deferred | — |
| P1 / 2 | FR-013 | Potential duplicate detection for imports | Future | Deferred | — |
| P1 / 3 | FR-014 | Optional gross-minus-reimbursement entry shortcut | Future | Deferred | — |
| P1 / 4 | FR-015 | Visual PDF spending report | Future | Deferred | — |
| P1 / 5 | FR-016 | Daily analytics | Future | Deferred | — |
| P2 / 1 | FR-017 | Cross-device sync, restore or backup import exploration | Unscheduled | Deferred | — |

FR-017 is an uncommitted longer-term candidate, not an agreed future feature. No P1/P2 item may block initial MVP release. Accounts, shared wallets, bank integrations, historical workbook import, public launch and a web app are outside the agreed scope.

## 5. Functional requirements and acceptance criteria

### FR-001 — Individual expense entry and categories (P0)

**Traces:** PT-002, US-001, INV-001, INV-002. Extended by FR-007, FR-008, FR-010.

Use an accessible single-screen entry form with the following fields. Each purchase creates its own transaction record. Support backdating into previous months and years.

| Field | Behavior |
|---|---|
| Transaction name | Required free text |
| Amount | Required, positive USD, cents precision |
| Date | Required; defaults to the user's current local date; editable |
| Category | Required; suggested when possible, always editable |
| Notes | Optional free text |
| Event | Optional, defaults empty (FR-010) |
| Include in monthly budget | Defaults enabled; exposed for large purchases (FR-008) |

Use these six initial categories, matching the original workbook exactly: **Rent & Utilities, Food, Shopping, Subscriptions, Travel & Adventures, Credits**. The same taxonomy applies to all relevant views. The Credits category follows FR-007's type and allocation semantics. Provide clear Save and Save & Add Another actions. Validate required fields and amount before committing. On save, refresh every affected list and summary automatically. No input should be lost on a recoverable save failure.

- **AC-001.1:** From a fresh app, open quick entry, enter name and a valid amount, accept or choose a category and save one transaction. Date defaults to today; all P0 fields are reachable on the same entry screen.
- **AC-001.2:** Save & Add Another saves exactly one valid transaction and resets the form for another; a backdated transaction belongs to its selected month. Blank required fields, invalid amounts and unsupported precision are rejected with usable feedback.
- **AC-001.3:** All six categories are available as applicable, with consistent names across entry and analytics. Optional notes can be saved or omitted.

### FR-002 — Expense ledger and corrections (P0)

**Traces:** PT-005, US-002, INV-001, INV-007. Integrates FR-008 and FR-010.

The Transactions tab shows a reverse-chronological searchable ledger with name, date, amount, category, event if assigned, and large-purchase or budget-exclusion indication when applicable. Clearly distinguish credit amounts. Support text search by transaction name and combinable date range, category, event and large-purchase filters. Tapping a row opens editable details. Confirm deletion; changes must update all affected calculations immediately. An empty ledger offers a clear Add Transaction action.

- **AC-002.1:** Search returns matching names; combining available filters produces exactly the relevant ledger records. Clearing filters restores the full list. Event and large-purchase filters become available at M5 and M4 respectively.
- **AC-002.2:** Editing a transaction amount, date or category updates the affected summaries and periods; deleting it removes its financial effect. Canceling deletion leaves it intact. Links and derived metadata remain consistent.

### FR-003 — On-device category suggestions (P0)

**Traces:** PT-002, US-001, INV-008, ADR-004.

Apply deterministic local suggestions in this order:

1. Normalize merchant text for matching (case, whitespace and common statement prefixes); retain the original transaction name for display.
2. Suggest the most frequently confirmed category for a known merchant. If tied, prefer the most recently confirmed category (provisional D-016). A corrected category updates the user's local history.
3. Otherwise match a curated merchant-to-category dictionary extracted from the supplied 2026 tracker and augmented with common merchants. Extract generic merchant/category pairs only; remove personal names and non-merchant context. Keep the user's actual ledger empty. Examples: Starbucks and Philz Coffee → Food; Nike, Lululemon and Under Armour → Shopping; Netflix and Spotify → Subscriptions; Uber Trip → Travel & Adventures; Uber Eats → Food.
4. Otherwise apply curated keyword rules with word boundaries and sensible precedence, such as `coffee` and `tea` → Food, avoiding unrelated substring matches.
5. If no useful candidate exists, leave the category unselected and allow manual selection.

User-confirmed history has precedence over bundled rules. The user may always override a suggestion, including ambiguous merchants such as Amazon and Costco. Credit transactions use FR-007. The implementation team may augment the bundled dictionary using public merchant information; runtime categorization is offline.

- **AC-003.1:** A fresh installation suggests Food for known coffee/tea examples, Shopping for the named apparel merchants and different categories for Uber Eats and Uber Trip. The seed data includes reviewed workbook-derived mappings.
- **AC-003.2:** A user's most frequently confirmed category for a merchant overrides seeded and keyword results after repeated manual categorization. A never-seen unrelated name remains selectable without a forced category. Suggestions work in airplane mode.

### FR-004 — Monthly overall budget and history (P0)

**Traces:** PT-003, US-003, INV-002, INV-003, INV-004.

Each calendar month has one overall USD budget. On initial use, the user sets a positive amount; there is no historical workbook amount prefilled. The next month defaults to the preceding effective budget, and any month can be overridden independently. Preserve effective historical budgets. Changing an earlier budget does not change later established budgets. Do not carry unused money forward. No category budgets. The budget always reflects the budget-counted net spend from INV-003.

Display remaining balance, including a negative balance, exact utilization percentage and a bounded progress bar. Green below 80%, amber from 80% through 100%, red over 100%. Use bold red balance and a red-tinted alert/card when over budget. If no budget is configured, offer Set Budget and omit the percentage until a positive budget exists.

- **AC-004.1:** For a $5,300 budget and $3,640 included net spending, remaining is $1,660. At $5,640 included net spending, remaining is −$340 and the budget card is styled as over budget. The progress state changes at the agreed thresholds, including exactly 80% and 100%.
- **AC-004.2:** Create and override budgets in several months; history persists and remains independently editable, the next month defaults to the prior effective budget, and unused money is not rolled over. Missing/zero budget does not produce invalid utilization.

### FR-005 — Overview, spending breakdown and drill-down (P0)

**Traces:** PT-001, US-003, US-004, INV-003, INV-004. Integrates FR-004, FR-008, FR-009.

Default to the current calendar month, with easy historical month navigation. Screen order:

1. Month selector.
2. Budget summary (budget, net budget-counted spend, remaining, utilization and progress state).
3. Donut/pie chart for spending by category.
4. Category totals sorted by net spending, with chart-consistent percentages or values.
5. Weekly spending bars for the selected month; display only transactions within that month, even for Sunday–Saturday weeks that cross its boundary.
6. Recent transactions for the selected month.

Show the recurring confirmation queue (FR-009) without displacing the primary budget summary. Use category net amounts after allocated credits. Report negative categories and unallocated credits explicitly in accompanying values; donut uses positive drawable amounts only, clearly labels its percentage basis and shows a zero/empty state when appropriate (provisional D-018). Tapping a chart segment or category row opens a detail modal with category total, matching transactions and category-specific graphs/trends. Use FR-008's shared analytics inclusion control.

- **AC-005.1:** With synthetic records across months, the selected month's ordered view shows budget, correctly attributed category breakdown/totals, weekly bars and relevant recent expenses. Previous and empty months are usable.
- **AC-005.2:** Tap Food in the chart; verify the modal lists relevant Food expenses/allocated credits and shows matching category totals and trend graphs. Editing a Food expense updates Overview, modal and Trends without relaunch.
- **AC-005.3:** Unallocated and negative net credits are visibly reconciled with total spending; the donut has no invalid slices or percentages and handles zero spend without misleading data.

### FR-006 — Historical spending trends (P0)

**Traces:** PT-001, US-004, INV-003, INV-004. Integrates FR-005 and FR-008.

The three primary visualizations are the monthly breakdown (FR-005), a stacked monthly bar chart showing spending composition, and category-specific spending bars at weekly or monthly intervals.

Filters:

- Time range: year-to-date, 3, 6, 12 months and a custom positive number of months ending with the current or selected reference month.
- Category: all or an individual category.
- Aggregation: weekly or monthly.
- Include excluded expenses (FR-008).

Tapping a bar opens corresponding period transactions and analytics. Represent empty periods as zero. Clearly identify partial current periods and share selected filters across charts as applicable. Weekly boundaries are Sunday–Saturday, including cross-month weeks; selected range limits contributing dates. After the primary charts, add average monthly spending per category, prior-month percentage change, YTD and same-elapsed-period previous-month comparison. Use the same filters and distinguish partial data; unavailable percentages with a prior zero denominator are displayed clearly. These auxiliary metrics follow the core charts in sequencing.

- **AC-006.1:** With records spanning several months and an empty period, adjust category, time range and weekly/monthly aggregation. Bars, totals and zero periods reconcile with the ledger, including a Sunday–Saturday week spanning month end.
- **AC-006.2:** Tapping any available bar opens the transactions and relevant analytics for that exact period and filter; changes to ledger entries are reflected in all views.
- **AC-006.3:** Auxiliary metrics reconcile with the underlying period/category selections, label partial periods and gracefully handle zero denominators.

### FR-007 — Credits and reimbursements (P0)

**Traces:** PT-003, US-002, INV-002, INV-003, INV-005.

A purchase is an outgoing amount; a refund, card benefit or reimbursement is an incoming offset. Record the original purchase and separately recorded credits when gross amounts are known. The user may also record an already-net expense when that is the amount they intend to track. Credit card bill payments are transfers outside expense totals.

Separate credit entry uses the Credits category and a positive amount input with negative ledger effect. Allow optional association to an original purchase or an offset category. Credits reduce net spending in the chosen category. Unallocated credits still reduce overall net spend and are shown separately in summaries; the user may allocate them later. Linked credits inherit budget treatment and event association by default; the event can be changed. Use the credit's own recorded date for financial period attribution (approved D-015). Apply its offset category even when it falls in another period. If a purchase is already entered as net, a separate offset for the same reimbursement must not be applied twice. The app cannot automatically infer an unrecorded reimbursement.

- **AC-007.1:** A $200 Shopping purchase plus $75 associated credit results in $125 net Shopping spend and $125 budget consumption; a $120 dinner plus $80 reimbursement results in $40 net Food spend. Credit rows remain visible with negative effect.
- **AC-007.2:** An unallocated credit lowers overall net spending and is clearly displayed; allocating it later changes the category breakdown without changing aggregate net spend. A credit entered in a later month follows D-015 consistently. Bill payments are never counted as credits.
- **AC-007.3:** A credit linked to a budget-excluded purchase is excluded from budget-counted net by default and included in all-spending net. An already-net purchase without a separate credit contributes its entered amount once. Edits and deletion recalculate safely without dangling associations or duplicated offset effects. Deleting a purchase retains its linked credits and category allocation, clears the link, and explains this effect in the deletion confirmation.

### FR-008 — Large purchases, exceptions and combined spending (P0)

**Traces:** PT-003, PT-005, US-005, INV-003, INV-005, INV-006.

A purchase with original gross amount greater than $500 is large unless exempt. Exactly $500 is not large. Classify using gross before separate credits. For an already-net manual entry where no original gross is available, classify using the recorded purchase amount (provisional D-020). Rent is exempt by default. Make the exemption mechanism extensible, with exemptions available for other large recurring costs through templates and an appropriate expense-level treatment. Do not exempt all recurring transactions automatically.

Use a subtle large-purchase indicator on relevant expenses. Large purchases count toward the monthly budget by default. The add/edit flow can explicitly exclude an exceptional large purchase from budget calculations. Excluded transactions remain in the ledger and combined spending analytics. Exemption and budget inclusion are separate attributes.

Provide an **Include excluded expenses** toggle on spending analytics, including category and event views. Default off for budget-oriented analytics; toggling affects displayed spending analytics, never stored inclusion choices or the budget hero. The Big Buys tab lists nonexempt purchases above threshold, shows month/category insights, identifies budget-excluded ones and provides a separate combined all-spending view. Navigate to transaction details to change inclusion. Count each purchase/credit once; included large purchases are already part of budget-counted spending.

- **AC-008.1:** $500 is not large; $550 is large even with a $75 credit; qualifying rent is exempt and an explicitly exempt recurring item is not large. A $650 discretionary shopping expense remains budget-included by default.
- **AC-008.2:** Exclude a $6,000 ring purchase. It remains visible in the ledger, large-purchases view and all-spending total, while budget-counted spend excludes it. Re-enable inclusion and verify the amount is counted exactly once, including its linked credit treatment.
- **AC-008.3:** The inclusion toggle alters eligible chart and detail totals only, preserves the Overview budget hero and does not mutate transactions. Large purchase month/category insights and combined spending match the filtered ledger.

### FR-009 — Monthly recurring expense confirmation (P0)

**Traces:** PT-002, US-007, INV-006, INV-007.

Provide local monthly recurring templates with name, category, suggested most-recent amount, and a large-purchase exemption setting (rent exempt by default). Support add, edit and deactivate. On a new month, an actionable Overview card reminds the user of pending items. Confirm individually or in a batch, changing amounts and intended date before confirming; resulting dates must belong to the confirmation month. Event and notes are optional during confirmation. Pending items have no financial effect. Each template can have at most one confirmed ledger occurrence per calendar month and repeat actions are idempotent. Allow skipping a month without deactivating the template. Template changes are prospective; created transactions remain ordinary independently editable ledger entries.

- **AC-009.1:** In a new month, pending templates with expected amounts appear in the queue but do not change budget/trends. Adjust a variable amount and confirm; exactly one correct transaction is created in that month.
- **AC-009.2:** Batch confirmation or retry does not duplicate occurrences, confirmed and skipped items are distinguishable, and changing/deactivating a template does not retroactively change prior entries. Next month's pending amounts reflect the latest confirmed value.

### FR-010 — Event labels and analytics (P0)

**Traces:** PT-001, US-004, US-006, INV-001, INV-003.

Associate zero or one event with an expense, across any ordinary categories and months. Create an event directly from expense entry; select, clear or change an existing event. Provide event detail from Transactions/event filter, displaying inferred earliest-to-latest transaction date, net spending, breakdown using core categories and all related transactions. Event totals overlap monthly totals intentionally. An expense continues to participate in its original month's budget according to its inclusion state. Use the FR-008 toggle for event analytics while keeping the full event ledger accessible. If an event has no remaining transactions, show an informative empty view, without invented dates.

- **AC-010.1:** Create Italy Trip in entry; assign several expenses across dates and categories, change or remove an assignment, and verify that each expense has zero or one event. The event filter finds precisely its linked transactions.
- **AC-010.2:** For a trip spanning two months, event net spending, category totals and date range reconcile with its ledger and credit associations. Individual month budgets still account for those entries and excluded entries follow FR-008's analytics control. Removing the last expense shows an empty event state.

### FR-011 — CSV export (P0)

**Traces:** PT-005, US-008, INV-001, INV-002.

Expose native iOS sharing of a UTF-8 CSV ledger for Files or AirDrop. Include all transactions by default, one row per transaction, with a header, correct CSV escaping (commas, quotes and newlines), ISO 8601 dates and decimal USD amounts. Purchases have positive amounts; credits are negative. Preserve actual ledger values and flags, including existing linked credit rows. A selected date-range export is optional if straightforward; CSV import is outside P0.

Suggested column contract (names can be refined as an implementation detail while preserving these data):

`date,transaction_name,amount_usd,type,category,offset_category,event,notes,is_large_purchase,large_purchase_exempt,included_in_budget,linked_expense_id,transaction_id`

- **AC-011.1:** Export a ledger with purchases, credits, events, non-ASCII text, commas, quotes and notes containing newlines. A standard CSV parser reads exactly one row per transaction with no data loss, correct signs, dates, categories and links/flags sufficient to recalculate budget-counted and all-spending totals.
- **AC-011.2:** Native share sheet opens with a valid CSV file; save to Files or AirDrop on accessible hardware. An empty ledger produces a valid header-only file.

### FR-012 — Statement image import (P1)

**Traces:** US-009, INV-001, INV-005. Deferred by D-012.

Select one or multiple screenshots and extract each transaction's date, name and amount. Locally suggest its category and present a review list. Users may correct names, amounts, dates, categories, events and inclusion, omit rows and approve selected charges as ordinary ledger transactions. Distinguish purchases, merchant refunds/benefits and card bill payments. Use individual dates for statements spanning months or years. Supplied screenshots illustrate different issuer layouts, wrapped merchant information, summary totals, payments and credits. Design for these examples and mark uncertain/missing information for user review; no silent insertion.

- **AC-012.1 (proposed P1):** Import representative screenshots from both provided formats; show transaction candidates with correct individual dates, amounts and signs, ignoring summaries/transfers. Correct a candidate and exclude another, then approve only selected valid entries; resulting ledger and analytics reconcile.

### FR-013 — Potential duplicate detection (P1)

**Traces:** US-009, INV-007. Depends FR-012.

During statement review, flag likely duplicates using normalized merchant, date and amount. Let the user decide; same-day identical legitimate purchases can coexist. Avoid automatic destructive deduplication.

- **AC-013.1 (proposed P1):** A likely match to a previously logged purchase is flagged, while two genuine same-day purchases can still be approved individually. Repeated approval of the same import attempt does not inadvertently insert previously confirmed rows again.

### FR-014 — Gross-minus-reimbursement entry shortcut (P1)

**Traces:** PT-002, PT-003, INV-005. Extends FR-007.

Optional entry shortcut for gross amount minus reimbursement/credit, preserving intelligible net spending and avoiding duplicate subtraction. The eventual UI and record representation are open for design once P1 begins.

- **AC-014.1 (proposed P1):** Enter $120 gross and $80 offset in the shortcut; analytics reflect $40 net exactly once and the recorded amounts are understandable in the ledger.

### FR-015 — Visual PDF report (P1)

**Traces:** PT-005, US-008. Extends FR-011 and FR-006.

Export a selected month's or year's polished spending report with budget summary, graphs and trend insights, suitable for Files or AirDrop. CSV remains the P0 data archive.

- **AC-015.1 (proposed P1):** Generate a selected-period PDF with accurate totals and readable chart labels, view it on iPhone and share it to Files or a Mac; its period and inclusion basis are explicit and figures reconcile with app analytics.

### FR-016 — Daily analytics (P1)

Extend the trend aggregation choices to daily data, retaining the existing filter and drill-down semantics.

- **AC-016.1 (proposed P1):** Select a daily interval; displayed day totals, zero days and drill-downs match the ledger.

### FR-017 — Cross-device sync, backup import or restore exploration (P2 candidate)

**Status:** Deferred / uncommitted. Future discovery item to evaluate retaining data across devices or reinstalls. Any commitment requires a new product decision and an ADR addressing local-first operation, privacy, restore semantics and conflicts. Acceptance criteria to be defined only after scope is approved.

## 6. Non-functional requirements

All P0. These apply throughout the implementation; each milestone validates the relevant portions, and M7 confirms the integrated release.

### NFR-001 — Native offline operation

**Traces:** PT-004, ET-003, INV-008, ADR-001, ADR-002.

Native iPhone app, personal use, independent local data per installation, no account required, no network dependency for P0 and no transmission of financial data. Support local iOS sharing for intentional user exports.

- **AC-101.1:** On a device or simulator with network disabled, launch, enter and edit expenses, get suggestions, inspect budgets/trends, confirm recurring items and prepare a CSV locally. No account, external service or network request is required for these operations.

### NFR-002 — Precision and coherent calculations

**Traces:** ET-001, INV-002, INV-003, INV-004, ADR-003.

Use exact decimal monetary representation (e.g., integer cents) and explicit calendar/date semantics. One authoritative implementation of net spending, category allocation, budget exclusion and period filtering feeds all calculations. Do not rely on rounded display values for downstream computations.

- **AC-102.1:** Exercise fractional-dollar arithmetic, credits, exclusions, category allocation, week/month/year boundaries and zero spend. Every screen that describes the same financial basis and period returns identical totals; CSV reconstructs those totals exactly to the cent.

### NFR-003 — Durability and consistent state

**Traces:** ET-004, INV-007, ADR-002.

Persist transactions, monthly budgets, events, recurring templates and occurrence state in durable local storage. Store stable identities and relationships; ensure save and recurring confirmation are atomic. Retain data after termination and relaunch. Handle partial failures and repeated operations without inconsistent state. Use a migration-capable approach so routine incremental development does not require users to erase their expenses.

- **AC-103.1:** Create and edit representative records, terminate and relaunch, and verify all financial and related records persist with accurate totals. A failed save or confirmation does not leave partial or duplicated records; retry safely. Verify any schema migration on an existing populated store if a migration is introduced.

### NFR-004 — Native-feeling adaptive presentation

**Traces:** PT-001, PT-002, ADR-001.

Use four main tabs (Overview, Trends, Transactions, Big Buys) and a prominent quick-add action from the main screens. Draw inspiration from Apple Health's readability, colorful charts and rounded cards while delivering a distinct expense-tracking UI with native iOS interaction conventions. Cards adapt to their content, with readable text, consistent category colors and sufficient contrast. Support system light and dark appearance. Use labels, amounts and status text so color is not the only signal. Accommodate small iPhones and Dynamic Type where applicable; keep charts and data controls accessible.

- **AC-104.1:** Inspect all four tabs, entry, details and key charts in light and dark appearance and at a representative larger text size. Primary actions and financial values remain visible/readable without clipping or overlapped cards. Verify budget status and chart categories are identifiable without relying solely on color.

### NFR-005 — Responsive and usable flows

**Traces:** PT-002, ET-002.

Manual entry and filter interactions should be responsive for a personal ledger with at least a year's representative data. Provide feedback during saves or longer computations, actionable validation/error messages, and meaningful empty states. No specific latency SLA is prescribed for the MVP; prioritize observed usability.

- **AC-105.1:** With an empty ledger and a synthetic year's representative entries, navigate, search, filter and save without avoidable blocking or lost inputs. Exercise invalid entries, zero-data charts and an interrupted or failed save; the user can understand and recover from the state.

### NFR-006 — Personal-use release boundary

**Traces:** PT-004, D-007, D-008.

The app starts with an empty transaction ledger. Bundled merchant mappings and categories are seed resources, not user financial history. The owner intends to install on their own iPhone and perhaps a few friends' iPhones via their Mac. Do not require commercial deployment, App Store publication, accounts, shared data, cloud infrastructure or historical migration to achieve the MVP.

- **AC-106.1:** Clean installation contains the six categories and available suggestion resources, with no workbook transactions or personal history; document the applicable local build/run path and verify launch without public distribution or cloud setup.

## 7. Domain invariants

These rules apply to every feature and form the stable financial contract. Later changes to business meaning require a decision record, affected AC updates and explicit owner approval.

| ID | Invariant | Protected by / tests |
|---|---|---|
| INV-001 | Each intentional transaction has a distinct stable identity. Each transaction has one category and zero or one event. Events overlay category and month analytics and do not introduce additional ledger entries. | FR-001, FR-002, FR-010, FR-011; AC-001.2, AC-010.1, AC-010.2 |
| INV-002 | USD amounts are exact to cents. Purchases have positive effect on spending; credits have negative effect. Never use display-rounded values as source data. | FR-001, FR-007, NFR-002; AC-007.1, AC-102.1 |
| INV-003 | Budget-counted net spend = sum of included purchases minus included credits. All-spending net = sum of all purchases minus all credits. Remaining = effective monthly budget minus budget-counted net; utilization = budget-counted net ÷ positive effective budget. A saved inclusion choice controls budget calculations. Every eligible record contributes once to a given view. Category offsets are allocated once; totals also account for unallocated credits. | ADR-003, FR-004–FR-008, FR-010; AC-004.1, AC-007.1, AC-008.2, AC-008.3, AC-102.1 |
| INV-004 | Calendar date determines spending periods. Weeks begin Sunday; calendar months and years follow local date semantics. A view's selected date range clips contributing records and drill-downs use identical bounds. Each calendar month has its own retained effective budget. | FR-004–FR-006, NFR-002; AC-004.2, AC-006.1 |
| INV-005 | Credits and exceptional purchases do not destroy historical records. No double subtraction or double inclusion. Budget-excluded purchases and eligible linked credits are retained for the combined all-spending view. Credit card bill payments do not represent spending. | FR-007, FR-008; AC-007.1–AC-007.3, AC-008.2 |
| INV-006 | Large-purchase classification is gross amount > $500 and no exemption; budget inclusion is independent. Editable recurring exemptions cannot silently exempt every recurring expense. Pending recurring instances affect spending only after confirmation. | FR-008, FR-009; AC-008.1, AC-009.1 |
| INV-007 | Edits, deletes, confirmation retries and imports must not create unintended duplicate effects or dangling associations. At most one confirmed occurrence for each active recurring template/month. A persistent store must remain consistent across restarts and recoverable failures. | ADR-002, FR-002, FR-009, FR-013, NFR-003; AC-002.2, AC-009.2, AC-103.1 |
| INV-008 | All P0 financial processing, storage and category suggestions work on-device. Confirmed personal category history takes precedence over bundled rules; users control the final category. | ADR-001, ADR-004, FR-003, NFR-001; AC-003.2, AC-101.1 |

## 8. Decisions and architecture

### 8.1 Product decision history

Approved = directly established by the owner in discovery or subsequent explicit approval. Proposed = specification-level implementation assumption or choice from the draft that was not individually decided by the owner. Superseded = retained history, no active contract. The owner reviewed v1.0 favorably and requested traceability; this is recorded without treating every previously proposed edge-case convention as individually approved. Retain subsequent changes here rather than silently rewriting history.

| ID | Status | Decision and rationale | Affected contracts |
|---|---|---|---|
| D-001 | Approved | Primary goals are spending visibility/trend analysis and a comprehensive record. Fast entry supports better data. | PT-001, PT-002, FR-001, FR-005, FR-006 |
| D-002 | Approved | Use workbook categories exactly. Maintain separate individual transactions. | FR-001, INV-001 |
| D-003 | Approved | Overall monthly budget only, from available salary; prior effective amount is the next monthly default, independent historical overrides, no unused carryover. | FR-004, INV-004 |
| D-004 | Approved | Net out-of-pocket spending governs budget and category analysis. Allocate card benefits and reimbursements to relevant spending. Manual net logging is allowed. | FR-007, INV-003 |
| D-005 | Superseded by D-006 | Early design had large purchases in a separate section, excluded from regular budget by default (matching the spreadsheet). | FR-008 |
| D-006 | Approved | Use the ordinary entry flow, classify purchases above $500 on original amount, include in budget by default and allow omission for exceptional costs (e.g., ring or couch). Rent is exempt and exemptions are extensible. Keep large-purchase insights and combined spending separately; analytics inclusion toggle does not change saved settings. | FR-008, INV-005, INV-006 |
| D-007 | Approved | Native iOS; small audience, potential personal device installations. No web app for MVP. | PT-004, NFR-001, NFR-006, ADR-001 |
| D-008 | Approved | Entirely local storage and empty production ledger. Historical workbook is a reference for categories and merchant classification, not a transaction import. | FR-003, NFR-001, NFR-006, ADR-002, ADR-004 |
| D-009 | Approved | Category suggestions use most frequently confirmed category plus bundled merchant/keyword rules offline. | FR-003, INV-008 |
| D-010 | Approved | Events initially discussed as P1, then promoted into P0: optional single event per expense, create in entry, use same categories and display trip/event dates and analytics. | FR-010, INV-001 |
| D-011 | Approved | Remember recurring monthly costs; confirm variable amounts before they affect spending; support extensible large-purchase exemption. | FR-009, INV-006, INV-007 |
| D-012 | Approved direction | P0 focuses on manual entry; statement scanning was an early P0/P1 candidate and is now deferred to P1 along with duplicate warnings, optional reimbursement shortcut and daily analytics. | FR-012, FR-013, FR-014, FR-016 |
| D-013 | Approved | CSV ledger export for P0. A polished PDF showing graphs and insights is P1. Supersedes the earlier suggestion of PDF as a possible P0. | FR-011, FR-015 |
| D-014 | Approved | Four tabs, Overview order in FR-005, Apple Health-inspired colorful rounded cards, appropriately sized contents, light/dark, category modals, weekly/monthly filters, YTD and custom month range. Budget states green/amber/red. Weeks begin Sunday. | FR-004, FR-005, FR-006, NFR-004, INV-004 |
| D-015 | Approved (v2.1, owner Dec. 30, 2026) | Attribute refunds to their recorded credit date even if the purchase occurred in a prior month; allocate to the related category. Linked credits default to linked budget/event treatment. | FR-007, AC-007.2, AC-007.3, INV-005 |
| D-016 | Proposed (v1.0; reversible) | Break equal merchant category history counts with the most recent confirmed category; leave unknown category unselected. | FR-003, AC-003.2 |
| D-017 | Approved (v2.1, owner Dec. 30, 2026) | Represent separately recorded credits as Credits ledger rows with optional offset category or link; support already-net manual entry. Unallocated credits reduce overall net spending. Supports D-004 without requiring the P1 shorthand. | FR-007, AC-007.1, AC-007.2 |
| D-018 | Proposed (v1.0; reversible) | Donut slices represent positive net category amounts; show negative and unallocated credits alongside the chart because the chart cannot depict them as conventional slices. Label the denominator. | FR-005, AC-005.3, INV-003 |
| D-019 | Proposed (v1.0; reversible) | Recurring reminders use an in-app monthly confirmation queue with individual/batch confirmation and ability to skip. No separate OS notification dependency for MVP. | FR-009, AC-009.1, AC-009.2 |
| D-020 | Proposed (v2.0 clarification; reversible) | Apply large threshold to recorded amount if user intentionally enters only net and original gross is unavailable. If gross is known, always use it per D-006. | FR-008, AC-008.1, INV-006 |
| D-021 | Approved (owner Dec. 30, 2026) | Name the ledger Transactions and the generic entry action Add Transaction; show purchases as positive and credits/refunds as negative amounts. | FR-002, FR-007, NFR-004 |
| D-022 | Approved (owner Dec. 30, 2026) | Preserve later established budgets when earlier months are edited. | FR-004, AC-004.2, INV-004 |
| D-023 | Approved (owner Dec. 30, 2026) | On purchase deletion, retain associated credits and allocation, clear links, and explain this in confirmation. | FR-002, FR-007, AC-007.3, INV-007 |
| D-024 | Approved direction (owner Dec. 30, 2026) | Target recent iOS versions; owner uses iPhone 18 Pro Max on iOS 27.2.1. Initial minimum iOS 27.0 selected for compatibility. | NFR-001, ADR-001 |
| D-025 | Approved direction (owner Dec. 30, 2026) | Shorten the Large Purchases tab label to Big Buys for compact navigation. The screen title remains Large Purchases. | FR-008, NFR-004 |

D-012 is the recorded product direction for P0 sequencing, informed by the owner's willingness to defer scanning complexity and subsequent agreement with the drafted PRD. Review these deferred designs when P1 starts.

### 8.2 Architectural decision records

Each record gives the context, approach, alternatives, rationale, trade-offs and affected contracts. Approved direction expresses a settled owner-level choice; Proposed technical decisions are subject to validation by the implementing agents within that direction. Agents may select alternatives for a Proposed ADR if its requirements/invariants are preserved. Record the selected approach and rationale before relying on it. A change requiring new scope, goals, assumptions or acceptance criteria requires owner approval.

#### ADR-001 — Native iPhone application and presentation

**Status:** Approved product direction (D-007, D-014); SwiftUI selected for iPhone, minimum iOS 27.0; Xcode MCP build-for-testing passed on iPhone 18 Pro Max simulator (iOS 27.3).

- **Context:** Personal expense capture on iPhone, native interaction, local use, and rich charts.
- **Selected approach:** Native iOS app, preferably SwiftUI with native charting and system components where suitable.
- **Alternatives:** Responsive web app/PWA, cross-platform UI, UIKit-only implementation.
- **Rationale:** Direct native interaction and local sharing fit the owner's preferred device and MVP audience. SwiftUI can reduce UI boilerplate and supports adaptive appearance.
- **Trade-offs:** iOS-specific implementation and device distribution constraints; native chart behavior and accessibility must be tested.
- **Affects:** NFR-001, NFR-004, NFR-006, FR-001, FR-005, FR-006, FR-011; protects INV-008.

#### ADR-002 — Durable local persistence

**Status:** Approved local-only direction (D-008); SwiftData selected. M1 persistence and recovery passed. M2 schema V2 adds an optional purchase-category confirmation timestamp; a lightweight migration on a populated V1 store passed, retaining transaction IDs, amounts, notes, credit links, inclusion and monthly budgets. M4 schema V3 adds an optional expense-level large-purchase exemption override. The populated V1-to-V3 and V2-to-V3 migration tests passed, preserving prior identities, category history, links, budget treatment and budgets.

- **Context:** Durable transactions and related records without accounts, server storage or cloud sync.
- **Selected approach:** A native, migration-capable durable local database, preferably SwiftData if compatible with the chosen deployment target. Use atomic writes for transaction creation and recurring confirmation.
- **Alternatives:** Core Data, SQLite-backed persistence, flat JSON files, cloud backend.
- **Rationale:** Structured relationships and transactions support editing, stable identity, reliable recurring occurrences and future incremental changes. Local persistence meets personal-use privacy and offline scope.
- **Trade-offs:** Requires relationship and migration handling. Local-only installation has no automatic cross-device sync or restore guarantee. Keep a simple schema and prove persistence rather than introducing speculative synchronization.
- **Affects:** NFR-001, NFR-003, FR-001, FR-002, FR-004, FR-007–FR-011; protects INV-001, INV-007, INV-008.

Logical data requirements (not mandatory implementation class names): a transaction with stable ID, date, original amount, kind/category, optional credit association/allocation, event, notes, inclusion and exemption; budget keyed by month/year; event stable ID/name; recurring template and monthly occurrence state; bundled merchant rules and derived or stored user history.

#### ADR-003 — Centralized financial aggregation

**Status:** Shared calculation model using integer cents selected for M1; financial contract approved through D-003, D-004, D-006 and D-014.

- **Context:** Multiple charts, ledger filters, budget summaries, recurring confirmation and exports must agree, including across time windows and exclusions.
- **Selected approach:** One shared calculation/query model, using exact cents or equivalent decimal values and consistent day/week/month range construction. Keep financial computation testable independently of the UI.
- **M3 implementation conventions (core integrated validation passed):** `SpendingSelection` applies identical eligibility, category attribution and clipped inclusive dates to summaries and drill-downs. Overview uses the full selected calendar month; Trends uses the current month through today and full historical months. Weekly buckets start Sunday. Monthly averages include zero and partial months; current/previous and YTD comparisons use explicitly labeled date windows with the same category and budget inclusion selections. Same-elapsed comparisons clamp to the prior month end; percentage change uses the magnitude of the prior net amount and is unavailable for a zero denominator. D-018 remains provisional.
- **Alternatives:** Each view computes its own totals; in-database aggregations; cached/precomputed financial summaries.
- **Rationale:** Central semantics reduce inconsistent totals and make financial edge cases directly testable. Native storage queries may be used underneath if they preserve the same contract.
- **Trade-offs:** A shared model requires coordinated signatures for common filters. Avoid prematurely caching or introducing a general financial engine unless observed performance calls for it.
- **Affects:** FR-004–FR-010, FR-011, NFR-002; protects INV-002–INV-006.

#### ADR-004 — Deterministic offline categorization

**Status:** Approved on-device direction (D-009); M2 implementation uses ledger-derived confirmation history and bundled deterministic rules. D-016 remains the provisional tie convention.

- **Context:** Suggest categories for new and recurring merchants while keeping the workflow local and understandable.
- **Selected approach:** User-confirmed frequency history, backed by normalized workbook-derived merchant rules and keyword patterns, with manual override. M2 derives one vote from each saved purchase, with an optional confirmation timestamp added in schema V2. Purchase name/category corrections update that same vote; deleting a transaction removes its vote, and credits never contribute. Pre-M2 records without a confirmation timestamp use recorded-day order as a legacy fallback; newly confirmed records rank ahead of legacy records in a tie. Exact normalized history takes precedence; merchant rules match the longest leading merchant phrase at a word boundary, followed by prioritized whole-word/phrase keyword rules. Manual choices are retained while the name is being edited.
- **Seed review:** The owner provided the private PDF in the project directory. Reviewed the twelve category-formatted monthly sections (PDF pages 1–11 and 25), extracting generic merchant/category labels only. Curated 170 workbook merchant/alias entries plus 40 common names and aliases; excluded personal names/context, raw dates, amounts, budgets, credit rows and historical transactions. The source PDF is excluded from Git and the app target; the only bundled catalog is the curated Swift mapping.
- **Alternatives:** External LLM/API, local machine-learning classifier, manual category selection alone.
- **Rationale:** Existing workbook provides practical seed classifications; deterministic matching and history are inexpensive, explainable and available offline.
- **Trade-offs:** Ambiguous or unfamiliar merchants still need manual selection, and seed mappings need review. Future ML can be evaluated if actual suggestion quality warrants it.
- **Affects:** FR-003, NFR-001, NFR-006; protects INV-008.

## 9. Implementation milestones and acceptance gates

Sequence follows dependency order, not priority rank. M1 is the first independently usable ledger and budgeting increment; later milestones extend the same records. M3 precedes M4 intentionally: prove the analytics against budget-counted records, then integrate exclusions. Requirements spanning milestones are verified only when all of their ACs pass. During any milestone, validate the relevant NFRs and existing app paths. A future scope expansion requires a new milestone ID or an explicit scope revision to an existing milestone; preserve the original history.

### 9.1 Milestone register

| ID | Objective | Requirements | Dependencies | Status | Gate/evidence |
|---|---|---|---|---|---|
| M1 | Local ledger, net spending and monthly budgets | FR-001, FR-002 (base), FR-004, FR-007; NFR-001–NFR-006 (base) | None | Verified | M1 base simulator/local-only gate passed; 19 distinct tests pass across isolated invocations, Release build and adaptive UI verified. Aggregate XCUI runner instability and actual disconnected-network device check documented in §11 |
| M2 | Fast and useful expense entry | FR-003; FR-001 and FR-002 regression | M1 | Verified | Reviewed curated seed, deterministic suggestions and correction history; 26/26 distinct tests pass across isolated Xcode runs, populated V1 migration and Release build pass. Actual disconnected-device validation remains documented in §11 |
| M3 | Spending overview and trends | FR-005, FR-006 (core and auxiliary metrics); NFR-002, NFR-004 | M1, M2 | Verified | 35 distinct tests passed (27 unit/storage, 7 isolated UI on iPhone 18 Pro Max, 1 dark/accessibility-medium chart UI on iPhone 17e). Xcode MCP BuildProject and Release build passed; fixture-free startup and chart rendering inspected. See §11 |
| M4 | Large purchases and exclusion control | FR-008; FR-001, FR-002, FR-005–FR-007 integration | M3 | Verified | 40 distinct tests pass (30 unit/storage and 10 UI across isolated invocations on iPhone 18 Pro Max and iPhone 17e). M4 exclusion/combined and all M1–M3 UI regression cases pass, V3 migration and Release startup/build pass; dark/accessibility-medium Big Buys inspected. See §11 |
| M5 | Events and event analytics | FR-010; FR-001, FR-002, FR-005–FR-008 integration | M4 | Not started | — |
| M6 | Recurring monthly confirmation | FR-009; FR-004, FR-007, FR-008 integration | M5 | Not started | — |
| M7 | Export and integrated MVP validation | FR-011, all P0 requirements and NFRs | M1–M6 | Not started | — |

### M1 — Local ledger, net spending and monthly budgets

**Objective/scope:** Establish a functional offline iPhone build, durable financial data model, basic entry/edit/delete/search/date-category filtering, credit recording and monthly budget status. Decide the concrete persistence and calculation implementation within ADR-001–ADR-003. Add extension-ready data fields/relationships for later requirements only as needed. Dependencies: none. Contracts: FR-001, FR-002 (base), FR-004, FR-007; NFR-001–NFR-006 where applicable. Event, large purchase controls and other future AC portions are validated in later milestones.

**Automated behavioral tests:** Required/invalid input, backdating, cent arithmetic, linked and unallocated credits, net category totals, budget progress thresholds, monthly override/history, save/relaunch, edit/delete recalculation and persistence relationships. Cover AC-001.1–AC-001.3, AC-002.1–AC-002.2 (base records), AC-004.1–AC-004.2, AC-007.1–AC-007.3 (except exclusion-specific behavior), AC-102.1 and AC-103.1, using the provisional conventions when applicable.

**Integration validation:** Fresh install with empty ledger, configure budget, log purchase and credit, edit and backdate, search and delete, then relaunch and verify exact remaining balance and stored history. Run locally/offline with no account. Demonstrate the native entry navigation and basic styling.

**Practical user scenario:** $200 Shopping expense and $75 benefit; the user sees $125 net and can correct an input without rebuilding the app. Budget and entries survive restart.

**Definition of done / approval:** Build and behavioral tests pass and UI path works; storage choice and consequential decisions recorded; AC evidence attached. Agent may progress to M2 after passing the gate, with any material unresolved assumption escalated under §2.4/§10. FR-001, FR-002 and FR-007 remain in progress if later milestone AC portions are outstanding.

### M2 — Fast entry and category suggestions

**Objective/scope:** Deliver end-to-end quick capture with bundled merchant rules from the workbook, keyword rules, user-confirmed history, manual override, save-and-add-another and usable feedback. Dependencies: M1. Contracts: FR-003, FR-001, NFR-001, NFR-005, NFR-006; ADR-004.

**Automated behavioral tests:** Known merchant and word-boundary matching, Uber Eats versus Uber Trip, most-frequent personal override, tie behavior (D-016), unknown merchants, corrections and normalized forms; confirm seed resources retain no personal transaction history. Validate AC-003.1–AC-003.2 and applicable AC-001.1–AC-001.3.

**Integration validation:** Add several expenses via normal form, correct one merchant category repeatedly, confirm the next suggestion adapts, verify ledger and budget totals, relaunch offline and repeat.

**Practical user scenario:** Log a coffee, clothing purchase and unfamiliar merchant in one short session without navigating away between entries.

**Definition of done / approval:** Category seeds reviewed, suggestion precedence verified, regular entry and budget flows pass M1 regression. Agent may progress when evidence is recorded. Escalate rule/data changes only if they require modifying the agreed product contract.

### M3 — Overview and historical trends

**Objective/scope:** Deliver the agreed Overview order, donut/category breakdown, weekly bars, stacked monthly chart, category trend graphs, time/category filters, drill-down and auxiliary metrics after core charts. Dependencies: M1, M2. Contracts: FR-005, FR-006, FR-004, NFR-002, NFR-004, NFR-005.

**Automated behavioral tests:** Category and credit aggregation, donut zero/negative handling, cross-month Sunday–Saturday buckets, filtered YTD/custom ranges, zero periods, same-elapsed-month comparison, partial-month metrics, date-limited drill-down, prior zero denominator; validate AC-005.1–AC-005.3 and AC-006.1–AC-006.3 except later exclusion integrations.

**Integration validation:** Seed synthetic records over multiple months, navigate Overview and Trends, edit/delete underlying entry and confirm all chart/detail/ledger values update together. Exercise empty months and light/dark chart readability.

**Practical user scenario:** Compare Food spending in February and March, then tap March to see which expenses explain the difference. Explore current remaining budget from the Overview.

**Definition of done / approval:** Three primary visualizations and filters pass; auxiliary metrics follow and reconcile. UI walkthrough recorded for core chart interaction and layout. Agent may progress after passing and noting any material visual or financial decision that needs review. FR-005 and FR-006 stay in progress until M4 exclusion integrations are verified.

### M4 — Large purchase and combined spending

**Objective/scope:** Implement large-purchase threshold/exemptions, include/exclude choice, continued ledger retention, large-purchase tab and combined spending view plus the analytics toggle. Dependencies: M3 (and M1 financial model). Contracts: FR-008, FR-001, FR-002, FR-004–FR-007, NFR-002; INV-003, INV-005, INV-006.

**Automated behavioral tests:** $500 versus $550 boundary, $550 with $75 credit, eligible rent exemption, explicit non-rent exemption, default inclusion, excluded $6,000 with linked credits, toggle immutability, combined-spend no double counting. Validate AC-008.1–AC-008.3, AC-007.3 and previously outstanding exclusion portions of AC-001.1, AC-002.1–AC-002.2, AC-005 and AC-006.

**Integration validation:** Create and edit a large shopping purchase and exceptional ring purchase through normal entry. Switch inclusion and analytic display toggle while viewing both Overview and Trends, and verify the budget hero, category modal, ledger filter and Big Buys tab reconcile.

**Practical user scenario:** Compare a month with a ring purchase and normal discretionary spending; omit the ring from budget, see it in total spending, and reinclude it when exploring overall trends.

**Definition of done / approval:** The threshold and exemptions are configurable where required, all spending views use the same financial rules, M1–M3 regression passes. Agent may progress after evidence is recorded. If implementation discovers an ambiguity in linked-credit or exclusion behavior that materially changes spending, request owner decision before changing the contract.

### M5 — Events and event analytics

**Objective/scope:** Seamless event creation/selection on entry, one-event invariant, event-filtered ledger and event date range/category/net analytics. Dependencies: M4. Contracts: FR-010 plus event portions of FR-001, FR-002, FR-005–FR-008.

**Automated behavioral tests:** Create/associate/change/clear event, cross-month dates, allocated credits, excluded/included spending, empty event, deleting or moving earliest/latest transaction, one-event invariant. Validate AC-010.1–AC-010.2 and all event-dependent portions of AC-001, AC-002, AC-007, AC-008.

**Integration validation:** Add Food, Shopping and Travel & Adventures expenses to the same trip from normal entry; include a linked credit and budget-excluded expense. Event detail, date/category filters, monthly budgets and all-spending view reconcile and persist after relaunch.

**Practical user scenario:** Create Italy Trip 2027 on the first airport purchase and inspect total and category breakdown after transactions in multiple months.

**Definition of done / approval:** Event analytics and ledger data agree with monthly calculations; users can edit assignments without duplicate financial effects. Previous milestones regress successfully. Agent may progress once all evidence is recorded.

### M6 — Recurring monthly confirmations

**Objective/scope:** Monthly recurring templates and pending confirmation queue, variable amounts, individual/batch confirmations and skip/deactivate behavior. Dependencies: M5. Contracts: FR-009, FR-004, FR-008, NFR-003; INV-006, INV-007.

**Automated behavioral tests:** Pending amount has no financial effect; current month date validation, individual/batch confirmation, retry/idempotency, skipped occurrence, prospective template changes, rent and other exemptions, restart persistence. Validate AC-009.1–AC-009.2 and recurring exemption portions of AC-008.1.

**Integration validation:** Move to a new simulated month, confirm rent and edit variable lessons, repeat confirmation attempt, then inspect Overview, Trends and ledger. Verify the previous month and large-purchase view remain correct; relaunch and check occurrence states.

**Practical user scenario:** Open at the beginning of a month, adjust piano lessons and subscription amounts, batch-confirm intended entries and skip an unneeded one. Only confirmed amounts reduce remaining budget.

**Definition of done / approval:** Recurring queue, ledger and spending views are integrated; atomic occurrence handling prevents double counting during retry. Agent may progress after evidence and complete regression.

### M7 — CSV export and integrated MVP readiness

**Objective/scope:** Shareable CSV, final P0 validation, representative local-device installation and usability review. Dependencies: M1–M6. Contracts: FR-011, every P0 FR and NFR.

**Automated behavioral tests:** CSV parser round-trip/equivalent verification for signs, cents, escapes, event/category and inclusion/exemption/link metadata, populated and empty ledgers; run all existing P0 behavioral and regression tests. Validate AC-011.1–AC-011.2 and AC-101.1–AC-106.1.

**Integration validation:** End-to-end scenario spanning several months with purchases, credits, excluded expensive purchase, recurring confirmations and event analytics. Compare exported ledger-derived totals with screen values. Use airplane mode, relaunch, light/dark appearance and representative larger text. Verify native share sheet and Files/AirDrop where accessible. Document the actual local build/run/install path, including any signing or device constraints that were observed.

**Practical user scenario:** Owner installs on iPhone, configures budget, logs expenses across categories, explores trends, excludes a ring purchase, confirms subscriptions and exports the complete ledger to retain on Mac. If device access is unavailable, run the equivalent simulator scenario and mark physical device validation outstanding.

**Definition of done / approval:** All P0 ACs pass or have explicit owner-approved change decisions; build succeeds, no unresolved defect prevents agreed flows, evidence and requirement register are current, P1/P2 remain deferred. Present the working app and validation evidence to the owner for MVP release acceptance. Record technical verification separately from the owner's acceptance decision. No App Store release is required.

## 10. PUSHBACK protocol and register

Agents should challenge the specification when evidence indicates something will not meet the product goal, creates an avoidable engineering cost, or introduces a material inconsistency. A failing implementation that violates an agreed contract is normally a defect to fix within scope, not a reason to request a scope change. Record ordinary bugs in the normal engineering tracker. Use a PUSHBACK only when evaluating a meaningful change, an unresolved product choice, or a validation gap with material impact.

| Classification | Meaning |
|---|---|
| Defect | Implementation violates the agreed contract; fix in scope if possible. Escalate only if a material constraint prevents compliance. |
| Design flaw | Existing requirement, invariant or design decision has a substantive inconsistency, failure mode or unacceptable trade-off. |
| Enhancement | Proposed improvement beyond current acceptance criteria; assess priority and scope rather than adding silently. |
| Validation gap | Important behavior lacks evidence or is not currently testable; specify what evidence would resolve the gap. |

**Status values:** Open, Evaluating, Approved change, Rejected, Withdrawn, Resolved within existing contract. If a change is accepted, update the affected requirement/AC or ADR, add a D record where appropriate, update the change log and revise milestone/test scope. If rejected, retain the record and continue the existing contract. No open pushbacks at PRD v2.0 baseline.

| ID | Type | Affected IDs | Summary | Status | Decision/evidence |
|---|---|---|---|---|---|
| — | — | — | None raised | — | — |

Template for new structured reports (replace placeholders with the next unused stable ID and actual information):

```text
PUSHBACK-### — Short title
Type: Defect | Design flaw | Enhancement | Validation gap
Status: Open
Affected IDs: FR-..., AC-..., INV-..., ADR-..., D-..., M...
Current agreed contract: Exact relevant behavior and source IDs
Concern and evidence: Reproducible scenario, observed result, test/measurement, or concrete dependency
Alternatives and trade-offs: Brief options and implications
Recommended smallest viable change: Specific proposal and rationale
Proposed specification and acceptance changes: Which IDs/wording change, including any regression coverage
Decision requested: Explicit choice the owner needs to make, if any
Resolution: Pending; once resolved, record actual decision, date and affected change references
```

Agents should continue unaffected work while material decisions are pending. Do not treat a proposed change or unanswered question as approval to revise an agreed contract.

## 11. Implementation and change records

### 11.1 Acceptance evidence ledger

Initialize every AC in §5 and §6 as Not run. During implementation add or update rows for criteria exercised, with exact test command/result, build/commit or UI observation. Keep other ACs implicitly Not run to avoid a second full checklist. For grouped runs, identify each AC and how to interpret its result. Revalidate affected prior criteria after behavior changes. Example column format:

| AC ID(s) | Status | Milestone | Evidence reference | Last verified |
|---|---|---|---|---|
| — | Not run | — | No implementation exists at PRD v2.0 baseline | — |
| AC-001.2, AC-004.1–AC-004.2, AC-007.1–AC-007.2, AC-102.1 | Not run | M1 | Partial domain evidence: exactAmountValidation, creditAllocationAndPeriodFiltering, budgetThresholdsAndRemaining, establishedBudgetHistorySurvivesEarlierEdit, calendarDayMatchesLocalDate all passed. Entry, credit links, calculated views and full end-to-end criteria remain outstanding. | Dec. 30, 2026 |
| AC-103.1, AC-106.1 | Not run | M1 | Partial persistence evidence: versionedStoreRoundTrip and persistedLedgerReopens passed. Integrated edits, failures, restart, install and complete seed validation remain outstanding. | Dec. 30, 2026 |
| AC-104.1, AC-105.1 | Not run | M1 | Partial simulator UI evidence: launchAndNavigateTabs passed across four tab shells and the empty Transactions state. Remaining entry, interactive features, appearance and accessibility checks await implementation. | Dec. 30, 2026 |
| AC-001.1–AC-001.3 | Not run | M1 | M1.3 partial evidence: launchNavigateAndManageTransactions verifies quick-add, missing-name feedback, Save & Add Another, two distinct visible purchases, and category selection; transactionEntryEditAndFilter verifies exact cents, notes, historical dates and invalid input. Credit selection, remaining future fields and integrated summary refresh remain for M1.4–M5. | Dec. 30, 2026 |
| AC-002.1–AC-002.2, AC-007.3 | Not run | M1 | M1.3 partial evidence: launchNavigateAndManageTransactions verifies name search, combined category/date filter, clearing filters, edited amount, cancel deletion and confirmed deletion. transactionEntryEditAndFilter verifies stable identity, amount/date/category edit, recalculation and filtered results; deletingPurchaseRetainsLinkedCreditAllocation verifies link detachment and retained credit allocation (D-023). Integrated summary views and later filters/credit workflows remain. | Dec. 30, 2026 |
| AC-004.1 | Pass | M1 | budgetThresholdsAndRemaining verifies exact $1,660 and −$340 remaining, exact green/amber/red thresholds and bounded progress. representativeYearBudgetAndBackdating verifies the actual $5,640/$3,640 net amounts and remaining/status in the running app; visually reviewed the red balance, tinted card and progress in light and dark accessibility-medium on iPhone 17e. | Dec. 30, 2026 |
| AC-004.2 | Pass | M1 | monthlyBudgetHistoryPersistsAndDoesNotRollOver and editingEarlierBudgetAfterSkippedMonthsPreservesElapsedDefaults verify history, independent edits, inherited and retained budgets, missing/zero budget and month boundaries. launchNavigateAndManageTransactions sets and edits budgets, verifies next month retains its prior value and confirms both months after app termination/relaunch. | Dec. 30, 2026 |
| AC-007.1–AC-007.3 | Not run | M1 | M1.4 partial evidence: linkedAndUnallocatedCreditsReconcileByRecordedMonth verifies linked credit signs, same/cross-month allocation, category change and unallocated/reallocated totals. linkedCreditInheritsBudgetTreatmentAndRejectsInvalidLinks verifies invalid link rejection, inherited exclusion at calculation layer and deletion retention. launchNavigateAndManageTransactions records $200 Shopping and linked $75 credit, sees $125 net in the ledger and Overview; adds and reallocates an unallocated $25 credit without changing aggregate net. The entry form explains transfer treatment. Full M1 gate and M4/M5 inclusion/event integrations remain. | Dec. 30, 2026 |
| AC-001.1–AC-001.3, AC-002.2, AC-102.1, AC-103.1 | Not run | M1 | M1.4 partial integration: launchNavigateAndManageTransactions exercises purchase and credit entry, edits, filtering, deletion, category totals, budget refresh and exact balance/history after terminate/relaunch on isolated on-disk SwiftData store. Future fields, remaining financial/filter integrations and failed-save recovery checks await their gates. | Dec. 30, 2026 |
| AC-101.1 | Not run | M1 | Local-only M1 evidence: the Release app installed and launched on the iPhone 17e simulator without an Apple account or app sign-in, with an empty ledger and no test fixtures. Source and project inspection found no network client or external packages; SwiftData explicitly uses cloudKitDatabase: .none. Simulator Settings exposes no Wi-Fi/airplane-mode control and simctl has no network-disconnection command. Disconnected-network/device verification and future features remain for the integrated release gate; no network-disabled result is claimed. | Dec. 30, 2026 |
| AC-104.1, AC-105.1 | Not run | M1 | M1 base visual and year-volume evidence: adaptiveNavigationAndEntry passed on iPhone 17e with actual dark appearance/accessibility-medium system settings and a 1,096-row isolated synthetic ledger. Reviewed screenshots of all four tabs, entry and details, stacked financial rows, status text, and confirmed search, category/date filter and save. Charts and later feature checks remain. | Dec. 30, 2026 |
| AC-103.1 | Not run | M1 | M1 base recovery evidence: failedWritesRollbackAndRetryWithoutDuplicates used an actual read-only SwiftData store, verified failed create/edit/delete and budget changes left committed data and links intact, then reopened writable and retried once. Existing persistent relaunch tests also passed. Future event/template/occurrence and migration checks remain. | Dec. 30, 2026 |
| AC-106.1 | Not run | M1 | M1 startup evidence: Release configuration builds with test fixture code excluded, installed/launched on the iPhone 17e simulator without debug arguments and displayed an empty ledger and unset budget. Production seed contains no generated history. Full merchant seed verification at M2 and on-device installation at M7 remain. | Dec. 30, 2026 |
| AC-001.2 | Pass | M1 | launchNavigateAndManageTransactions verifies Save & Add Another with two distinct purchases; failedSaveShowsFeedbackAndRetainsDraft verifies missing category feedback and preserved inputs; exactAmountValidation/transactionEntryEditAndFilter verify invalid name/amount, currency precision and no invalid insertion. representativeYearBudgetAndBackdating changes the actual date picker to the prior month and confirms current net $0 and $5,300 remaining. | Dec. 30, 2026 |
| AC-007.1 | Pass | M1 | launchNavigateAndManageTransactions verifies $200 Shopping − $75 linked credit = $125 actual Overview/category net and negative credit row; dinnerReimbursementAndAlreadyNetPurchase verifies $120 Food − $80 reimbursement = $40 and a manually recorded net expense contributes once. | Dec. 30, 2026 |
| AC-007.2 | Pass | M1 | linkedAndUnallocatedCreditsReconcileByRecordedMonth verifies own-date cross-month attribution and stable aggregate net after allocation; integrated UI verifies unallocated credit display and later allocation. Manual entry offers purchase and credit types only, with explicit guidance that credit-card bill payments are transfers outside the expense ledger. | Dec. 30, 2026 |
| AC-002.1–AC-002.2, AC-007.3, AC-102.1 | Not run | M1 | M1 base scope passed: representativeYearBudgetAndBackdating and adaptiveNavigationAndEntry verify search/edit/backdate and combined category/date filters over 1,096 synthetic records, including historical-row exclusion; main integrated scenario verifies cancellation and deletion and live summary refresh. Unit tests verify linked-credit retention, stable identities and exact financial rules. Event/large-purchase filters, week/CSV reconciliation and remaining inclusion integrations await later milestones. | Dec. 30, 2026 |
| AC-103.1, AC-105.1 | Not run | M1 | M1 base UI failure and recovery verified: failedSaveShowsFeedbackAndRetainsDraft presents an actual read-only storage save error, retains name and amount, allows cancellation and confirms empty ledger. failedWritesRollbackAndRetryWithoutDuplicates verifies writable reopen and exact single retry; release and adaptive/year-volume tests pass. Future recurring/related records, migration and chart checks remain. | Dec. 30, 2026 |
| AC-003.1 | Pass | M2 | Reviewed twelve categorized workbook sections and curated 170 generic merchant/alias entries plus 40 common entries. normalizedMerchantNamesAndKnownSeeds verifies PRD merchant examples and additional workbook mappings, Uber Eats vs Uber Trip and specific retailer/subscription variants; curatedCatalogContainsGenericNonConflictingMappings verifies no conflicting normalized categories, raw dates or amounts in the catalog. suggestsCategoriesLearnsOverridesAndRetainsHistory verifies fresh-install coffee and clothing suggestions. Private source PDF excluded from Git and Release app bundle; no ledger history imported. | Dec. 30, 2026 |
| AC-003.2 | Not run | M2 | All local behavior passed: personalFrequencyOverridesSeedsAndKeywordsAndBreaksTiesByConfirmation, keywordRulesUseWordBoundariesAndSpecificPrecedence, savedHistoryCorrectsExistingVotesAndPersistsAcrossReopen and UI suggestsCategoriesLearnsOverridesAndRetainsHistory verify frequency, D-016 tie behavior, normalized matching, correction, unknown merchant, whole words, manual override, repeated Save & Add Another, relaunch, and credit bypass. Rules/history contain no networking dependency; the simulator does not expose a network-disconnection control, so actual airplane-mode device validation remains outstanding alongside AC-101.1. | Dec. 30, 2026 |
| AC-001.1–AC-001.3, AC-002.1–AC-002.2, AC-103.1, AC-105.1, AC-106.1 | Not run | M2 | M2 base regression: all M1 unit/storage and isolated UI tests passed. populatedM1StoreMigratesWithoutLosingTransactionsBudgetsOrLinks verifies the V1-to-V2 lightweight migration with real populated store preserving IDs, amounts, notes, credit association/inclusion, budgets and legacy history fallback. M2 UI verifies editable live suggestions and continued capture without leaving form, exact category/budget totals, and no fixture data in Release bundle. Future milestone and physical device checks remain. | Dec. 30, 2026 |
| AC-005.1–AC-005.3, AC-006.1–AC-006.3, AC-102.1 | Not run | M3 | Partial evidence: Xcode MCP RunSomeTests passed all 27 unit/storage tests, including six new SpendingAnalyticsTests covering credit attribution, exclusions, positive-only donut, empty/negative totals, clipped weeks, custom/YTD ranges, zero/partial months and comparative metrics. A subsequent integrated UI run reached the current-month $370 net and $4,930 remaining assertions, then failed waiting for the Food modal after a donut tap. The remaining scenario, final unit rerun, UI regressions and adaptive checks are outstanding. See session handoff for reproduction. | Dec. 30, 2026 |
| AC-005.1–AC-005.3, AC-006.1–AC-006.3, AC-102.1 | Not run | M3 | Dec. 31 follow-up: the original donut failure reproduced (`FD4BE870-75FE-4528-9DFD-FC53FA39B3A1.txt`). Using a spatial tap and ChartProxy angle conversion, the integrated UI scenario passed (`CCA5BD82-F512-48DE-9AD5-508B3A2A02F5.txt`); confirmed linked Food credit, edited amount, weekly bar tap, current/prior/empty trends and comparisons/custom range. Light screenshots revealed invisible numeric-domain ratio-width bars; changed to explicit point widths. The final integrated run passed with actual monthly and weekly chart taps (`59E32212-FEED-4D5C-87B1-40184C9B7A40.txt`). `overviewHistoricalMonthsAndDeletion()` passed (`5BE0A38C-5FB6-45A6-B93E-45CEECB68AE1.txt`), confirming prior/empty Overview months, selected-month recent entries, and deletion updating both Overview and Trends to $70. Inspected light screenshots with visible positive, negative and zero marks and explicit negative category amounts. Centered axis-label anchors for readability; adaptive check pending. Final 27 unit/storage tests passed (`2F9429C6-4D21-4D0A-A94B-03E33A723CEE.txt`), final Release build passed, and no-argument iPhone 17e launch showed empty ledger and Set Budget. Release binary contains no fixture identifiers and no PDF is bundled. All five isolated prior UI regressions passed: main transaction management `CD4E144D-737F-408A-A4F8-495E72B561BF.txt`, category suggestions `FE6CAA83-BA12-4DA8-ADDA-4E861649E751.txt`, representative year/backdating `8142DC36-3AA5-42F6-8581-8F050DBF2733.txt` after a failed first automation session, adaptive entry/navigation `F17F1BE2-EE34-4CF5-9BA7-CF80E41692BB.txt`, and failed save `1CEFBEA6-8CF0-46CE-BEAF-03CE6D8431A0.txt`. Dark/accessibility-medium chart walkthrough passed on iPhone 17e; final scaled and centered period date labels verified by screenshot (`/private/tmp/expense-m3-adaptive-5.xcresult`). Xcode MCP BuildProject passed without errors (BuildProject-Log-20261231-172334.txt); Release build passed (`/private/tmp/expense-m3-release-gate.log`). Simulator appearance/content size restored, iPhone 18 Pro Max remains selected. | Dec. 31, 2026 |
| AC-005.1–AC-005.3, AC-006.1–AC-006.3 | Pass | M3 | Integrated and historical/deletion UI cases plus six analytics tests verify month selection, exact Food donut and category-row taps, true monthly and weekly bar taps, clipped weeks, current/prior/empty periods, edits and deletion, positive-only donut, negative/unallocated offsets, custom range and metrics. M4 inclusion controls and M6 queue remain later scope; FR-005/FR-006 remain In progress. | Dec. 31, 2026 |
| AC-102.1, AC-104.1, AC-105.1 | Not run | M3 | M3 applicable portions passed: 27 unit/storage tests, all five prior UI regressions, both M3 integrated/history UI tests, plus dark/accessibility chart walkthrough. Observed light and dark chart screenshots including positive, negative and zero bars, labeled partial periods and centered dates, positive denominator and explicit negative categories. Build and Release startup passed. Final integrated CSV and later scope remain for M7. | Dec. 31, 2026 |
| AC-008.1–AC-008.3, AC-007.3 | Not run | M4 | M4 implementation checkpoint: `LargePurchaseTests/classificationUsesGrossAndExplicitExemptions()`, `exclusionEditsPropagateToLinkedCreditAndCombinedTotals()`, and `populatedV2StoreMigratesAndRetainsHistory()` passed with all 27 prior unit/storage tests (30/30, Xcode MCP summary `F07571C2-AB5D-4E63-9203-E72E7AF4B191.txt`). Built V3 and M4 UI via Xcode MCP. Default exemption applies to a purchase in Rent & Utilities with the normalized word “rent”; the expense-level override allows other rent names and recurring exemptions, or explicit removal of default exemption. Linked credits inherit saved inclusion and net calculations use shared SpendingSelection. Integrated M4 UI case `largePurchasesAndCombinedSpendingReconcile()` passed (`0427556B-BC9D-4AC3-BA33-45FB591785A4.txt`): $120 budget-counted, excluded $6,000 purchase and $75 linked credit, $6,045 combined total, $5,925 Shopping detail, independent Overview/detail/Trends toggle, Big Buys, exact re-inclusion and ledger large-purchase filter. Dark/accessibility-medium iPhone 17e `adaptiveNavigationAndEntry()` passed with Big Buys screenshot inspected (`/private/tmp/expense-m4-adaptive.xcresult`). M3 integrated chart/edit/custom range regression passed after M4 changes (`206AC864-DB47-4A55-B59A-C5D74AADCF0D.txt`). Release simulator build passed and no-argument migrated startup still showed empty ledger and Set Budget with toggle off. Big Buys category filter and combined detail route passed on iPhone 17e (`/private/tmp/expense-m4-combined.xcresult`); inspected $5,640 combined screenshot, exact filtered transaction and scoped row identifier. M3 historical-month/deletion regression also passed (`D2165BD8-BC72-4DB3-BE47-BA98FC489D37.txt`). Final M4 integrated workflow rerun passed on iPhone 17e (`/private/tmp/expense-m4-integrated-final.xcresult`). Final Release build passed (`/private/tmp/expense-m4-release-verified.log`). Final Xcode MCP BuildProject for testing passed without errors (`BuildProject-Log-20261231-174401.txt`), and final 30/30 unit/storage rerun passed (`BB6A950F-4A33-4F2C-8270-623ABE64DFE8.txt`). All prior UI regressions passed: transaction management (`3053370F-C9CC-42E2-81FA-2F70CA692100.txt`), suggestion/history (`047EFB25-C15B-46AD-9AD7-75421EDE4E63.txt`), representative year/backdating (`DDAEC05B-D4D8-4464-A864-C86E1032AD2A.txt`), adaptive navigation (`0082DE98-1144-4F81-B462-0A3ADA4DE070.txt`), adaptive analytics (`6D6B0371-B6A4-442D-A1C3-1A0F67E5F14E.txt`), and failed-save recovery (`6D3F75DA-4EF9-4542-BC8C-B9628841AE8C.txt`). M6 recurring template exemption remains later scope. | Dec. 31, 2026 |
| AC-008.2–AC-008.3, AC-007.3 | Pass | M4 | The two M4 end-to-end scenarios and domain tests above verify gross classification independent of inclusion, preserved ledger and linked credit, exact budget-counted and combined totals, category/period/inclusion filter behavior, Big Buys and combined detail, re-inclusion with no duplicate effects, and immutable saved treatment when switching analytics. Earlier M1 deletion/retention evidence remains valid. | Dec. 31, 2026 |
| AC-008.1 | Not run | M4 | M4 portions passed: $500/$500.01/$550 gross boundary, $75 credit does not change gross classification, qualifying rent and explicit expense exemption, default inclusion of $650 discretionary spend. M6 must verify actual recurring-template exemption settings. | Dec. 31, 2026 |

### 11.2 Session handoffs

Use the following concise record after every material implementation session. Record partial progress accurately and carry forward unresolved decisions, blockers and verification gaps. Requirements and milestone statuses in §§4 and 9.1 should match the most recent evidence.

| Session/date | Milestone | Completed/verified IDs and evidence | In progress / blockers | Next action |
|---|---|---|---|---|
| PRD v2.0 baseline / Dec. 30, 2026 | M1 | PRD authored; no implementation or tests executed | All P0 milestones not started; implementation ADRs pending technical confirmation | Initialize native iOS project and confirm M1 approach; implement and validate M1 |
| M1 foundation / Dec. 30, 2026 | M1 | Created ExpenseTrackerIOS.xcodeproj with SwiftUI, SwiftData versioned local schema, app/unit/UI targets, integer-cent financial logic and four-tab shell. Xcode MCP BuildProject and RunAllTests succeeded: 8/8 tests pass on iPhone 18 Pro Max simulator (iOS 27.3). Working tree; see partial evidence above. | M1.1–M1.2 foundation complete for initial scope; M1 gate pending. Transaction forms, search/filter/edit/delete, link handling, budget UI and integration remain. Physical device signing/installation unverified. | M1.3 entry and transaction management, then M1.4 credit/budget workflows, followed by M1.5 integration gate. |
| Tab label refinement / Dec. 30, 2026 | M1 | D-025: Big Buys tab label; Xcode MCP RunAllTests 8/8 passed on iPhone 18 Pro Max (iOS 27.3), including updated launchAndNavigateTabs. | M1 gate pending. | Commit foundation and proceed to M1.3. |
| M1.3 transaction management / Dec. 30, 2026 | M1 | Foundation committed and pushed as f4c3f26. FR-001 and base FR-002 implemented: quick-add, validated purchase entry with Save & Add Another, optional notes/date/category, searchable reverse-date ledger, date/category filters, editing and confirmed deletion. D-023 credit retention implemented at mutation layer. Xcode MCP RunAllTests: 10/10 passed on iPhone 18 Pro Max (iOS 27.3), 9 behavioral/storage and 1 end-to-end UI test. | FR-001/FR-002 remain In progress pending integrated summary updates and future milestone fields/filters. Credit entry/link selection, budget UI, full durability/failure, offline and adaptive checks remain. | M1.4 credit recording/allocation and monthly budgets; M1.5 integration gate. |
| M1.4 credits and budgets / Dec. 30, 2026 | M1 | M1.3 committed and pushed as 6a8efd3. FR-004 and FR-007: credit entry, optional link or offset category, negative ledger rows, inherited category and inclusion, safe reallocation and detachment, monthly budget history and Overview card with net category totals. Xcode MCP BuildProject and RunAllTests passed 14/14 on iPhone 18 Pro Max simulator (iOS 27.3), 13 behavioral/storage tests and 1 integrated UI scenario including on-disk relaunch. AC-004.2 passed; remaining partial evidence recorded above. | M1.4 complete; M1.5 gate still pending full failed-save, offline and adaptive/over-budget UI validation; physical-device installation remains unverified. FR-001/FR-002/FR-007 have later-milestone integration portions. | Complete M1.5 verification and record M1 gate before M2 category suggestions. |
| M1.5 integration gate / Dec. 30, 2026 | M1 | M1.4 committed and pushed as ae22f7e. All 19 distinct tests passed across Xcode MCP invocations: 15 behavioral/storage and the main integrated UI scenario passed in RunAllTests; 3 additional UI cases passed in isolated RunSomeTests sessions. Also passed real iPhone 17e dark/accessibility-medium UI run, inspected all four tab/entry/detail screenshots, verified over-budget samples, actual read-only rollback and retained draft, 1,096-row fixture search/filter/backdating and on-disk relaunch. Release build and no-argument clean startup passed. Improved dynamic-type rows, text contrast and removed actor-isolation compiler warnings. Consecutive UI cases in the aggregate Xcode session still experienced stale XCUI automation/launch failures; isolated runs provide passing evidence. | M1 base simulator/local-only gate verified. FR-004 Verified; FR-001/FR-002/FR-007 remain In progress for later scope. Actual disconnected-network and physical installation checks remain outstanding under AC-101.1/AC-106.1; simulator exposes no network-disconnection control. NFRs remain In progress for M2–M7. | M2 merchant suggestions/history; locate or supply original workbook PDF before workbook-derived seed review. |
| M2 category suggestions / Dec. 30, 2026 | M2 | M1.5 committed/pushed as 634d368. Owner supplied private source PDF; curated 170 workbook merchant/alias entries plus 40 common names, excluded original PDF from Git/bundle. Implemented FR-003 local deterministic rules, live suggestions and history learned from saved purchases, optional confirmation timestamps with V1-to-V2 migration, editable suggestions and quick-entry focus. All 21 unit/storage tests and 5 isolated UI cases (26 distinct tests) passed on iPhone 18 Pro Max iOS 27.3, including M1 regression and migration. Release build succeeded, no PDF bundled. | M2 simulator/local-only gate verified. AC-003.1 passed; AC-003.2 actual airplane-mode device test remains outstanding alongside AC-101.1; FR-003 remains In progress for this validation. D-016 provisional tie applied using actual confirmation dates, legacy recorded-day fallback. | M3 Overview and historical trends using shared financial model. |
| M3 implementation checkpoint / Dec. 31, 2026 | M3 | M2 committed/pushed as 6d9d3a1. M3 implementation committed as d5d7e41: centralized analytics selections and periods, Overview donut/category/weekly/recent views, Trends stacked and net charts and filters, exact-transaction detail views and auxiliary metrics. BuildProject passed during development; 27/27 unit/storage tests passed before minor final changes. | M3 gate remains open: integrated UI test fails at Food donut tap (line 385). Remaining UI scenario, regression, final unit/build, Release and adaptive checks pending. FR-005 and FR-006 remain In progress; M4 exclusion controls and M6 recurring queue are later work. | Resume M3 verification using [SESSION-HANDOFF.md](SESSION-HANDOFF.md), then update acceptance evidence and proceed to M4 when the gate passes. |
| M3 verification gate / Dec. 31, 2026 | M3 | M3 core gate verified. Fixed native donut hit testing, continuous-axis bar widths, scaled date labels and comparison accessibility. All 35 distinct tests passed across 27 unit/storage, 7 isolated Xcode MCP UI cases on iPhone 18 Pro Max, and 1 dark/accessibility-medium UI chart case on iPhone 17e. BuildProject and Release passed; inspected charts and clean Release startup. See §11.1. | FR-005/FR-006 stay In progress for M4 inclusion and M6 queue; physical install/disconnected-network checks remain open. | Commit/push M3 verification and proceed to M4. |
| M4 implementation checkpoint / Dec. 31, 2026 | M4 | M3 gate committed/pushed as ef8cc38. Implemented V3 migration, independent large-purchase classification and budget inclusion, linked-credit propagation, ledger filter/indicators, Big Buys and combined spending, inclusion toggles in Overview/Trends/detail. 30/30 unit/storage tests and both new M4 UI cases passed; M3 integrated and historical/deletion regressions passed. Dark iPhone 17e adaptive Big Buys and Release startup/build passed. | Remaining M1/M2 UI regressions underway; M4 stays In progress until full gate. Recurring template exemption integration remains M6. | Complete isolated regressions, then record gate status. |
| M4 verification gate / Dec. 31, 2026 | M4 | Core M4 gate verified, with all 40 distinct tests passing across isolated runs. V3 migration, both M4 UI scenarios on iPhone 17e (integrated scenario also passed on 18 Pro Max), all eight prior UI cases on iPhone 18 Pro Max, dark/accessibility-medium Big Buys and clean Release startup/build passed. See §11.1. | FR-008 remains In progress for actual M6 recurring-template exemption; FR-005 remains In progress for recurring queue. FR-006 Verified; event fields and analytics, recurring confirmation, CSV, disconnected-network and physical-device checks remain. | Commit and push M4. Next milestone is M5 (events), following PRD. |

M1 foundation reproduction: open `ExpenseTrackerIOS.xcodeproj`; select the ExpenseTrackerIOS scheme and iPhone 18 Pro Max simulator. Run `xcodebuild -project ExpenseTrackerIOS.xcodeproj -scheme ExpenseTrackerIOS -destination 'platform=iOS Simulator,name=iPhone 18 Pro Max,OS=27.3' test` or Xcode MCP RunAllTests. Eight tests passed, seven domain/storage and one UI navigation. Xcode MCP summary: `/var/folders/v2/psr9byq53xngkkpp35zy6ldm0000gn/T/ActionArtifacts/default/RunAllTests/BE77D41F-4D4C-4F5D-A345-B538453D2EDD.txt`. No full acceptance criteria claimed yet.

M1.3 reproduction: same Xcode scheme and simulator command as above. Xcode MCP RunAllTests summary: `/var/folders/v2/psr9byq53xngkkpp35zy6ldm0000gn/T/ActionArtifacts/default/RunAllTests/6FD422B5-0ABB-45A3-ADBD-749EC963E0D5.txt`. Initial automation relaunch and search-dismissal failures were corrected; delete confirmation changed to a standard alert after simulator validation exposed the swipe dialog issue. Final run passed all 10 tests.

M1.4 reproduction: same Xcode scheme and simulator command as above. Xcode MCP RunAllTests summary: `/var/folders/v2/psr9byq53xngkkpp35zy6ldm0000gn/T/ActionArtifacts/default/RunAllTests/4AA3AAC2-1F05-4722-A693-180F65BCFD1D.txt`. Final run passed 14/14, including linked and unallocated credits, independent budget history and integrated persistent relaunch. Selected technical approach uses the existing versioned schema; inherited budgets are materialized through elapsed/viewed months before an earlier edit, so established history is retained.

M1.5 reproduction and evidence: Xcode MCP RunAllTests on iPhone 18 Pro Max (iOS 27.3) returned 16 passed and 3 UI automation failures in aggregate, summary `/var/folders/v2/psr9byq53xngkkpp35zy6ldm0000gn/T/ActionArtifacts/default/RunAllTests/63A97A80-F06B-448C-96AB-6E3B96015D48.txt`. RunSomeTests in separate invocations passed `ExpenseTrackerIOSUITests/failedSaveShowsFeedbackAndRetainsDraft()` (60878190-37CB-48D4-8068-C008BF10CD45.txt), `ExpenseTrackerIOSUITests/representativeYearBudgetAndBackdating()` (66051998-6C64-4B5E-A0FF-3CB82CE80637.txt), and `ExpenseTrackerIOSUITests/adaptiveNavigationAndEntry()` (A189C9A4-B35C-4513-B07D-1AFBA0486121.txt), all on iPhone 18 Pro Max. The latter also passed on iPhone 17e with dark appearance and accessibility-medium content size (F4989DFE-9EB9-4CAF-AD71-22DAA11FCE45.txt). Summaries are in the Xcode MCP RunSomeTests artifact directory. Reproduce with RunSomeTests per UI case if the aggregate runner loses its automation session. Release check: `xcodebuild -project ExpenseTrackerIOS.xcodeproj -scheme ExpenseTrackerIOS -configuration Release -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build` succeeded; clean no-argument launch on iPhone 17e displayed $0 net and Set Budget. Simulator display settings restored and iPhone 18 Pro Max reselected.

M2 reproduction and evidence: Xcode MCP RunSomeTests on iPhone 18 Pro Max (iOS 27.3), 21/21 behavioral/storage tests passed (summary `2040020A-E829-4F49-BB62-981D8AE1CD32.txt` in RunSomeTests artifact directory). Five separate UI invocations passed: `suggestsCategoriesLearnsOverridesAndRetainsHistory()` (5437CBB8-460C-43AF-A5C8-66C36C63653C.txt), `launchNavigateAndManageTransactions()` (07174DFD-8923-460C-9FDA-FC68B6D149FC.txt), `representativeYearBudgetAndBackdating()` (774195E6-586B-4D06-B139-D6D3B073CF94.txt), `adaptiveNavigationAndEntry()` (61DFA6B4-EA0B-48A7-ADE3-649342B50A99.txt), and `failedSaveShowsFeedbackAndRetainsDraft()` (76C7587A-0B6C-40F4-9B44-4AFF43B4EF13.txt). Initial UI test credit-category lookup fixed by combining accessible label/value; final all distinct tests pass. Release build succeeded with no PDF resource. Source document remains local and ignored.

M3 reproduction and evidence: Xcode MCP RunSomeTests on iPhone 18 Pro Max (iOS 27.3), unit/storage summary `4C37D9F6-6E78-41CC-8FF6-BE988C299009.txt` (27 passed). UI summary `FF242DBF-E712-4D33-A20F-CD25562A0C20.txt` (1 failed, `overviewAndTrendsReconcileAndDrillDown()` at line 385). Both are in the RunSomeTests artifact directory. The local screenshot and full console log are identified in the handoff. Current checkpoint intentionally records partial evidence; no M3 acceptance criterion has been marked passed.

Additional handoff fields when applicable:

- Repository/branch/commit and build/test command.
- Changed requirement/decision/pushback IDs and the source of approval.
- Failed or not-run AC IDs, identified cause, and remaining validation.
- Exact next action, including any dependency or decision needed.

### 11.3 Product/specification change log

Use append-only entries for specification changes. Include previous and new outcomes, rationale, affected IDs, decision or pushback reference, approval status and milestone impact. Preserve superseded IDs and existing evidence; flag any evidence that requires revalidation. Source-control history may retain the full wording of previous revisions.

| Revision / date | Change | IDs | Decision / status | Implementation effect |
|---|---|---|---|---|
| Discovery / Dec. 30, 2026 | Large purchases moved from separate budget-excluded records to ordinary transactions; default inclusion, optional omission, >$500 gross threshold and rent exemption. | FR-008, INV-005, INV-006 | D-005 superseded by D-006 / approved | Include in M4; preserve earlier rationale. |
| Discovery / Dec. 30, 2026 | Events promoted from follow-up into optional field and analytics; exactly one event per expense. | FR-001, FR-010, INV-001 | D-010 / approved | M5 integration with entry and trends. |
| Discovery / Dec. 30, 2026 | CSV selected for P0; visual PDF deferred. Statement import/duplicate detection moved to follow-up scope. | FR-011–FR-015 | D-012, D-013 / approved direction | M7 CSV; remaining items deferred. |
| v1.0 / Dec. 30, 2026 | Consolidated product discovery, feature priorities and financial behavior into initial implementation plan. | All original product contracts | D-001–D-019; proposed assumptions distinguished in v2.0 | Initial scope baseline. |
| v2.0 / Dec. 30, 2026 | Introduced stable IDs, traceability, ranked priorities, invariants, ADRs, milestone gates, status/evidence tracking and pushback process. Retained agreed functional scope. Clarified status of assumptions. Gross unavailable fallback proposed explicitly; longer-term restore/sync listed as an uncommitted P2 candidate. | All baseline IDs; FR-017; D-020 | Owner requested traceability; D-020 and FR-017 not committed changes | Refer to IDs in all future implementation work. No progress is asserted. |
| v2.1 / Dec. 30, 2026 | Confirmed credit date and ledger representation; Transactions naming, retained budget history, credit retention on purchase deletion, recent iOS target. | D-015, D-017, D-021–D-024; FR-002, FR-004, FR-007, NFR-004 | Owner approval in implementation conversation | M1 contracts clarified; add regression coverage. |
| v2.2 / Dec. 30, 2026 | Shortened the Large Purchases tab label to Big Buys. | D-025, FR-008, NFR-004 | Owner requested a compact label | Update tab and navigation test. |

### 11.4 Release scope and completion

MVP completion occurs when M1–M7 have passed technical gates for every agreed P0 FR/NFR and their acceptance criteria, and the owner accepts the integrated result. Open material issues must be addressed or explicitly resolved by a recorded approved scope/acceptance change. The implementation handoff must list all remaining P1/P2 contracts, open assumptions, and any test cases that could not be executed. See the current milestone and evidence registers for implementation and release status.

## 12. Reference materials

- `2026 Expense Tracker.pdf` — original monthly categories, historical budgets, recurring merchants, reimbursement/credit examples, event examples and separate large purchases. FR-003 uses the merchant/category mappings; actual historical transaction data is excluded from production seed data.
- `IMG_3645.PNG` and `IMG_3646.PNG` — credit-card statement examples for FR-012 and FR-013; different layouts, purchases, credits and card payments.
- Product discovery conversation, December 30, 2026 — owner-approved directions are captured in the D register. Prior design and priority changes remain traceable in §8.1 and §11.3.
