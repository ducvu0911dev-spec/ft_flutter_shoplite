# SHOP-19 performance report

## Device and measurement method

Baseline, hotspot, and profile measurements were captured on 2026-12-19.
Debug scroll remeasurement and manual regression checks were completed on
2026-12-20 using the same physical Samsung Galaxy
A52 (SM-A525F), Android 14 (API 34), in portrait at 1080 × 2400 pixels, density
420 dpi, system text scale 1.0, dark theme for the rebuild/frame captures, and
active refresh rate 90 Hz.
The frame budget is approximately 11.11 ms. The phone remained USB connected and
charging. Flutter is 3.35.7 stable (`adc9010625`), Dart 3.9.2, DevTools 2.48.0,
with Impeller Vulkan rendering. The host is a MacBook Pro Mac16,1 running macOS
27.0 (26A428).

The daytime Phase 3 screen checks used the System setting, which resolved to
light. The final debug scroll remeasurement temporarily selected Dark in the
app to match the baseline appearance, then restored the original System setting.

The baseline source revision is `5ba40b834fc6ca5a06e5667711884dfb4c3f3c53`.
All baseline actions and the baseline profile APK were captured before application
source edits. The two fixes are `aff5a6e` and `ca9f460` on
`feature/SHOP-19-profile-rebuilds`.

Rebuild counts use a debug run. DevTools 2.48.0 exposes **Count widget builds**
under **Performance → Rebuild Stats**. Its redesigned Inspector settings omit
rebuild counters. This report uses that available DevTools counter. The Overall
column counts builds accumulated since Clear, grouped by widget creation site.
Values below represent totals for each named widget type over one action.
A missing row means zero recorded builds. Clear was pressed after navigation,
loading, and keyboard animation settled. Each action was repeated three times,
restoring the initial state between runs.

Scroll frame timing uses a separate `flutter run --profile` run on the same
phone. Enhanced tracing and widget build counting were disabled. Native DevTools
Performance exports supply `flutterFrames`, including build and raster durations
in microseconds and the display refresh rate. The checked-in JSON files retain
these frame records and build-mode metadata from the exports. A janky frame is
counted once when either build or raster duration exceeds 1000000/90 µs. Average
and worst build durations use every frame in the captured action window.

The backend has 24 fixed products, IDs 7001–7024, in ascending order. Product
images were warmed before scrolling. `adb reverse tcp:8000 tcp:8000` connects the
phone to the local API and images. Both debug and profile runs used
`--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1/`. This loopback setup was
verified on this Android device. The user signed in through the normal login UI.

## S1 — Increase one cart quantity

The cart contains Desk lamp (7001), Demo phone (7003), Phone lamp (7004), Ceramic
vase (7005), and Wall clock (7006), each initially quantity one. All five rows
are mounted, with the fifth partially visible. At the top of Cart, tap the first
Increase quantity control at device coordinates (300,594), wait 1.3 seconds, and
capture counts. Decrease at (146,594) before clearing counters for the next run.
The first line changes from 250.000 ₫ to 500.000 ₫. The summary changes from five
items and 3.855.000 ₫ to six items and 4.105.000 ₫.

| Widget | Before runs 1 / 2 / 3 | After runs 1 / 2 / 3 | Reduction |
| --- | --- | --- | --- |
| CartItemTile | 5 / 5 / 5 | 1 / 1 / 1 | 80% |
| ProductThumbnail within cart rows | 5 / 5 / 5 | 1 / 1 / 1 | 80% |
| _CartSummary | 1 / 1 / 1 | 1 / 1 / 1 | 0% |

The page-wide `BlocBuilder` recreated the list delegate and row configurations
on every cart emission. Stable product keys preserved elements while updates
still rebuilt unchanged tiles. The fix uses `buildWhen` for status, failure, and
ordered product membership. Each keyed row uses `BlocSelector` to subscribe to
its own immutable `CartItem`. The summary uses `context.select` for quantity and
total. A removed item can briefly select null and safely produces an empty
widget until the membership rebuild removes its row. The summary's one rebuild
per quantity change remains necessary.

The widget regression test checks that changing the first quantity retains the
other tile's widget configuration, alongside the existing stock, removal, line
total, summary, and empty-cart assertions.

![Cart before, five tile builds](screenshots/shop-19/cart-before.png)

