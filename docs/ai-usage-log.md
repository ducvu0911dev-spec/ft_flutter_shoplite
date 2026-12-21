# AI usage log

## Scope and provenance

This log consolidates the dated local session notes into one entry per ticket.
It covers SHOP-2 through SHOP-19 and the current SHOP-20 work. SHOP-1 is excluded
by the learner's instruction. The Day field records actual work dates, including
ranges for phased work. Ticket numbers identify work items rather than consecutive
calendar days. Prompt summaries are reconstructed summaries, not verbatim transcripts.

The earlier underscore-named local log supplied the historical notes. Its detailed
phase records remain local. This hyphenated file is the tracked log for subsequent
entries. Historical deferrals describe the decision at the time. Later tickets
may implement that work. Recorded test/device checks were performed through
Codex tools and are distinct from mentor review or the learner's live walkthrough.

## SHOP-2 — Project foundation

- **Day** 2026-11-24.
- **Task** Project foundation.
- **Tool** Codex.
- **Prompt summary** Initialize ShopLite with feature-first Clean Architecture, shared themes, linting, and setup guidance.
- **Accepted** Generated the Flutter foundation, feature folders, Material 3 themes, placeholder, appearance test, and README.
- **Changed or rejected and why** Deferred feature logic, networking, and routing because the foundation ticket covered structure and setup.

## SHOP-3 — Networking and failures

- **Day** 2026-11-26.
- **Task** Networking and failures.
- **Tool** Codex.
- **Prompt summary** Add centralized Dio configuration, safe error mapping, and verification.
- **Accepted** Added the remote guard, domain failures, request configuration, sanitized debug logging, and deterministic failure tests.
- **Changed or rejected and why** Excluded header/body logging to avoid exposing credentials. Later backend alignment replaced the initial DummyJSON configuration with the supplied ShopLite API contract.

## SHOP-4 — Shared widgets and routing

- **Day** 2026-11-30.
- **Task** Shared widgets and routing.
- **Tool** Codex.
- **Prompt summary** Build shared loading/error/empty controls and the router skeleton.
- **Accepted** Added themed reusable controls, centralized routes, a debug showcase, tests, and layout captures.
- **Changed or rejected and why** Changed button layout after narrow-screen testing exposed text overflow. Flexible text fixed the generated layout. Deferred authentication until its ticket.

## SHOP-5 — Authentication data and domain

- **Day** 2026-12-01.
- **Task** Authentication data and domain.
- **Tool** Codex.
- **Prompt summary** Implement authentication contracts, DTOs, guarded login, and secure persistence, then align with the supplied backend.
- **Accepted** Added auth entities/repository, validated response mapping, secure session storage, configurable API URL, and composition-root injection.
- **Changed or rejected and why** Replaced the initial external API assumptions with the supplied backend contract. Rejected token-bearing diagnostics and deferred refresh-token behavior because it was outside scope.

## SHOP-6 — Authentication Bloc and UI

- **Day** 2026-12-02.
- **Task** Authentication Bloc and UI.
- **Tool** Codex.
- **Prompt summary** Implement startup restoration, login validation, guarded routing, and logout in phases.
- **Accepted** Added AuthBloc, immutable states, validated login, session restoration, route guards, tests, and native verification.
- **Changed or rejected and why** Changed the login identifier to email after the approved backend handoff. Deferred bloc_test because the then-current SDK/generator constraints failed dependency resolution, using direct stream tests.

## SHOP-7 — Catalog data and domain

- **Day** 2026-12-05 to 2026-12-06.
- **Task** Catalog data and domain.
- **Tool** Codex.
- **Prompt summary** Map the custom product API, add its repository, and load products/categories concurrently.
- **Accepted** Added domain entities, validated DTOs, guarded endpoints, repository filtering, and GetCatalogStart with concurrent requests.
- **Changed or rejected and why** Used the documented items/offset/price_minor contract. Pagination metadata was subsequently corrected in SHOP-11 because local filtering can shorten a page without exhausting server results.

## SHOP-8 — Product list

- **Day** 2026-12-08 to 2026-12-10.
- **Task** Product list.
- **Tool** Codex.
- **Prompt summary** Implement product state, the authenticated catalog, and device verification.
- **Accepted** Added ProductBloc states, keyed lazy product cards, shared thumbnail fallback, screen states, and responsive/device tests.
- **Changed or rejected and why** Added a responsive grid in an approved follow-up. Retained direct stream testing because of the recorded bloc_test dependency conflict. Historical price display was subsequently corrected by the VND follow-up.

