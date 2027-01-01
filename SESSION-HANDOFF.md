# ExpenseTrackerIOS session handoff

Updated December 31, 2026. Start here after reading `expense-tracker-prd.md`, especially FR-008, INV-003/005/006, ADR-002/003, M4 and §11. The PRD is the product and acceptance authority.

## Repository and milestone state

- Repository `/Users/richardabsin/Desktop/XCode/ExpenseTrackerIOS`, branch `main`, upstream `origin/main`. Open `ExpenseTrackerIOS.xcodeproj` and select scheme `ExpenseTrackerIOS`.
- M1 and M2 passed their simulator/local gates. M2 checkpoint `6d9d3a1` is the last fully verified milestone.
- M3 implementation checkpoint `d5d7e41` contains the current code and tests. M3 and M4 core simulator gates are **Verified**. M5 (events) is next.
- Owner's target is iPhone 18 Pro Max, iOS 27.2.1, with recent iOS versions supported. Prior Xcode MCP runs used the iPhone 18 Pro Max simulator on iOS 27.3. Discover the active Xcode workspace and destination at session start rather than relying on the old workspace ID.
- Native SwiftUI, SwiftData local-only, exact integer-cent ledger, Decimal aggregates. Preserve existing monthly budget history, credit/refund handling and linked credit allocation. `Big Buys` is the approved short tab label.
- The private `2026 Expense Tracker.pdf` is ignored and must stay out of Git and the shipped app. Production starts with an empty ledger. Synthetic fixtures are debug/test-only.
- Actual disconnected-network device validation (AC-101.1 and AC-003.2), physical installation and later-scope acceptance remain open. The simulator has no airplane-mode control; earlier local-only checks passed.

## M4 verified (December 31, 2026)

- M3 verification commit `ef8cc38` pushed to `origin/main`.
- `LedgerSchemaV3` adds optional `largePurchaseExemptionOverride` as a lightweight migration from V2. Legacy V1/V2 and budget/history/link/inclusion migration tests pass. `LargePurchasePolicy` applies gross cents > 50,000, with the default exemption for Rent & Utilities purchases whose normalized name includes the word “rent”. Other qualifying expenses and overrides are user-editable. Classification and budget inclusion are independent.
- `TransactionDraft`/`TransactionLedger` persist purchase inclusion and exemption, propagating the saved inclusion to associated credits. The editor presents large-purchase controls, the ledger has indicators and a combinable large-purchases filter.
- `OverviewView` keeps the budget hero budget-counted while charts/totals use the analytics toggle. `TrendsView` and `AnalyticsDetailView` share the same inclusion selection and period/category filters. `BigBuysView` lists nonexempt purchases, linked credits on their own dates, large category net summaries, and separate budget-counted, excluded and combined net spending with detail.
- Xcode MCP BuildProject succeeded; all 30 unit/storage tests passed, including three `LargePurchaseTests` (`F07571C2-AB5D-4E63-9203-E72E7AF4B191.txt`). Release simulator build passed. The first M4 UI test reached excluded ring/credit, $120 budget-counted and $6,045 all-spending, and $5,925 Shopping detail, then found duplicate accessibility IDs for the parent and modal switches (`2B8D1F7B-98E5-4A79-AEC9-FCAFBF22EC18.txt`). Scoped toggle identifiers to their respective views; the complete UI scenario passed (`0427556B-BC9D-4AC3-BA33-45FB591785A4.txt`), including unchanged budget hero, Trends, detail toggle, Big Buys, re-inclusion and filter. The dark/accessibility-medium iPhone 17e `adaptiveNavigationAndEntry()` passed, and Big Buys screenshot was readable (`/private/tmp/expense-m4-adaptive.xcresult`).
- The combined detail case reached the correct $5,640 total, then found duplicate transaction accessibility IDs in the parent and sheet (`B6332A03-EDC0-4F30-985D-BA4B40FD3ACD.txt`). Scoped Big Buys transaction IDs separately. `bigBuysCategoryFilterAndCombinedDetail()` passed on iPhone 17e (`/private/tmp/expense-m4-combined.xcresult`) and the combined card screenshot was readable. M3 integrated and historical/deletion regressions passed. Final M4 integrated rerun passed on iPhone 17e (`/private/tmp/expense-m4-integrated-final.xcresult`), final Release build passed, and no-argument migrated Release startup displayed $0 and Set Budget. All eight prior isolated UI regression cases passed on iPhone 18 Pro Max. 40 distinct tests passed (30 unit/storage tests plus 10 UI). Final 30/30 unit/storage rerun `BB6A950F-4A33-4F2C-8270-623ABE64DFE8.txt`; final Xcode MCP build-for-testing passed without errors. M4 core gate verified; FR-008 stays In progress for actual recurring-template exemption in M6, FR-005 for the recurring queue. FR-006 is Verified. No material contract changes made. Next milestone is M5.