![Cart after, one tile build](screenshots/shop-19/cart-after.png)

## S2 — Type one search character

Open list mode with an empty query and All categories, focus Search products,
and wait for the keyboard. Clear counters, enter `a` through ADB input text,
and wait 1.8 seconds through the 400 ms debounce and successful response. Delete
that character, wait for the original results, and clear counters before the
next run. Five cards are mounted in the reduced viewport and cache area.

| Widget | Before runs 1 / 2 / 3 | After runs 1 / 2 / 3 | Reduction |
| --- | --- | --- | --- |
| ProductCard | 10 / 10 / 10 | 5 / 5 / 5 | 50% |
| ProductThumbnail within cards | 10 / 10 / 10 | 5 / 5 / 5 | 50% |
| _ProductResults | 2 / 2 / 2 | 2 / 2 / 2 | 0% |
| _FilterProgress | 2 / 2 / 2 | 2 / 2 / 2 | 0% |
| ProductSearchField | 0 / 0 / 0 | 0 / 0 / 0 | Zero baseline |

`_CatalogContent` subscribes to all product states and passes the full state to
`_ProductResults`. Entering filtering retains the previous products but recreated
the sliver and its card configurations. The response repeated that work.
The fix extracts a const `_ProductSliver` widget whose `context.select` depends
only on products, with its existing view-mode subscription. Filtering can update
the parent and footer while retaining cards. The response still builds five
cards. `_CatalogEmptyView` replaces the other widget-returning helper in the
touched file. Both classes read styles and state through the existing patterns.

The retained-results test checks that the existing card configuration survives
the debounce, then verifies that the response replaces it with the matching
product. Progress and parent counts remain two, reflecting the filtering and
response states.

![Search before, ten card builds](screenshots/shop-19/search-before.png)

![Search after, five card builds](screenshots/shop-19/search-after.png)

## S3 — Fast catalog scroll

Use list mode, empty query, All categories, hidden keyboard, and the top position.
Warm images by traversing the catalog, then return to the top. The reset uses
repeated downward swipes and can trigger pull-to-refresh, restoring the first
20-item page. Allow it to settle. The measured scroll then includes fetching
the final four products when the pagination threshold is crossed.

Perform five upward swipes at x=540 from y=2000 to y=950 over 300 ms, with a
500 ms pause after each ADB command. Wait another second for scrolling to stop.
Clear the frame chart immediately before each action and pause collection before
export. Return to the top with eight reverse swipes and allow one second to
settle before the next run. The same sequence is used for all profile runs.
ADB process overhead makes the swipe start interval slightly longer than 800 ms.

| Debug widget count | Before runs 1 / 2 / 3 | After |
| --- | --- | --- |
| ProductCard | 28 / 28 / 28 | 28 / 28 / 28 |
| ProductThumbnail | 28 / 28 / 28 | 28 / 28 / 28 |
| _ProductResults | 1 / 1 / 1 | 1 / 1 / 1 |

The scroll action's rebuild counts stayed equal to baseline. The cart quantity
and search debounce fixes improved their targeted actions. During this scroll,
pagination changes the product list and therefore still rebuilds its sliver.
The after captures also show one `_ProductSliver` build per run. The device's
display mode and text scale and the backend's complete 24-product response were
checked against the baseline before repeating the sequence.

An additional capture started immediately after the warm-up reset recorded
36 card builds, three results builds, and two sliver builds. It is retained as
an unsettled-start result. The final comparison uses a one-second settling
interval after the warm-up reset and between runs. The higher count remains
available in the [raw capture](evidence/shop-19/scroll-debug-after-unsettled.txt)
and [screenshot](screenshots/shop-19/scroll-debug-after-unsettled.png).

![Debug scroll before](screenshots/shop-19/scroll-debug-before.png)

![Debug scroll after](screenshots/shop-19/scroll-debug-after.png)

| Profile metric | Before runs 1 / 2 / 3 | After |
| --- | --- | --- |
| Frame count | 357 / 357 / 356 | 371 / 358 / 360 |
| Average build time, ms | 1.295 / 1.292 / 1.238 | 1.227 / 1.214 / 1.195 |
| Worst build time, ms | 13.513 / 6.525 / 6.129 | 5.508 / 5.925 / 6.059 |
| Janky frames | 6 / 2 / 5 | 4 / 5 / 4 |