## SHOP-9 — List/grid toggle

- **Day** 2026-12-11.
- **Task** List/grid toggle.
- **Tool** Codex.
- **Prompt summary** Add a page-scoped layout switch and verify responsive rendering.
- **Accepted** Added ViewModeCubit, list/grid actions, lazy keyed builders, and shared price/rating widgets.
- **Changed or rejected and why** Adjusted the grid after the first Android landscape capture showed ratings outside the initial viewport. Kept view mode page-local to match its UI scope.

## SHOP-10 — Search and categories

- **Day** 2026-12-11.
- **Task** Search and categories.
- **Tool** Codex.
- **Prompt summary** Add debounced search, category filters, retained results, and retry.
- **Accepted** Added a shared restartable filter handler, 400 ms debounce, search controller, category chips, and query-aware empty state.
- **Changed or rejected and why** Kept previous products visible during filtering to preserve context. Made filter controls scrollable for reduced keyboard viewports. Further pagination remained with SHOP-11.

## SHOP-11 — Pagination and refresh

- **Day** 2026-12-11 to 2026-12-13.
- **Task** Pagination and refresh.
- **Tool** Codex.
- **Prompt summary** Implement paging, same-offset retry, refresh, and stale-response handling.
- **Accepted** Added paging/refresh state, request invalidation, sliver scrolling, footer feedback, and deterministic race tests.
- **Changed or rejected and why** Changed pagination to follow server offset, limit, and total because locally filtered item counts do not describe server page exhaustion. Late superseded results are discarded.

## SHOP-12 — Product details

- **Day** 2026-12-13.
- **Task** Product details.
- **Tool** Codex.
- **Prompt summary** Implement authenticated detail navigation, states, carousel, stock feedback, and retry.
- **Accepted** Added the nested route, detail Cubit, product loading/mapping, responsive detail screen, tests, and documentation.
- **Changed or rejected and why** Deferred the real cart action to SHOP-13 to respect ticket scope. Retained Flutter stream tests after bloc_test dependency resolution failed.

## SHOP-13 — In-memory cart and prices

- **Day** 2026-12-15.
- **Task** In-memory cart and prices.
- **Tool** Codex.
- **Prompt summary** Implement cart quantities, stock limits, totals, shared badges, and product integration.
- **Accepted** Added immutable cart items/state, ordered events, keyed tiles, integer-hundredths totals, selectors, and stock-aware add controls.
- **Changed or rejected and why** Replaced the earlier dollar-sign display in the VND follow-up with shared Vietnamese dong formatting. Integer arithmetic supports consistent quantity and total calculations.

## SHOP-14 — Persistent cart

- **Day** 2026-12-15.
- **Task** Persistent cart.
- **Tool** Codex.
- **Prompt summary** Persist a versioned cart snapshot and restore/edit it safely across restarts.
- **Accepted** Added the Hive-backed repository, validated snapshot mapping, startup restore, serialized saves, and offline restart evidence.
- **Changed or rejected and why** Changed publication ordering to follow successful persistence so a failed save preserves the previous visible cart. Corrupt/unsupported snapshots follow the recorded cleanup policy.

## SHOP-15 — Favorites and theme settings

- **Day** 2026-12-16.
- **Task** Favorites and theme settings.
- **Tool** Codex.
- **Prompt summary** Add local favorites, shared heart controls, and persisted System/Light/Dark settings.
- **Accepted** Added versioned favorite snapshots, sequential toggles with rollback, guarded favorites/settings screens, and startup theme loading.
- **Changed or rejected and why** Grouped debug shortcuts to make app-bar space. Saved theme is loaded before runApp so the first frame uses the selected preference. Later approved tab navigation moved screen access to bottom destinations.

## SHOP-16 — Offline catalog

- **Day** 2026-12-16.
- **Task** Offline catalog.
- **Tool** Codex.
- **Prompt summary** Add catalog caching, expiry, recoverable stale fallback, and retry feedback.
- **Accepted** Added a cache policy with an injectable clock, raw-response storage with DTO decoding, a ten-minute TTL, and a pinned offline banner.
- **Changed or rejected and why** Rejected clearing the stale banner after appending one fresh page because earlier displayed pages can remain stale. Temporary expiry demonstrations used an isolated device clock.

## SHOP-17 — Checkout and architecture note