## M3 code map

| Source | Responsibility |
|---|---|
| `FinancialModel.swift`, `SpendingAnalytics.swift` | Shared `SpendingSelection`, category/credit attribution, `SpendingSummary`, positive donut basis, period series, presets and comparison metrics. |
| `OverviewView.swift`, `AnalyticsCharts.swift` | Ordered month/budget/donut/categories/weekly/recent UI, native Swift Charts, category and period selection. |
| `TrendsView.swift`, `SpendingInsightsView.swift` | Monthly stacked composition, weekly/monthly net chart, reference month, YTD/3/6/12/custom range, category filter and auxiliary comparisons. |
| `AnalyticsDetailView.swift`, `TransactionsView.swift` | Exact filtered transactions, category trends, nested period drill-down and editing using shared ledger rows. |
| `DebugLedgerFixture.swift`, `ExpenseTrackerIOSApp.swift` | Isolated `--ui-test-analytics` fixture with positive, negative, linked and unallocated amounts, prior and empty months. |
| `ExpenseTrackerIOSTests/SpendingAnalyticsTests.swift` | Six new domain tests covering donut, calendar, selection and metrics. |
| `ExpenseTrackerIOSUITests/ExpenseTrackerIOSUITests.swift` | New integrated `overviewAndTrendsReconcileAndDrillDown()` scenario and helpers. |

App source filenames above are under `ExpenseTrackerIOS/`. Overview uses the whole selected month, Trends current month through today and historical full months. Weeks run Sunday–Saturday, clipped to selection. Negative/unallocated credits are explicit, the donut denominator is positive net categories. Trends averages count zero and partial periods; prior percentage uses absolute prior magnitude with zero unavailable. Comparison and YTD windows preserve category and inclusion. M4 will expose the shared `includeExcluded` selection in UI, M6 will add the recurring confirmation queue.

## M3 verified (December 31, 2026)

- Original donut failure reproduced on iPhone 18 Pro Max iOS 27.3. Explicit spatial chart taps now use the actual ring radius and ChartProxy angle/value conversion. The real Food sector tap, category row, and monthly/weekly bar taps passed.
- Corrected invisible bar widths in continuous numeric charts with explicit point widths, and adjusted period label anchors. Comparison metrics retain independently accessible labels. UI test keyboard Done actions target the toolbar.
- Xcode MCP final unit/storage rerun passed 27/27 (`2F9429C6-4D21-4D0A-A94B-03E33A723CEE.txt`). `overviewAndTrendsReconcileAndDrillDown()` passed (`6E283393-45C6-4D36-8C7D-A0A8AA4FCC25.txt`), including editing and custom range. `overviewHistoricalMonthsAndDeletion()` passed (`5BE0A38C-5FB6-45A6-B93E-45CEECB68AE1.txt`), showing $90 prior, $0 empty, and $70 after deleting Shopping across Overview/Trends. Main transaction regression passed (`CD4E144D-737F-408A-A4F8-495E72B561BF.txt`).
- Release simulator build passed, including after label anchors; no-argument iPhone 17e launch showed $0 and Set Budget with no bundled private PDF or fixture strings. Light screenshots inspected for visible bars, negative category totals and zero/partial periods.
- All five prior UI cases passed in isolated Xcode MCP invocations. Final dark/accessibility-medium `adaptiveAnalyticsCharts()` on iPhone 17e passed and screenshots inspected (`/private/tmp/expense-m3-adaptive-5.xcresult`). Restored appearance light and content size large; iPhone 18 Pro Max remains selected. BuildProject succeeded with no errors and final Release succeeded. 35 distinct tests passed. See PRD §11.1.
- M4 implemented and verified above; M6 adds recurring exemption templates.

## Historical M3 verification checklist (completed)