![Profile baseline scroll](screenshots/shop-19/scroll-profile-before.png)

![Profile after scroll](screenshots/shop-19/scroll-profile-after.png)

The three after runs show no observed frame-time regression. Average build time
is slightly lower, worst build time is within or below the baseline range, and
janky frame counts remain within baseline variation. These short runs support
a no-regression observation. Establishing statistical significance for a scroll-speed improvement requires
more runs. Both passes used Dart, Embedder, and GC timeline
streams. An initial after pass with different recording settings was rejected.

## Evidence and verification

The [evidence directory](evidence/shop-19/) contains three before and after
DevTools text captures per hotspot, baseline scroll rebuild captures, and
profile frame records. The [setup log](evidence/SHOP-19-phase-1-verification.txt)
records device discovery and the initial iOS setup attempt. Hot-restart captures
with stale source locations and captures made with counting disabled were
rejected. The final after captures came from a fresh debug build with enabled
counting and current source locations. Screenshots above were visually reviewed.

Changed Dart files were formatted. `flutter analyze` reports no issues.
`flutter test --reporter expanded` passes all 304 enabled tests with eight
opt-in tests skipped. Existing tests exercise list and grid layouts, search and
category behavior, retained results, pagination, refresh, error retry, favorites,
cart stock controls, removal, and loading, success, error, and empty states.
The physical-device regression checks on 2026-12-20 passed for list/grid
switching, category filtering, search and clear, favorite selection/removal,
cart quantity changes, stock limits, removal, empty states, and error retry.
The first cart item stopped at its stock cap of 12, with its increment control
disabled. Removing all rows displayed the empty cart and Browse products action.
The original five products were subsequently restored to quantity one each,
with the original total of 3.855.000 ₫. The favorite selection was also restored.

A temporary host-side proxy forwarded the real backend's GET responses. For a
unique search it added a five-second delay, allowing the progress indicator and
retained results to be captured. It then returned HTTP 503 for another unique
search. The friendly error and Try again appeared. Removing the fault and
retrying produced the backend's real empty response, and clearing search returned
to the normal catalog. These are controlled fault-injection checks. The normal
USB backend mapping was restored after capture. Initial LoadingView behavior
and cart restore failures are additionally covered by the automated tests.

The [manual check log](evidence/shop-19/manual-checks.txt) records the results.
Representative captures show [grid success](screenshots/shop-19/manual-grid.png),
[favorites](screenshots/shop-19/manual-favorites.png),
[loading with retained products](screenshots/shop-19/manual-loading.png),
[empty search](screenshots/shop-19/manual-search-empty.png),
[HTTP 503](screenshots/shop-19/manual-error.png),
[empty cart](screenshots/shop-19/manual-cart-empty.png), and
[restored cart](screenshots/shop-19/manual-cart-restored.png).

No dependencies or application rebuild logging were added. The touched files
contain no widget-returning private helper methods or const-constructor hints.

## Acceptance review

| Requirement | Verification |
| --- | --- |
| Device, versions, modes, and three baseline scenarios | Environment and S1–S3 tables |
| Two hotspots with causes and course techniques | S1 row selectors and S2 const sliver selector |
| Separate commits with measured before/after numbers | `aff5a6e` and `ca9f460` |
| At least 50% fewer affected widget builds | Cart 80%, search 50%, three runs each |
| DevTools before/after screenshots for each hotspot | S1 and S2 screenshots |
| Same-device profile scroll comparison | S3 frame records and summary, no observed regression |
| Behavior and loading/success/error/empty states | Physical-device checks and 304 passing tests |
| Const hints, helper methods, formatting, analysis | Source audit, format check, clean analyzer |
| Three concrete follow-up checks | Final section below |
| README report link and AI usage log | Updated |

Phase 3 technical verification is complete. Phase 4 still requires the PR,
10-minute mentor walkthrough, review and approval, and merge to main. The mentor
demonstration and delivery approval remain outstanding Definition of Done items.

## What I would check next

- Measure favorite toggles in list and grid mode and verify that only the
  selected heart updates through the existing per-product selector.
- Measure pagination loading and failure emissions against retained card counts,
  including retry with the same products and scroll position.
- Compare cold and warmed image scroll traces and inspect decoded thumbnail
  dimensions before considering a `cacheWidth` adjustment.