- **Day** 2026-12-17.
- **Task** Checkout and architecture note.
- **Tool** Codex.
- **Prompt summary** Implement checkout submission, order confirmation, and architecture/verification notes.
- **Accepted** Added checkout contracts, repository/Bloc, shipping validation, shared totals, duplicate-submit protection, and post-order cart-clear recovery.
- **Changed or rejected and why** Moved the checkout action into a fixed footer after widget testing showed a SnackBar obscuring retry. The native demo used a provisional local fixture and did not prove the pending trainer endpoint.

## SHOP-18 — Error handling

- **Day** 2026-12-18 to 2026-12-19.
- **Task** Error handling.
- **Tool** Codex.
- **Prompt summary** Add controlled debug faults, global error handling, consistent failure UI, and regression evidence.
- **Accepted** Added failure mapping/visibility, recoverable retry, safe fallback screens, local-save rollback, and a documented error matrix.
- **Changed or rejected and why** Separated accepted-order cart-clear recovery from order submission to prevent duplicate orders. Fault controls stay debug-only. Failed edits preserve prior user data.

## SHOP-19 — Performance evidence and navigation follow-up

- **Day** 2026-12-19 to 2026-12-20.
- **Task** Performance evidence and navigation follow-up.
- **Tool** Codex.
- **Prompt summary** Measure before/after rebuilds and profile scrolling, fix two hotspots, and implement the approved bottom tabs.
- **Accepted** Measured on the physical Samsung SM-A525F. Cart tile builds fell from five to one and search card builds from ten to five. Added selectors, a const sliver, screenshots, reports, and state-preserving tabs.
- **Changed or rejected and why** Rejected stale-location and counting-disabled captures, then repeated from a fresh build. Retained a separate 36-build unsettled scroll result. Settled scroll counts stayed 28. Used profile mode for frame timing. Tab UI verification followed the earlier performance captures.

## SHOP-20 — Tests and retrospective, Phases 1–4

- **Day** 2026-12-20 to 2026-12-21.
- **Task** Tests and retrospective, Phases 1–4.
- **Tool** Codex.
- **Prompt summary** Commit completed phases, add isolated data/Bloc tests, and consolidate the AI usage retrospective.
- **Accepted** Added nine data tests and five bloc_test cases with real subjects and mocked boundaries. Committed Phase 1 as 7f54218 and Phase 2 as b091d11. Added this tracked log, retrospective, snippet explanation, and test guidance. Phase 4 demonstrated a failing price-mapping test and restored it, separated existing storage/live checks from default discovery, and verified 280 default tests, 40 storage checks, and seven explicit live checks. A fresh export passed 280 default tests with seed 21 after offline dependency resolution.
- **Changed or rejected and why** Changed generator/annotation versions to resolve the existing SDK constraints and made two datasource classes mockable. Replaced a synchronous product-failure mock with a failed Future after verify caught a missing category call. Replaced unused real Hive setup in auth tests with a mock, and file reads in mapping tests with in-memory fixtures, to meet isolation requirements. Preserved legacy real-storage/network checks through explicit verification commands. An initial audit missed the indirect auth cache dependency, which analysis exposed and the zero-interaction mock resolved. Actual-host-offline probing remains a separate manual action. PR publication was authorized on 2026-12-21. Mentor approval and merge remain pending.

## App demo recording follow-up

- **Day** 2026-12-21.
- **Task** Record the current app walkthrough including login, bottom navigation, and checkout.
- **Tool** Codex, Android Debug Bridge, FFmpeg, and the Video Understanding skill.
- **Prompt summary** Record the running app against the local backend, demonstrate login with the supplied test account, and add checkout for Finn Vu. After discovering the missing backend checkout route, the learner explicitly chose a clearly labeled temporary mock for confirmation.
- **Accepted** Captured a real Galaxy A52 walkthrough of sign-in, catalog list/grid, search, favorites, cart quantities/totals, and theme settings. Added checkout with Finn Vu and fictional shipping details, the actual backend error, and a labeled mock confirmation (order 90020, five items, total 3.855.000 VND) followed by the cleared cart. Linked the 102-second video in README. Reviewed sampled video frames, inspected the final labeled confirmation and empty-cart frames, and decoded the final MP4 successfully; final metadata reports 101.5 seconds, 720 × 1600, 30 fps, no audio.
- **Changed or rejected and why** Filled the password before recording and kept it masked. Converted the recording to H.264, trimmed repeated form entry/idle confirmation footage, and held the real error frame for readability. The live backend exposes auth/catalog routes but returns 404 for checkout, so success is explicitly labeled as a mock rather than represented as a real backend order. The 404 disables resubmission, so the mock used a fresh checkout form. The proxy only mocked checkout, forwarded other requests to the existing backend, and was stopped afterward; the device connection was restored. Kept credentials and temporary scripts out of the repository. Restored the temporary favorite and System theme; mock success cleared the local cart normally. No application code changed, so Flutter tests and analysis were not rerun for this media/documentation-only follow-up.

