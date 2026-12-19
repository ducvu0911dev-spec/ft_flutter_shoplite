# SHOP-18 error handling matrix

Verified on 2026-12-19 with Flutter 3.35.7. The evidence uses deterministic
repository, Bloc, and widget tests, plus an Android 16 emulator running
against a local fixture. The result column records the final outcome after
the Phase 2 fixes. The evidence IDs identify individual log lines.

[Verification log](evidence/SHOP-18-verification.txt) ·
[Android mentor clip](demos/shop-18-error-handling.mp4) ·
[Phase 1 release and error probe checks](evidence/SHOP-18-phase-1-verification.txt)

| Screen | Scenario | Expected behavior | Result | Evidence |
| --- | --- | --- | --- | --- |
| Login | Offline | Connection message and Retry. The spinner ends and both fields retain their values. Retry submits once. | Pass | W01, W33 |
| Login | Timeout | Timeout message and Retry. Fields are enabled and the next attempt can succeed. | Pass | W02 |
| Login | Invalid credentials (HTTP 400) | Show the incorrect-email-or-password message. The spinner ends and the form can be corrected. Retry is absent. | Pass | R01, W03 |
| Login | HTTP 5xx | Service-unavailable message and working Retry. The form stays editable. | Pass | R02, W04 |
| Product list, first load | Offline without cache | The first-load spinner gives way to a connection error and Try again. The next request restores results. | Pass | W05 |
| Product list, first load | Offline with expired cache | Restore saved products and categories from Hive. Show the offline banner and Retry. | Pass | R03, W06 |
| Product list, first load | Timeout | Show the timeout message after loading ends. Try again restores the list. | Pass | W07 |
| Product list, first load | HTTP 5xx | Show the service-unavailable message after loading ends. Try again restores the list. | Pass | W08 |
| Product list, first load | Malformed JSON | Show a safe unexpected-data message. No spinner, raw payload, or Retry. | Pass | R04, W09 |
| Search or filter | No results | Show the matching empty state and Clear filters. Clearing the filters restores the catalog. | Pass | W10 |
| Search or filter | Offline without cache | Show the connection message and Try again for the active search. The empty state stays hidden. | Pass | W06, B01 |
| Pagination footer | Offline | Keep the existing cards, end the footer spinner, and offer Retry for the same next page and offset. | Pass | W11, W12 |
| Pagination footer | Malformed data | Keep existing products and show the parse message in the footer. Retry is absent. | Pass | W13 |
| Product list, pull-to-refresh | Offline | Keep displayed cards and filters. End the refresh indicator and provide a working Retry in the failure message. | Pass | W14 |
| Product list, pull-to-refresh | Offline with saved data | Keep the displayed products and show the SHOP-16 banner. Retry forces a request and clears the banner on recovery. | Pass | W15 |
| Product list, pull-to-refresh | Parse error with existing results | Keep the visible results and banner, end refreshing, and show a parse message without Retry. | Pass | W16 |
| Product detail | Offline | End loading, show a connection message, and retry the same item. | Pass | W17, D01 |
| Product detail | Timeout | End loading, show the timeout message and Try again, and load the product on recovery. | Pass | W18 |
| Product detail | HTTP 404 | Show Product not found without a status code or Retry. | Pass | R05, W19 |
| Product detail | HTTP 5xx | End loading, show the service-unavailable message and Try again. The next request loads the same item. | Pass | W20, D02 |
| Product detail | Malformed JSON | End loading and show the unexpected-data message without Retry. | Pass | R04, W21 |
| Checkout | Offline | End submission, retain all shipping fields and cart contents, and place the order on Retry. | Pass | R06, W22 |
| Checkout | Timeout | End submission, retain the cart, and offer working Retry. | Pass | R07, W23 |
| Checkout | HTTP 5xx | End submission, retain the cart, and offer working Retry. | Pass | R08, W24 |
| Checkout | Malformed response | End submission and retain the cart. Show the parse message without a Retry action. | Pass | W25 |
| Checkout | Empty cart | Show the empty-cart message and Browse products. The order button is absent. | Pass | W26 |
| Checkout | Cart save fails after order confirmation | Offer Retry clearing cart and reach confirmation after a successful local write. Only one order was placed. | Pass | W27 |
| Cart | Empty cart | Show the empty-cart message and provide a way back to the catalog. | Pass | W22, W28 |
| Favorites | Empty favorites | Show the empty state. The user can browse products. | Pass | W29 |
| Cart and favorites | Local restore fails | Show a failure instead of an empty list. A recoverable restore can retry. | Pass | W30 |
| Order success | `/order-success` opened without a recent order | Redirect to the catalog without displaying a confirmation. | Pass | W22 |
| Startup | Auth restoration throws | Leave splash, show login, and show the safe message. | Pass | W31 |
| Settings | Theme save fails | Roll back to the last saved theme and emit an `UnknownFailure`. | Pass | B02 |
| Catalog Bloc | Unexpected exception during first load | Emit loading then `UnknownFailure`. Report the exception type and stack once and omit its raw message. | Pass | B03 |
| Settings, debug | Throw sync error | Report one stack trace. Replace the failing widget with a friendly message and keep Settings usable. | Pass | D03, W32 |
| Settings, debug | Throw async error | Report one stack trace and keep the app process and Settings open. | Pass | D04 |
| Settings, release | Open Settings | Standard controls remain visible. The fault selector and test buttons are absent. | Pass | D05 |
| Global | Forced widget build failure | Render the friendly fallback. The raw exception text is absent. | Pass | W32 |

The same run verified startup loading and redirect (W38), successful login
(W34), first-load catalog loading and empty results (W05, W35), detail loading
and success (W17), cart and favorites loading and restored content (W29, W36),
checkout submission and confirmation (W22), and Settings theme persistence
and logout failure (W37, W39). Order success displays a completed order or
redirects to the catalog when the order is missing (W22).

## Defects fixed during SHOP-18

Phase 2 fixed the catalog losing visible results on a nonrecoverable refresh,
the pagination footer showing Retry for parse errors, and the detail spinner
continuing after an unexpected exception. It also added explicit recoverable
actions for login and checkout and distinguished local restore failures from
empty cart and favorites states. Related tests cover each fix.