1. Diagnose the actual donut interaction. The integrated UI test currently fails at `ExpenseTrackerIOSUITests.swift:385`, waiting for `Food` navigation bar after tapping a calculated sector coordinate. The preceding fixture asserts $370 net and $4,930 remaining. `CategoryBreakdownCard` uses `.chartAngleSelection(value: $angle)` and converts the plotted dollar selection to cents with `slice(at:)`. Inspect actual chart/frame and gesture behavior. The previous session did not establish whether the coordinate or app gesture was at fault. Use Xcode DocumentationSearch for current Charts APIs, including `chartGesture` and `ChartProxy` selection if appropriate. Ensure real sector taps and category row taps work. Preserve accessibility rather than replacing chart tap coverage with menu-only coverage.
2. Rerun the new UI scenario in isolation with Xcode MCP RunSomeTests. It also exercises edit propagation ($200 Food to $210, category net $125 to $135, overall $370 to $380), negative categories, weekly period details, filtered Trends monthly/current/prior/empty data, actual weekly bar tap, comparison values and custom range validation. Split into smaller UI cases if needed for diagnosis. Inspect actual scroll/plot viewport and selection if bar tap fails. Additional coverage should cover previous/empty Overview months and deletion refresh as required by PRD.
3. Rerun all unit/storage tests after final edits. Previous run passed all 27 (21 prior + 6 new) before small final changes to monthly period advancement and zero chart marks. BuildProject and Release build should pass on final code. Run the five prior UI regression cases separately: `launchNavigateAndManageTransactions`, `suggestsCategoriesLearnsOverridesAndRetainsHistory`, `representativeYearBudgetAndBackdating`, `adaptiveNavigationAndEntry`, `failedSaveShowsFeedbackAndRetainsDraft`. Aggregate XCUI runs previously lost the automation session; isolated RunSomeTests runs produced reliable results. Run sequentially against the same simulator. Existing Overview category IDs are preserved, but tests may need to scroll now that charts precede totals.
4. Validate chart readability and drill-down affordances on light iPhone 18 Pro Max and dark/accessibility-medium iPhone 17e, including zero/negative state and partial-period labels. Capture and inspect screenshots. Restore simulator appearance/content size and original destination afterward if changed. Confirm Release startup remains clean and fixture-free.
5. Record real outcomes in PRD §11.1/§11.2 and update requirement/milestone summaries. Keep FR-005/FR-006 in progress for later M4/M6 integration even when M3 core gate passes. Commit and push verified changes. Proceed to PRD M4 only once the M3 gate passes. M4 covers large purchases, threshold/exemptions, inclusion toggle and combined spending with shared rules.

### Existing local evidence (temporary, may expire)

Xcode MCP RunSomeTests artifact directory:
`/var/folders/v2/psr9byq53xngkkpp35zy6ldm0000gn/T/ActionArtifacts/default/RunSomeTests/`

- `4C37D9F6-6E78-41CC-8FF6-BE988C299009.txt` — 27 passed unit/storage tests, Dec. 30 local time.
- `FF242DBF-E712-4D33-A20F-CD25562A0C20.txt` — 1 failed UI test, Food modal assertion at line 385.
- `test-console-log-2026-12-30T20-28-46-08-00.txt` — failing UI run console log.
- `/private/tmp/expense-m3-first/C665FB12-E0DB-4991-9B69-1DAB597367AE.png` — screenshot before donut tap, exported from the test result. Resize with `sips -Z 850` to a temporary thumbnail before inspecting to avoid oversized tool output.
- Original result bundle under `~/Library/Developer/Xcode/DerivedData/ExpenseTrackerIOS-antsfkavsuqpshgrawqdqdqeuttp/Logs/Test/Test-ExpenseTrackerIOS-2026.12.30_20-28-46--0800.xcresult`. Use `xcrun xcresulttool export attachments` if needed. If expired, reproduce the test and use the new result. Simulator commands may require authorized sandbox escalation.

## Owner workflow

Use Xcode MCP for build/test and Apple API documentation where available. Owner authorized commits and upstream pushes. Use a descriptive subject, explain the changes, then include applicable PRD IDs in a final bullet, for example:

```text
Verified spending charts and transaction drill-down interactions

Fix sector selection and validate filtered periods, edit propagation and adaptive layouts.

- M3 — FR-005, FR-006, NFR-002, NFR-004
```

Keep PRD evidence current and finish each milestone gate before beginning the next. User prefers autonomous progress with material product decisions raised when needed.

## Prompt for the next session

Copy this prompt into a new Codex session opened in this repository.

> Continue implementing ExpenseTrackerIOS from `main`. Read the PRD and this handoff. M1–M4 core simulator gates are verified. Begin M5 (events) according to FR-010, D-010 and INV-001/003, preserving exact shared financial calculations, credit allocation/inclusion, expense-level exemptions, budget history and local-only persistence. Use Xcode MCP for builds and isolated UI tests, record actual evidence in §11, and commit/push with descriptive subject, explanation and relevant milestone/requirement IDs as a final bullet. Advance to M6 only after M5 gate passes. Keep the private PDF out of Git and the app bundle. Ask only for material decisions or real blockers.