## Retrospective

The following first-person text is an evidence-based draft for the learner to
review and personalize before the mentor walkthrough.

AI helped most with repetitive implementation and turning requirements into testable
states. It drafted DTOs, repository boundaries, Bloc handlers, and test arrangements,
while the existing architecture kept those changes reviewable. The performance work
was especially useful because measurements connected a proposed selector change to
actual rebuild counts on a physical device.

Two mistakes changed how I assess generated work. In SHOP-4, the initial shared
button layout overflowed on narrow screens. Layout testing exposed the problem,
and flexible text corrected it. In SHOP-20, a generated product-failure mock threw
synchronously. That stopped startup before the category request began, so the
repository-call assertion failed. Returning an asynchronously failed Future matched
the real repository boundary and preserved the strict assertion. Passing state
assertions alone would have missed that test setup problem.

Before accepting AI output, I will verify the API contract, monetary units, optional
field defaults, failure types, and dependency compatibility. I will inspect the diff,
run formatting and analysis, and require tests that can detect incorrect behavior.
I will check mock boundaries and call counts, validate persistence and retry ordering,
and keep credentials out of fixtures and logs. Performance claims need recorded
baselines, the same action and device, and the correct build mode.

I would record decisions and rejected suggestions in the tracked log immediately,
instead of reconstructing them from scattered phase notes later. I also want smaller
changes with a clear verification step before adding more features. A generated
explanation is preparation for the mentor discussion. Understanding must be shown
by explaining and changing the code during the walkthrough.

## AI-generated snippet explained line by line

This excerpt from [cart_page.dart](../lib/features/cart/presentation/pages/cart_page.dart#L96)
was introduced during the approved SHOP-19 work in commit `aff5a6e`.
It is inside `_CartRow.build`, where `productId` identifies the row.

```dart
return BlocSelector<CartBloc, CartState, CartItem?>(
  selector: (state) => state.itemForProduct(productId),
  builder: (context, item) => item == null
      ? const SizedBox.shrink()
      : CartItemTile(key: ValueKey(productId), item: item),
);
```

1. Return a `BlocSelector` that observes `CartBloc`, receives `CartState`, and
   selects a nullable `CartItem`. Bloc-driven updates compare the selected value
   before invoking the builder.
2. Select the item with this row's product ID. A quantity edit creates a new
   immutable item while keeping the other item references, so those other
   selections compare equal.
3. Build using the selected item. It can be null when a removal event reaches
   the selector before the parent membership update removes the row.
4. Return an empty const widget for that transient null selection, avoiding
   dereferencing a removed item.
5. Build the tile with the current item and a stable product key. The key
   preserves element identity as the list changes. Quantity changes still update
   the tile because its selected item changes.
6. Close and return the selector widget.

The five-to-one measurement belongs to the combined fix. The parent uses
`buildWhen` for membership/status/failure changes and the summary selects its
own totals. Ancestor or theme updates can also rebuild widgets. Mutating a
selected item in place would undermine identity-based change detection.

For the live explanation, be prepared to describe why the item is nullable,
why immutability matters, and why a key alone did not prevent the old rebuilds.
The learner's explanation without notes and mentor approval remain walkthrough
requirements.

## Verification status

Phase 4 technical checks passed on 2026-12-21. Default `flutter test` passed
280 tests with zero skips in normal order and with seed 20. A fresh project export
resolved dependencies offline and passed those 280 tests with seed 21. A clean
detached checkout of d7121f9 subsequently passed analysis and both the 280-test
default suite and 40-test storage suite with seed 21. Phase 4 was committed
and pushed after explicit user authorization on 2026-12-21. The 40
existing Hive persistence checks passed separately, preserving all 320 previously
enabled tests across the two suites. Seven existing live checks passed against
the local backend. The actual-host-offline check remains an explicit manual
probe and was not run because it requires disconnecting the test machine.

The deliberate price mutation produced expected 250000 versus actual 2500.0.
The production file was restored byte-for-byte and its three DTO tests passed.
Analysis is clean. This phase introduces test/documentation changes. The small
production testability/annotation changes and toolchain pins from Phase 1 are
listed in the prepared PR description.

The retrospective remains a first-person draft for the learner to review. The
live test/mock/AI-case explanation, independent snippet explanation without notes,
mentor approval and merge remain pending. PR publication was authorized on
2026-12-21.
