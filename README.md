# ShopLite

ShopLite is a learning project for a shopping app using feature-first Clean
Architecture. The SHOP-2 foundation provides an empty feature structure, lint
rules, and a Material 3 placeholder home screen that follows the device's light
or dark appearance. SHOP-3 adds shared networking and safe error mapping.
SHOP-4 adds reusable UI states and a centralized router with home/login
placeholders and a debug-only widget showcase. SHOP-5 adds the login data/domain
layers and secure session persistence against the local ShopLite backend.
SHOP-6 Phase 1 adds AuthBloc. Phase 2 connects a validated login page, startup
restoration, splash, route guards, and home logout. Phase 3 records the live Android
login/error/restart flow and prepares Sprint 1 review evidence. SHOP-7 Phase 1
adds catalog domain types and DTO mapping. Phase 2 integrates catalog API calls
through the products repository. Phase 3 adds concurrent catalog startup and
final verification. SHOP-8 Phase 1 adds the product list Bloc and state.
Phase 2 connects the authenticated home route to the product list screen.
Phase 3 verifies the screen on Android and captures evidence for review.
SHOP-9 adds a list and responsive grid toggle to the product catalog.
SHOP-10 adds debounced product search and category filters.
SHOP-11 adds infinite scrolling and pull-to-refresh to the catalog. SHOP-12 adds
product detail with deep links, an image carousel, and stock feedback.
SHOP-13 adds the in-memory cart, an authenticated cart screen, and a live
cart badge on the product list and detail screens. SHOP-14 adds local cart
storage and restores the cart at launch. SHOP-15 adds local favorites and a
settings screen with a saved theme preference and logout. SHOP-16 adds an
offline catalog cache with a 10-minute TTL and a retry banner.

## App demo

[Watch the 102-second Android walkthrough](docs/demos/shoplite-app-demo.mp4)
(silent, portrait, 720 × 1600). Recorded on a Samsung Galaxy A52 (SM-A525F),
Android 14, on 2026-12-21 against the local backend. The login form starts
with the supplied demo account filled in and the password masked.

- 00:00–00:05: sign in and open Home.
- 00:05–00:19: catalog list/grid toggle.
- 00:19–00:26: search for `phone` and clear the query.
- 00:26–00:34: favorite a product and open the Favorite tab.
- 00:34–00:50: change a cart quantity and restore it; the total updates.
- 00:50–01:01: open Setting, select Dark, restore System, and return Home.
- 01:01–01:28: enter Finn Vu and fictional shipping details; show the live
  backend's checkout error with the cart preserved.
- 01:28–01:42: show a fresh checkout submission, confirmation for Finn Vu,
  and the cleared cart under a **MOCK CHECKOUT - DEMO ONLY** banner.

The live backend has no `POST /api/v1/carts/add` route (HTTP 404). With the
learner's approval, a temporary local mock returned order ID 90020 for the
confirmation segment only. No backend order was created. Shipping details
remain in the app, as described in the mock checkout contract below.

The temporary favorite was removed and System theme restored. The successful
mock checkout cleared the local cart through the app's normal flow. The mock
was stopped and the device's original backend connection restored afterward.

## Setup and run

### Prerequisites

- Flutter 3.35.7 stable (includes Dart 3.9.2), or a compatible stable release.
- Git.
- For Android: Android Studio, the Android SDK, and an Android emulator or a
  physical device with USB debugging enabled.
- For the optional web target: Google Chrome.

Run `flutter doctor` and resolve any Android toolchain issues it reports. If
requested, accept the Android SDK licenses with `flutter doctor --android-licenses`.
Create an emulator in Android Studio's Device Manager and start it, or connect
your Android device.

```sh
git clone https://github.com/ducvu0911dev-spec/ft_flutter_shoplite.git
cd ft_flutter_shoplite
flutter pub get
flutter devices
flutter run -d <device-id>
```

Replace `<device-id>` with the Android device ID printed by `flutter devices`.
To list and launch an existing emulator from the terminal:

```sh
flutter emulators
flutter emulators --launch <emulator-id>
```

Alternatively, run the web target with `flutter run -d chrome`.
No private API keys or environment files are required. Auth login uses the
ShopLite backend and requires a reachable server; session restoration is
local-only.
The first Android build needs internet access to download Gradle dependencies.

## Folder structure

```text
lib/
├── main.dart
├── app_dependencies.dart
├── core/
│   ├── network/
│   │   ├── api_config.dart
│   │   ├── dio_client.dart
│   │   ├── auth_interceptor.dart
│   │   ├── safe_logging_interceptor.dart
│   │   └── base_remote_data_source.dart
│   ├── error/
│   │   └── app_failure.dart
│   ├── storage/
│   ├── widgets/
│   │   ├── app_button.dart
│   │   ├── loading_view.dart
│   │   ├── error_view.dart
│   │   ├── empty_view.dart
│   │   ├── offline_banner.dart
│   │   ├── splash_page.dart
│   │   └── widget_showcase_page.dart
│   ├── router/
│   │   ├── app_routes.dart
│   │   ├── app_router.dart
│   │   ├── auth_route_guard.dart
│   │   └── router_refresh_notifier.dart
│   └── theme/
│       └── app_theme.dart
└── features/
    ├── auth/
    │   ├── data/
    │   │   ├── datasources/
    │   │   │   ├── auth_remote_data_source.dart
    │   │   │   └── auth_local_data_source.dart
    │   │   ├── models/ (login_response_dto, auth_user_dto, generated parts)
    │   │   └── repositories/auth_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/auth_user.dart
    │   │   └── repositories/auth_repository.dart
    │   └── presentation/
    │       ├── bloc/ (events, Bloc, state, generated Freezed source)
    │       └── pages/login_page.dart
    ├── products/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    │       ├── bloc/ (ProductBloc, its state and events, ViewModeCubit)
    │       ├── pages/product_list_page.dart
    │       └── widgets/ (product_card, product_grid_item, product_thumbnail,
    │                     product_price_rating, product_search_field,
    │                     product_category_chips)
    ├── cart/
    │   ├── data/
    │   ├── domain/ (CartItem and CartRepository)
    │   └── presentation/
    │       ├── bloc/ (CartBloc, events, and Freezed state)
    │       ├── pages/cart_page.dart
    │       └── widgets/ (cart_item_tile, cart_badge_button)
    ├── favorites/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    ├── checkout/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    └── settings/
        ├── data/
        ├── domain/
        └── presentation/
test/
├── app_test.dart
├── core/
│   ├── error/app_failure_test.dart
│   ├── network/network_test.dart
│   ├── widgets/shared_widgets_test.dart
│   └── router/app_router_test.dart
├── features/auth/ (DTO/repository, Bloc, and login-page tests)
├── support/auth_fixtures.dart
└── manual/network_scenarios_test.dart
```

Empty directories contain `.gitkeep` so they survive a clone. Remove a directory's
`.gitkeep` when adding its first implementation file.

## Architecture rules

- Organize feature code under its feature's `data`, `domain`, and `presentation`
  directories.
- `domain`: pure Dart entities, repository contracts, and use cases. Do not import
  Flutter, UI code, or data implementations here.
- `data`: data sources, models/mappers, and implementations of domain repository
  contracts. Dependencies point toward `domain`.
- `presentation`: screens, widgets, and future state management. Use domain
  contracts/use cases; do not call data sources directly.
- `core`: shared infrastructure and widgets. Keep it independent of features.
- `main.dart` is the application entry point and composition root. It configures
  `MaterialApp.router`, injects the auth and catalog dependencies, and owns the
  router for the app lifetime.
- Define colors and app themes in `core/theme/app_theme.dart`. Read colors and
  typography through `Theme.of(context)` in UI code. System is the default
  theme setting and follows the device appearance.
- Prefer `const` constructors and collections wherever possible.
- Dio is the shared HTTP dependency, pinned to an exact version in
  `pubspec.yaml` with its resolved dependencies tracked in `pubspec.lock`.
  SHOP-4 adds `go_router` for navigation. SHOP-5 adds secure storage and
  Freezed/JSON code generation for auth. SHOP-6 adds auth state management,
  login UI, and route protection. SHOP-7 integrates the product catalog endpoints.

## Network setup (SHOP-3)

`lib/core/network/api_config.dart` is the single source of API configuration.
`API_BASE_URL` is a build-time `--dart-define`, defaulting to
`http://10.0.2.2:8000/api/v1/` for Android emulator development. A missing trailing
slash is normalized. Connect, send, and receive timeouts remain 10 seconds.
`DioClient(tokenProvider: provider).dio` sets JSON `Accept`/`Content-Type` headers.
All endpoint paths are relative, for example `auth/login`; do not repeat
`/api/v1` or add a leading slash.

Start the ShopLite backend following its README and run `alembic upgrade head`.
There are no seeded accounts. Choose the base URL for the target:

| Target | API_BASE_URL |
| --- | --- |
| Android emulator | `http://10.0.2.2:8000/api/v1/` |
| iOS simulator, desktop, host-side tests | `http://localhost:8000/api/v1/` |
| Physical phone on the same LAN | `http://<computer-LAN-IP>:8000/api/v1/` |

For example:

```sh
flutter run -d <android-emulator-id> \
  --dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1/
flutter run -d <ios-simulator-id> \
  --dart-define=API_BASE_URL=http://localhost:8000/api/v1/
```

For a phone, bind Uvicorn to `0.0.0.0`. Android's debug manifest and the iOS
Debug-only plist allow development HTTP. Release/profile builds have no added
cleartext allowance: configure a deployed HTTPS URL for them. This backend has
no CORS middleware; Flutter web on another origin needs a separately configured
backend CORS allowlist. No CORS or other backend source change is included here.
`GET /health` is outside `/api/v1/` and checks liveness only; `/docs` and
`/openapi.json` also live at the server root.

`main.dart` initializes the Flutter binding and creates `AppDependencies`, the
composition root in `lib/app_dependencies.dart`. It wires `DioClient` to
`AuthLocalDataSource.readToken` and exposes `AuthRepository` to the app. Creating
the dependency graph makes no API or storage call. The app then dispatches
`AuthStarted` to read local storage. Submitting the login form calls the API
through AuthBloc and the domain repository. Use the same `networkClient.dio`
for future data sources.

`DioClient` and `AuthInterceptor` require a token provider; there is no default
stub. The provider can return `String?` or `Future<String?>` and is consulted for
every request. A non-null token adds `Authorization: Bearer <token>`; null adds
no header. Tests that need an anonymous client pass `tokenProvider: () => null`.
Storage failures pass through the guard as app failures. The network layer
provides no automatic retries, token refresh, or special 401 handling. The
product repository applies the [catalog cache policy](#offline-catalog-cache-shop-16).

The logging interceptor is installed only in debug builds and also checks debug
mode internally. It logs request methods, response status codes, and error
categories. Headers, URLs/query parameters, request/response bodies, and raw
exception messages are omitted entirely, protecting Authorization and password
values even in nested JSON, encoded strings, and multipart forms.

Remote data sources extend `BaseRemoteDataSource` and put **both the HTTP call
and response parsing** inside `guard<T>`. For example, this illustrative method
belongs in a future feature's data layer (it is not an implemented endpoint):

```dart
class ExampleRemoteDataSource extends BaseRemoteDataSource {
  ExampleRemoteDataSource(this.dio);

  final Dio dio;

  Future<Map<String, dynamic>> read() => guard(() async {
    final response = await dio.get<Map<String, dynamic>>('example');
    return response.data!;
  });
}
```

Callers catch `AppFailure`, which is pure Dart and safe for domain contracts.
Its messages never contain raw exception details. `isRecoverable` means a retry
may help; the network layer does not automatically retry.

| Exception | Failure | Recoverable |
| --- | --- | --- |
| Dio connection error (including offline/DNS/socket errors) | `NetworkFailure` | Yes |
| Dio connect/send/receive/transform timeout, or `TimeoutException` | `TimeoutFailure` | Yes |
| Dio HTTP error with status code | `ServerFailure(statusCode, code: code)` | Only 500–599 |
| `FormatException` or `TypeError` from parsing/casts, directly or wrapped by Dio | `ParseFailure` | No |
| Cancellation, invalid certificate, missing HTTP status, other exceptions | `UnknownFailure` | No |
| Existing `AppFailure` | Same failure instance | Unchanged |

Dio categories follow the [official exception enum documentation](https://pub.dev/documentation/dio/latest/dio/DioExceptionType.html).
`TypeError` from a response cast is treated as a parse error; keep unrelated
application logic outside the guard so programming errors are easier to locate.
No `DioException` escapes the guard. HTTP failures retain the optional nested
`error.code` as `ServerFailure.code`; backend messages and raw bodies are not
exposed to callers.

### Network verification

`flutter test` runs deterministic tests for configuration, sync/async tokens,
provider failures, sensitive-log omission, malformed JSON, failure recoverability,
and all Dio exception types. Live scenarios are opt-in so normal tests need no
network access:

```sh
flutter test verification/live/network_scenarios_test.dart \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1/ \
  --reporter expanded
```

Historical [SHOP-3 console evidence](docs/evidence/SHOP-3-network-scenarios.txt)
shows the former DummyJSON success (200), missing path (404), a local delayed
server exceeding a low receive timeout, and a simulated offline socket failure.
The low timeout is a test-only per-request override; production defaults remain
centralized. The current harness instead checks the custom backend's root
`/health` and API missing path. These calls exist only in the test data-source
harness; the original capture remains historical evidence.

The historical SHOP-3 offline case injects an unreachable socket. SHOP-5 now
includes actual Android emulator offline evidence with Wi-Fi and mobile data
disabled; see the custom auth evidence below.
On the test machine, disconnect Wi-Fi/Ethernet and run only the offline case,
then reconnect:

```sh
flutter test verification/live/device_offline_test.dart \
  --plain-name 'actual device offline' --reporter expanded
```

For mentor verification on an Android device, run the same guarded request in a
debugger-driven data-source harness while airplane mode is on and confirm
`NetworkFailure` without a raw `DioException`. Attach the console capture or
screenshot to the SHOP-3 PR alongside the evidence above. Device demonstration,
PR creation, mentor approval, and merge are still delivery steps.

## Auth data and domain (SHOP-5)

`features/auth/domain` contains no Flutter or package imports. `AuthUser` is
immutable and holds the user's id, username, email, first/last name, optional
image URL, and sensitive access token. `AuthRepository` exposes:

```dart
Future<AuthUser> login(String email, String password);
Future<AuthUser?> restoreSession();
Future<void> logout();
```

Presentation depends on that interface. `ShopLiteApp` requires `authRepository`
from the composition root and owns one AuthBloc. SHOP-6 Phase 2 connects startup
restoration, login form, and logout to this Bloc; routing responds to its state.

`AuthRemoteDataSource` posts JSON to relative `auth/login`, producing
`/api/v1/auth/login`, through `guard`. It sends exactly email/password (no username field) and
preserves the password as entered. `LoginResponseDto` parses top-level
`access_token`, `token_type`, `expires_in`, and nested `AuthUserDto`. Profile
fields map from `user.id`, `username`, `email`, `first_name`, `last_name`, and
nullable `image_url`; the token maps from top-level `access_token`. Profile
`name`/`created_at` remain in the data DTO, and empty first/last names stay empty.
No names are inferred by splitting `name`. DTOs stay in the data layer.

The response must have a non-empty access token, `bearer` token type, and positive
`expires_in`. The server's expiry duration is parsed and persisted, not fixed to
3600 seconds. It is not used to refresh or validate sessions in this ticket.
Generated DTO `toString` output is disabled to avoid printing the token.

`AuthRepositoryImpl` saves the session before returning `AuthUser`. Only login
HTTP **400 with `INVALID_CREDENTIALS`** maps to `InvalidCredentialsFailure`;
matching never uses English messages. Other statuses/codes remain
`ServerFailure(statusCode, code: ...)`. Network/timeouts keep their SHOP-3
failures; malformed response/storage JSON becomes `ParseFailure` and platform
storage errors become `UnknownFailure`. No raw Dio/storage exception crosses
the repository boundary. Protected-endpoint `401` does not trigger a redirect
or refresh here; that session/UI behavior belongs to a later ticket.

`AuthLocalDataSource` uses secure storage exclusively, in Android namespace
`shoplite_auth`. One encrypted `auth_session_v2` record stores the nested session
DTO (user, token, and server metadata). The incompatible DummyJSON
`auth_session_v1` record is removed when no v2 session exists, when a new session
is saved, or on logout; the user must log in again. No password is saved.
If a session write fails, the v2 record is deleted before the failure is mapped;
cleanup is best effort when the storage service itself is unavailable.

`restoreSession()` reads only local storage and returns null when no compatible
session exists. It never calls `auth/me`, renews a token, or verifies expiry.
Logout removes both session versions, preserves unrelated secure-storage entries,
and makes the token provider return null. A rejected login leaves an existing
session intact; a failed persistence attempt clears the possibly incomplete
session. There are no refresh or server logout endpoints.

### 2026-12-02 contract adjustment: email login

The approved backend handoff changes Flutter's login identifier from username
to email across `AuthRepository`, its data implementation, `LoginSubmitted`,
AuthBloc, UI, and tests. Only `email`/`password` are sent; both identifiers are
never sent together. Username remains in `AuthUser` and the unchanged nested
profile DTO. Existing `auth_session_v2` records and tokens remain compatible;
this adjustment needs no cache clear or database migration. Backend username
login remains available to other clients.

### Packages, generation, and native configuration

Runtime additions are `freezed_annotation`/`json_annotation` for the annotated
DTO and `flutter_secure_storage` for secure persistence. Dev additions are
`freezed`, `json_serializable`, and `build_runner` to generate the implementation
and JSON mapping. `build.yaml` enables nested `toJson` generation and formats generated Freezed
source. No
dependency-injection framework was added.

Generate DTO code after editing its source:

```sh
dart run build_runner build --delete-conflicting-outputs
dart format lib test
flutter analyze
flutter test
```

SHOP-5's proposed generated-source convention is to **commit** `.freezed.dart`
and `.g.dart` alongside the DTO, while keeping `.dart_tool` and build artifacts
ignored. Confirm this convention during mentor review. SHOP-20 pins
build_runner 2.5.4, Freezed 3.1.0, json_serializable 6.9.5, and their matching
annotation versions so bloc_test resolves with Flutter 3.35.7's pinned test API.
This build_runner version supports `--delete-conflicting-outputs`. Generation
and generated-source analysis were verified in an isolated project copy.

The resolver selected flutter_secure_storage **10.3.4**, compatible with this
project's SDK. Its [versioned README](https://pub.dev/packages/flutter_secure_storage/versions/10.3.4)
and Android Gradle configuration require **minSdk 23**. Flutter 3.35.7 supplies
**minSdk 24** here through `flutter.minSdkVersion`, so no increase is needed.
Android's main manifest now includes internet permission for release builds and
`allowBackup="false"` per the plugin setup instructions. The application does not
use SharedPreferences; any encrypted backing files managed internally by the
secure-storage plugin are its implementation detail.

The native plugin adds platform registrants, Podfiles, and CocoaPods xcconfig
includes. iOS has debug/profile and release Keychain entitlements wired into the
Xcode build settings; macOS has Keychain access groups and outbound-network
entitlements. Native Keychain verification on Apple platforms is separate from
the Android checks recorded below. Web storage requires HTTPS or localhost and
uses the plugin's WebCrypto implementation; native Android storage is the
verified persistence target for this ticket.

### Local test account and auth verification

The custom backend has **no seeded test account**. Apply its migrations and
register this public example against your own local server first:

```sh
curl --request POST http://localhost:8000/api/v1/auth/register \
  --header 'Content-Type: application/json' \
  --data '{"name":"Demo User","username":"demo_user","email":"demo@example.com","password":"your-password-123","first_name":"Demo","last_name":"User","image_url":null}'
```

Example login email: `demo@example.com`; example password: `your-password-123`.
`demo_user` is the example profile username, not a required login input.
Registration returns a public user (201), not a token. An existing username or
email returns 409; choose another test identity rather than overwriting data.
Registration integration, `auth/me` integration, and automatic
expiry handling remain outside scope. Login UI and guards are now connected
by SHOP-6 Phase 2.

Start the migrated backend and register the example account, then run the app
with the appropriate `API_BASE_URL`. Enter the registered email/password on the login
screen. Startup restoration reads storage only; a valid saved session goes home,
and successful logout returns to login. Never print issued tokens, passwords,
full responses, or persisted sessions.

Unit tests cover nested mapping, optional image, empty names, configurable
expiry, exact password forwarding, status/code matching, malformed data, legacy
cache removal, partial-write cleanup, local restore, logout, and bearer changes.
Tests use fake tokens and the plugin's in-memory storage backend.

Current native evidence against a disposable instance of the custom backend:
[SHOP-5 custom API verification](docs/evidence/SHOP-5-custom-api-verification.txt).
It covers live login, wrong credentials, process-restart restoration, logout,
actual emulator offline handling, and a temporary protected request verifying
bearer injection. The verification server used a 1200-second TTL to demonstrate
that the client honors server metadata. The temporary harness is removed before
delivery. The earlier [DummyJSON verification](docs/evidence/SHOP-5-auth-verification.txt)
is preserved as historical evidence and does not verify the new contract.

Mentor demonstration, PR attachment, generated-code convention agreement,
approval, and merge remain delivery steps.

## AuthBloc (SHOP-6 Phase 1)

`features/auth/presentation/bloc/` contains three public components:

- `AuthEvent`: `AuthStarted()`, `LoginSubmitted(email, password)`, and
  `LogoutRequested()`. Credential-bearing events use the default object
  `toString`, which does not render their fields.
- `AuthState`: immutable Freezed state with generated `copyWith`, `AuthStatus`,
  `AuthUser? user`, and `AppFailure? failure`. Its statuses are `unknown`,
  `unauthenticated`, `authenticating`, `authenticated`, and `failure`.
  Generated state `toString` output is disabled.
- `AuthBloc(repository: repository)`: receives only the domain `AuthRepository`
  service. It imports no Flutter/widget, Dio, storage, data-source, or repository
  implementation code. State transitions use `emit(state.copyWith(...))`.

The runtime additions are `flutter_bloc`, `bloc_concurrency`, and direct `bloc`.
Direct `bloc` keeps the state machine independent of Flutter imports;
`flutter_bloc` provides the Phase 2 widget integration. Code generation continues
using the existing Freezed/build_runner setup.

| Event/result | State |
| --- | --- |
| Construction | `unknown`; makes no repository call |
| `AuthStarted`: local user found | `authenticated` with that user |
| `AuthStarted`: no session | `unauthenticated` |
| Restore failure | `failure` with no user and the app failure |
| `LoginSubmitted` | `authenticating`, clearing the previous failure/user |
| Login success | `authenticated` with the returned user |
| Login failure | `failure` with no user; original app failure retained |
| Logout success | `unauthenticated`, clearing user/failure |
| Logout failure with a user | Remains `authenticated`, retaining user and exposing failure |
| Logout failure without a user | `failure` with the app failure |

`LoginSubmitted` uses [bloc_concurrency's droppable transformer](https://pub.dev/packages/bloc_concurrency):
while a login request is pending, additional submissions are discarded rather
than queued. A later retry after completion is allowed. Passwords are forwarded
unchanged. Unexpected repository implementation exceptions produce a safe
`UnknownFailure` state; no exception details are logged.

Startup restoration runs only while status is `unknown`; duplicate startup events
are dropped while the read is pending and ignored once auth is resolved. A late
restore result/error cannot overwrite a newer login or logout result. An already
authenticated user cannot start another login. Logout requests during an active
login are ignored, avoiding a storage-clear race with the pending login; the
future logout action is available on the authenticated home screen. Duplicate
logout events are also dropped while logout is pending.

Phase 1 implemented and tested the standalone Bloc. Phase 2 now provides it
above `MaterialApp.router` and connects the UI/guard as described below. Phase 3
adds native end-to-end demo and Sprint 1 review evidence below.

### Phase 1 verification

```sh
flutter test test/features/auth/presentation/bloc/auth_bloc_test.dart
```

The 21 direct Bloc tests cover initial/copyWith behavior, credential-safe string
output, restore success/absence/failure, login success and failure types, duplicate
submission suppression with controlled pending futures, retry, logout, and late
restore results. The existing suite remains part of verification.

`bloc_test` could not be resolved: Flutter 3.35.7 pins `test_api` to 0.7.6, while
the compatible `test` versions require an analyzer range that conflicts with the
existing Freezed/JSON generator dependencies. No overrides, SDK upgrade, or
generator downgrade were introduced. The same state-sequence behavior is tested
with `flutter_test` and a fake domain repository.

TODO(SHOP-6): reconsider `bloc_test` after a compatible SDK/toolchain update;
mention this compatibility issue in the PR. Bloc tests are already implemented,
so this TODO is about the test helper package, not missing behavioral coverage.

## Login UI and route guard (SHOP-6 Phase 2)

`main.dart` owns the AuthBloc, router refresh bridge, and GoRouter for the app
widget's lifetime. It provides AuthBloc above `MaterialApp.router` and dispatches
`AuthStarted` once. Theme changes preserve these instances. Disposal releases the
router, cancels the refresh subscription, and closes the Bloc. Tests inject a
domain repository through the required `ShopLiteApp.authRepository` parameter.

`LoginPage` lives in `features/auth/presentation/pages`. The form validates required
email/password fields; a whitespace-only or obviously malformed email is invalid.
The email field uses an email keyboard, is trimmed on submission, and allows at
most 254 characters. Login passwords allow 1–128 characters and are never trimmed
or silently truncated. Basic email syntax is checked locally; server validation
remains authoritative. Password text is hidden
by default and has a visibility toggle. Keyboard Next moves to password; Done
submits. Controllers and focus nodes are created in `initState` and disposed
when the page leaves the tree.

A `BlocBuilder` with `buildWhen` updates the form when status changes.
`AppButton.isLoading` follows `authenticating`; the button, fields, and visibility
toggle disable while the request is pending. Repeated taps/keyboard submissions
are guarded by the UI and the Bloc's `droppable` transformer. After failure,
fields keep their values, become editable, and support retry. A `BlocListener`
shows `AppFailure.message` in a SnackBar; no builder performs navigation or
SnackBar side effects. An app-level listener handles restore/logout failures.

Core routing remains independent of auth-feature classes. `auth_route_guard.dart`
accepts a core `RouteAuthStatus` snapshot, and `RouterRefreshNotifier` adapts any
state stream to a Listenable. The composition root injects the snapshot callback,
refresh notifier, and home/login page builders into `createAppRouter`.

| Auth snapshot | Redirect |
| --- | --- |
| Unknown while restoring | Any path except `/splash` goes to `/splash` |
| No authenticated user (including login pending/failure) | Any path except `/login` goes to `/login` |
| Authenticated | `/login` or `/splash` goes to `/`; other routes remain accessible |

The splash uses `LoadingView`. Successful login and logout navigate through the
auth-driven redirect. The temporary **Log out** action in the home app bar
dispatches `LogoutRequested`. Login/home are root
routes, so Back cannot reveal login after success or a protected page after
logout. Logout also clears a pushed showcase from navigation history.
Authenticated users can open the debug-only showcase with `push` and return home
using its back button. Unknown paths show the existing ErrorView only after
authentication; unauthenticated navigation is guarded first.

The guard uses the locally restored session. It does not validate token expiry,
call `auth/me`, refresh tokens, or globally handle HTTP 401. Those behaviors are
outside SHOP-6 scope. Real home content, registration, password reset, and
remember-me controls are also excluded.

### Phase 2 verification

```sh
flutter test test/features/auth/presentation/pages/login_page_test.dart
flutter test test/core/router
flutter test
flutter build apk --debug
```

The full suite passes 110 tests (five opt-in SHOP-3 cases skipped). Form tests
cover required/email-format/length validation (including upper boundaries),
email keyboard, visibility, loading/double tap, each error message, retry,
keyboard flow, controller/focus disposal, and enlarged text on narrow light/dark
layouts. Router tests cover pending restore/splash, login/logout history,
protected paths, authenticated login/splash redirects, app reconstruction using
a fake saved session, and the protected showcase stack. The existing app test
also verifies theme changes do not repeat restoration.

The Android debug app was installed/launched and its Email login form inspected
in [light mode](docs/screenshots/shop-6-login-light.png). The updated
[dark-mode capture](docs/screenshots/shop-6-login-dark.png) uses an isolated
Chrome preview so the user's active emulator session is left untouched.
Both themes also pass the widget tests. Current test output and scope notes
are in [Phase 2 evidence](docs/evidence/SHOP-6-phase-2-tests.txt).
These Phase 2 checks are complemented by the live backend/error/process-restart
recording below. Physical-device verification remains pending.

## Sprint 1 demo and verification (SHOP-6 Phase 3)

The [native Android demo](docs/demos/shop-6-sprint-1-demo.mp4) demonstrates required
validation, wrong credentials, a real 10-second receive timeout, device offline,
double-tap suppression, successful login, automatic restoration after force-stop,
route guards, Back behavior, and logout surviving another restart. All eight
scenarios passed against the actual ShopLite backend and native secure storage.
See the [verification report and timeline](docs/evidence/SHOP-6-phase-3-verification.txt),
[structured results](docs/evidence/SHOP-6-phase-3-results.json), and
[Sprint 1 review draft](docs/evidence/SHOP-6-sprint-1-review.txt).

Verification used a fresh Android 16 emulator and a temporary backend on port
8006 with a migrated disposable database and the registered public test account
above. The app used `--dart-define=API_BASE_URL=http://10.0.2.2:8006/api/v1/`.
For reproduction, register the account in your own development database first;
accounts are not seeded. Login request counts were captured without bodies or
headers. A temporary backend response delay of 12 seconds tested the unchanged
10-second app timeout; disabling emulator Wi-Fi and mobile data tested offline.
Restore and logout made no additional login requests. Two taps during a pending
successful login produced exactly one backend POST and one debug request line.

External route checks used explicit Android activity VIEW intents, verifying
`/login` and `/splash` redirect home when authenticated and `/showcase` redirects
to login when unauthenticated. This does not add production app-link registration.
The video includes title cards and final-frame holds for readability; credential
entry is omitted and password fields stay masked. Temporary verification tools,
server, database and emulator were isolated from the developer's active session
and removed afterward. No temporary Dart entrypoint or runtime dependency remains.

Generation, formatting, analysis, all 110 tests (five opt-in SHOP-3 cases skipped),
and the normal Android debug build pass. No production source changes were
needed in Phase 3. These results cover Android emulator process restarts;
physical devices, iOS and web were not verified in this phase. Mentor presentation,
PR attachment, review/approval and merge remain pending.

## Products domain and data (SHOP-7)

`features/products/domain` contains pure Dart `Product`, `Category`,
`ProductPage`, the `ProductRepository` contract, and `GetCatalogStart`. Product image URLs and page
items are defensively copied into unmodifiable lists. `Category.displayName`
is the readable category label; `Product.category` is its slug. Domain files
have no Flutter or package imports.

Freezed DTOs remain in `features/products/data/models`, with generated source
tracked using the existing auth convention. They target the supplied custom
ShopLite backend contract, rather than DummyJSON:

| Domain value | Backend JSON | Mapping |
| --- | --- | --- |
| `ProductPage.items` | `items` | Map product DTOs to entities |
| `ProductPage.skip` | `offset` | Rename without changing value |
| `Product.price` | `price_minor` | Integer to double, VND scale zero; do not divide by 100 |
| `Product.rating` | `rating` | Integer or decimal number to double |
| `Product.imageUrls` | `images` | Immutable string list |
| `Product.brand` | `brand` | Missing or null becomes null |
| `Category.displayName` | `name` | Preserve display name |

DTO parsing rejects fractional integer fields, invalid numeric ranges,
unsupported currency, malformed category slugs and invalid image URLs. Invalid
JSON types raise parsing errors; the existing remote guard converts those to
`ParseFailure`. Phase 1 tests exercise that boundary using a test-only helper.
Fixtures reproduce the supplied API examples. Phase 2 additionally verifies live
responses from the local backend. Categories consume objects with `slug`/`name`,
not strings.

`ProductPage.hasMore` uses `skip + limit < total` as of SHOP-11. First, last,
empty and beyond-total pages are tested. The repository contract specifies trimmed inputs:
a nonempty query selects search, optionally filtering its returned page locally
by category; otherwise category selects its endpoint; otherwise use the list.
Phase 2 implements and verifies these four paths. Local filtering preserves
server total, offset, and limit. Advance by the server's `skip + limit` because
the retained item count can be smaller than the server limit, including zero.
For combined search and category filtering, the total counts server search hits.

Run mapping checks with:

```sh
flutter test test/features/products/catalog_mapping_test.dart
```

Phase 1 mapping results are in [Phase 1 evidence](docs/evidence/SHOP-7-phase-1-tests.txt).
Phase 2 adds `ProductRemoteDataSource` and `ProductRepositoryImpl` under `data/`.
The remote data source owns all request path/parameter constants, translates
`skip` into `offset`, and guards the HTTP call, JSON decoding and DTO-to-entity
mapping together. Categories return an unmodifiable list. Malformed responses
become `ParseFailure`, connection failures become `NetworkFailure`, and timeouts
become `TimeoutFailure`. HTTP errors retain status/code through `ServerFailure`.
The repository trims inputs and applies the precedence/local filter above.

`AppDependencies.productRepository` exposes the domain interface beside auth,
sharing the existing configured Dio client and token provider. Construction makes
no API request. The composition root passes the repository to
`ProductListPage`, and `ProductBloc` uses it for startup and filtering.

Run deterministic repository checks with:

```sh
flutter test verification/storage/features/products/product_repository_test.dart
```

Read-only live checks require a running, migrated backend populated with its demo
catalog (`alembic upgrade head`, then optional `python -m app.seed_catalog` in the
backend project). The live fixture assertions expect that seed; the regular
suite needs no server. Use an explicitly chosen host URL:

```sh
flutter test verification/live/products_live_test.dart \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1/ \
  --reporter expanded
```

The opt-in tests verify all repository branches, category objects, page boundaries,
unknown-category errors, a real delayed HTTP timeout and a refused local socket.
The latter is a connection-failure test, not a device-offline demonstration.
Only metadata/counts are logged; no auth credentials or tokens are used and no
backend data is changed. Live and deterministic results are captured in
[Phase 2 evidence](docs/evidence/SHOP-7-phase-2-tests.txt).

### Concurrent catalog startup (Phase 3)

`GetCatalogStart` depends only on `ProductRepository`. It starts the unfiltered
first-page request (`skip: 0`, default limit 20) and category request before
awaiting either, using `Future.wait` with `eagerError: true`. It returns a named
record with `page` and an unmodifiable snapshot of `categories`:

```dart
final start = await GetCatalogStart(repository)(limit: 20);
final page = start.page;
final categories = start.categories;
```

A failing request propagates its original `AppFailure` immediately. The other
request is not cancelled; `Future.wait` observes later errors as well. No partial
result, retry or cache is introduced by the use case. Domain code imports only
other domain files.

Completer-controlled tests prove both requests have started while neither can
finish, cover either completion order, preserve network/timeout/parse/server
failures from either request, and observe a later second failure. Run them with:

```sh
flutter test test/features/products/get_catalog_start_test.dart
```

The opt-in live command above also runs `GetCatalogStart` against the configured
backend. Final verification and the acceptance checklist are in
[Phase 3 evidence](docs/evidence/SHOP-7-phase-3-verification.txt). No new dependency,
catalog UI, Bloc or detail endpoint is added. Mentor demonstration, PR review and
approval, and merge remain delivery steps.

## Product list state (SHOP-8 Phase 1)

`ProductBloc` uses `GetCatalogStart` to load the initial catalog. Each accepted
`ProductsStarted` event emits `loading` and then `success`, `empty`, or `failure`.
Success and empty states both retain the categories from the startup call.
A startup retry clears the previous failure, and `droppable()` ignores repeat
startup events while that load is pending.

```sh
flutter test test/features/products/presentation/bloc/product_bloc_test.dart
```

The tests use `flutter_test` and a fake domain repository to verify transitions,
category loading, failure preservation, and a burst of retries producing only
one additional startup call. They follow the direct Bloc test approach from
SHOP-6.

## Product list screen (SHOP-8 Phase 2)

After sign-in, `/` opens `ProductListPage`. The page owns its `ProductBloc`
through `BlocProvider` and renders loading, error, empty, and success in a
status-filtered `BlocBuilder` in the scaffold body. Recoverable failures show
**Try again**. The temporary logout action stays in the app bar.

The SHOP-8 success screen showed a responsive `GridView.builder` of
`ProductCard` widgets keyed by product ID. The grid fits two columns at 360 dp with 1.3× text scaling and adds
columns as space allows. Each card stacks its thumbnail above the title,
category, price, and rating. Titles use up to two lines. The thumbnail has
loading and broken-image placeholders. Cards expose an optional tap handler
for future detail navigation. Catalog cards, product details, and cart prices
use Vietnamese đồng formatting, for example `250.000 ₫`.

Widget tests verify loading after login, a keyed and scrollable grid, empty
results, recovery after a simulated network failure, hidden retry on a
non-recoverable failure, image fallback, and title truncation at 360 dp with
1.3× text scaling. The grid test also verifies four columns at 800 dp.

### Android verification (SHOP-8 Phase 3)

Verified login-to-list, offline recovery, non-recoverable failure, and empty
results on an Android 16 emulator at 360 dp with system text scaling set to
1.3×. Three quick retry taps sent one product request and one category
request. On the original list layout, Flutter's widget build timeline recorded
one list build when the retry succeeded and zero rebuilds of the page or app
bar during the retry. The updated success screenshot shows the grid at 360 dp
and 1.3× text scaling.
[Verification details](docs/evidence/SHOP-8-phase-3-verification.txt).

- [Loading](docs/screenshots/shop-8-loading.png)
- [Grid with a long title and a broken thumbnail](docs/screenshots/shop-8-success.png)
- [Offline error with retry](docs/screenshots/shop-8-error.png)
- [Empty catalog](docs/screenshots/shop-8-empty.png)

## Catalog view modes (SHOP-9)

`ProductListPage` provides a page-scoped `ViewModeCubit` with two enum values.
The catalog opens in list mode. The app bar action switches modes when products
are available and updates its icon and tooltip to describe the next action.
Only the toggle and the catalog results subscribe to the view mode. The Cubit
has no Flutter UI imports and switching modes leaves `ProductBloc` and the
catalog requests alone.

The list uses horizontal `ProductCard` rows and the grid uses vertical
`ProductGridItem` cards. Both key items by product ID and use
`ProductThumbnail` for the loading and error placeholders and
`ProductPriceRating` for the shared display. The grid delegate adapts the column
count to the viewport. The grid row height follows the current text scaling
and both cards allow two title lines with ellipsis. On short screens, the grid
uses shorter thumbnails to leave room for the product details.

Tests cover the Cubit, the disabled toggle in loading, error, and empty states,
request and state isolation, lazy construction, and 1.3× layout at 360 and
430 dp in portrait and 640 dp in landscape. The Cubit test uses `flutter_test`
because the existing `bloc_test` toolchain conflict also affects SHOP-9.

- [Portrait list](docs/screenshots/shop-9-list-portrait.png)
- [Portrait grid at 360 dp](docs/screenshots/shop-9-grid-portrait.png)
- [Portrait grid at 430 dp](docs/screenshots/shop-9-grid-430dp.png)
- [Landscape list](docs/screenshots/shop-9-list-landscape.png)
- [Landscape grid](docs/screenshots/shop-9-grid-landscape.png)
- [Android verification and debug log](docs/evidence/SHOP-9-verification.txt)

## Catalog search and category filters (SHOP-10)

The search field owns its text controller. The category row displays **All**
followed by the API categories. Tapping the selected category returns to
**All**. The clear icon removes the query and keeps the category. **Clear
filters** in the filtered empty state resets both in a single reload.

`ProductBloc` stores the trimmed query and selected category. After startup,
search, category changes, reset, and retry share one `restartable()` handler.
Sharing the handler lets a category selection supersede a search and lets a
search supersede a category request. A search waits 400 ms before calling the
repository. Category changes, reset, and retry run immediately. Superseded
handlers discard their responses and errors. An already-started HTTP request
can still finish.

Filtering loads the first page of 20 items through the existing repository.
A nonempty query uses the search endpoint and filters the returned page by the
selected category, if any. A blank query uses the category endpoint when a
category is selected, or the general products endpoint for **All**. Retry
uses the same query and category. Categories are fetched at catalog startup.

The initial load shows the full-screen loading view. After startup, a thin
progress bar appears above the previous results during filtering. The cards
update when the status or products change and the chips update when the
available categories or selection change.

```sh
flutter test test/features/products/presentation/bloc/product_bloc_test.dart \
  test/features/products/presentation/pages/product_list_page_test.dart
```

- [Typing while previous results remain visible](docs/screenshots/shop-10-search-progress.png)
- [Search with a selected category](docs/screenshots/shop-10-category-filter.png)
- [Filtered empty state](docs/screenshots/shop-10-filter-empty.png)
- [Recoverable filter error](docs/screenshots/shop-10-filter-error.png)
- [Android verification and timestamped request log](docs/evidence/SHOP-10-verification.txt)

## Catalog pagination and refresh (SHOP-11)

`ProductBloc` requests 20 items at a time. It uses the server's `skip + limit`
as the next offset and stops when that offset reaches the server total. A
locally filtered page can contain zero matches while later pages still contain
results. The Bloc appends products in order, keeps the first occurrence of each
product ID, and retries a failed page at the same offset.

`ProductsNextPageRequested` drops duplicate events during an active page load.
A filter change or refresh supersedes the pending page and discards its result.
`ProductsRefreshed` reloads offset zero with the active query and category,
keeping the current products visible until the new page succeeds. On failure,
the Bloc keeps the current products and a `BlocListener` presents the refresh
failure in a SnackBar.

List and grid share one `CustomScrollView` with a lazy product sliver and a
full-width footer for loading, retry, and end-of-list states. The page requests
more results within 300 dp of the end, including when results are too short
to fill the viewport. Pull-to-refresh works on short and empty results. Its
indicator waits for the Bloc to complete the reload.

```sh
flutter test test/features/products/presentation/bloc/product_bloc_test.dart \
  test/features/products/presentation/pages/product_list_page_test.dart
```

### Android verification and Sprint 2 demo

- [Sprint 2 catalog demo](docs/demos/shop-11-sprint-2-demo.mp4)
- [Android verification, request log, and Sprint 2 review notes](docs/evidence/SHOP-11-verification.txt)
- [Initial loading](docs/screenshots/shop-11-first-load.png)
- [List paging](docs/screenshots/shop-11-list-loading.png) and [grid paging](docs/screenshots/shop-11-grid-loading.png)
- [Offline footer](docs/screenshots/shop-11-offline-footer.png) and [successful retry](docs/screenshots/shop-11-retry-success.png)
- [Refresh in progress](docs/screenshots/shop-11-refresh-loading.png), [updated results](docs/screenshots/shop-11-refresh-success.png), and [refresh failure](docs/screenshots/shop-11-refresh-offline.png)
- [Combined search and category](docs/screenshots/shop-11-combined-search.png) and [filtered empty state](docs/screenshots/shop-11-empty.png)
- [Laptops after the older All response](docs/screenshots/shop-11-filter-race.png)

## Shared widgets and navigation (SHOP-4)

All shared widget constructors accept `key` and are `const`. Colors and text
styles come from the Material 3 theme, including system light/dark changes.

| Widget | Parameters and behavior |
| --- | --- |
| `AppButton` | `label`, nullable `onPressed`, `isLoading` (defaults to false). Loading shows a small indicator and disables taps; a null callback also disables the button. |
| `LoadingView` | Centered progress indicator with optional `message`. |
| `ErrorView` | Required `message`, optional `onRetry`. Shows “Try again” only with a callback. |
| `ErrorView.fromFailure` | Takes `AppFailure` and optional `onRetry`. Uses its safe message and hides retry when `isRecoverable` is false. Both constructors are const. |
| `EmptyView` | Required `icon` (`IconData`) and `message`, optional `action` (`Widget`). |

For example, within a feature's presentation layer:

```dart
ErrorView.fromFailure(failure, onRetry: reload);
const LoadingView(message: 'Loading your items…');
EmptyView(
  icon: Icons.shopping_bag_outlined,
  message: 'No items yet.',
  action: AppButton(label: 'Browse items', onPressed: browse),
);
```

These widgets contain no API/storage calls or business logic. The showcase's
buttons only display a demonstration snackbar.

`core/router/app_routes.dart` defines home `/`, login `/login`, splash `/splash`,
product detail, and debug-only showcase `/showcase` constants. `createAppRouter` registers them
with auth redirects and the existing unknown-path ErrorView. The app root owns
the router and its auth refresh bridge through theme changes.

Auth navigation now follows SHOP-6's redirect rules above: submitting login or
logout dispatches a Bloc event. Home opens the showcase with
`context.push(AppRoutes.showcase)`; back pops to home. Use ordinary `go`/`push`
only for non-auth navigation, following [go_router's navigation API](https://pub.dev/documentation/go_router/latest/topics/Navigation-topic.html).

To add a route, define its path in `AppRoutes`, for example
`static const example = '/example';`, then add an entry to the route list in
`app_router.dart`:

```dart
GoRoute(
  path: AppRoutes.example,
  builder: (context, state) => const ExamplePage(),
),
```

Navigate using the constant, for example `context.go(AppRoutes.example)`.
The example page is illustrative; feature pages are implemented by later tickets.

### Product routes (SHOP-12)

| App path | Screen | Navigation |
| --- | --- | --- |
| `/` | Product catalog | Authenticated home |
| `/login` | Sign in | The auth guard redirects logged-out users here |
| `/product/:id` | Product details | Nested under `/` so Back from a direct link opens the catalog |

List cards and grid tiles use `context.push(AppRoutes.productPath(id))` to
keep the catalog's scroll offset, search, category, and loaded pages. No product
object is passed as route data. Use `context.go(AppRoutes.productPath(id))` for
a direct link. In a debug build, the catalog's **Open demo product link** action
goes directly to product 7001 on the seeded Shoplite backend.

The detail page fetches `GET /api/v1/products/{id}` through the domain repository
and reuses the catalog DTO. An invalid path ID shows an error before fetching.
A 404 shows **Product not found**, and recoverable failures offer **Try again**.
A direct link is retained while an existing session restores. A user who must
sign in goes to the catalog after login.

The image and details appear side by side from 600 dp.
See the [Android captures](docs/screenshots/shop-12/) and
[verification notes](docs/evidence/SHOP-12-verification.txt).

### Cart and product integration (SHOP-13)

The cart uses immutable in-memory state and existing catalog product data.
Adding the same product increases its quantity by one up to the stock limit.
Decrementing from one removes the line. The cart can also remove a line
directly or clear all lines. The item count sums quantities across lines.
Prices are rounded once to hundredths of a currency unit. Line totals and the
grand total are calculated in integer hundredths, so three units at 9.99 total
29.97.

One `CartBloc` above `MaterialApp.router` shares the cart across screens.
Its contents survive logout and login.

The `/cart` route is nested under `/` and redirects to `/login` when logged out.
Opening the cart with `context.push(AppRoutes.cart)` keeps the previous screen
on the navigation stack. An empty cart offers **Browse products** to return
to the catalog. Each line shows its unit price, quantity controls, total, and
remove button. The footer shows the total item count and price. **Checkout**
opens the shipping form when the cart has items.

On the detail page, **Add to cart** adds one unit. The label changes to
**In cart (n)**, and the button disables when stock is exhausted or the cart
quantity reaches the limit. The confirmation SnackBar offers **View cart**.
The cart icon opens `/cart` from both product app bars. Its badge shows the
sum of quantities, hides at zero, and displays `99+` above 99. Only the badge
subscribes to the total quantity in the catalog app bar.

```sh
flutter test test/features/cart test/core/router/app_router_test.dart \
  test/features/products/presentation/pages
```

The tests assert the Bloc's emitted states directly with `flutter_test` because
of the `bloc_test` dependency conflict documented in SHOP-6.

- [Android cart walkthrough](docs/screenshots/shop-13/)
- [Verification notes](docs/evidence/SHOP-13-verification.txt)

### Local cart storage (SHOP-14)

`CartRepository` exposes `loadCart()` and `saveCart(items)` as pure Dart
operations. The Hive data source receives an opened `cart` box. It stores the
whole cart under one key, `snapshot`, as a JSON string with `schemaVersion: 1`
and an `items` array. Prices use integer hundredths so the restored line totals
use the same arithmetic as the in-memory cart.

A missing snapshot loads as an empty cart. Invalid JSON, invalid item fields,
or an unsupported schema version cause the data source to delete the snapshot
and return an empty cart.

`main()` initializes Hive and opens the cart box once before `runApp()`.
The app dispatches `CartStarted` alongside `AuthStarted` and restores the
cart locally for every session. The cart shows a loading view until restore
finishes. The Bloc handles restore and mutations in one sequential queue.
Each change appears after its save succeeds. If a save fails, the previous
cart stays visible and the failure is logged in debug builds.

Storage tests reopen a real Hive box after each mutation and after ten queued
increments. Bloc and widget tests cover pending restore, failed saves, badge
updates, and cart retention across logout and login. The Bloc tests use
`flutter_test` stream assertions because of the `bloc_test` dependency
conflict documented in SHOP-6.

The project pins `hive` 2.2.3 and `hive_flutter` 1.1.0. Both are their
packages' latest stable releases on pub.dev and were published several years
ago. Mentor discussion of Hive's maintenance status is pending.
[Hive release history](https://pub.dev/packages/hive/versions) ·
[Hive Flutter release history](https://pub.dev/packages/hive_flutter/versions)

The Android 16 walkthrough shows the cart and badge restored after a full
process stop in airplane mode. It also shows a quantity increase, a removal,
and the result after another offline restart.
[42-second walkthrough](docs/demos/shop-14-cart-persistence.mp4) ·
[Verification notes](docs/evidence/SHOP-14-verification.txt)

### Favorites (SHOP-15)

Favorites use a dedicated Hive box because they need product details such as
names, prices, and categories when the device is offline. The repository stores
complete product snapshots in one JSON string under `snapshot`, with
`schemaVersion: 1`. A missing snapshot loads an empty list. A corrupt snapshot
or unsupported version is deleted and also loads an empty list.

`main()` opens the box before starting the app. `FavoritesBloc` restores the
saved products at startup and processes restore and toggle events in one
sequential queue. Each toggle updates the in-memory state before saving. A
failed save restores the previous state.

Use the heart on a list card, grid tile, or product detail page to toggle a
favorite. Each heart subscribes to its product's selection state. The
**Favorite** bottom tab opens the guarded `/favorites` route, which displays
saved product cards from local storage. Removing the last favorite shows **Browse products**
to return to the catalog.

### Theme settings (SHOP-15)

The **Setting** bottom tab opens the guarded `/settings` route. The **System**,
**Light**, and **Dark** segments apply app-wide. **Log out** clears the
current session through AuthBloc, and the route guard returns to sign-in.

The Material 3 bottom navigation contains **Home**, **Favorite**, and **Setting**.
Each tab retains its screen state. Returning Home restores the search, category,
list/grid choice, and scroll position. Android Back from Favorite or Setting
returns Home. Product details, cart, checkout, and order confirmation open as
full-screen routes above the tab navigation. The cart badge and view toggle
remain in the Home app bar.

The theme is one string in SharedPreferences, which fits a single scalar
preference. `main()` reads it before `runApp()` so the first frame uses the
saved theme. Missing or unrecognized values fall back to System. The settings
domain uses `AppThemeMode`, and the presentation layer maps it to Flutter's
`ThemeMode`.

`SettingsCubit` keeps this one-value feature lightweight. The control calls
one method, which emits an explicit enum value and queues the save. A Provider
`ChangeNotifier` would also offer a direct method call and low boilerplate.
Cubit fits the app's existing Bloc providers and builders, exposes the state
sequence for tracing changes, and lets tests verify immediate selection,
ordered saves, and rollback with a fake repository. An event-based Bloc would
add event types and handlers for a single action.

The Android 16 walkthrough shows favorites restored in airplane mode and Dark
restored after another cold start. The verification notes cover the remaining
device checks and automated tests.
[31-second walkthrough](docs/demos/shop-15-favorites-theme.mp4) ·
[SHOP-15 verification notes](docs/evidence/SHOP-15-verification.txt)

### Offline catalog cache (SHOP-16)

ShopLite opens a dedicated Hive box named `products_cache` at startup. Entries
store the raw response JSON and a `cachedAt` timestamp. Categories have their
own entry. Each product page has a key derived from the trimmed search query,
category, offset, and limit. The repository uses SHA-256 from the existing
`crypto` package to fit long requests into fixed-length Hive keys. The remote
and cache paths share the same DTO parsers. A corrupt entry is deleted and
treated as a miss.

`ProductCachePolicy` owns the **10-minute TTL** and uses an injectable clock.

| Request outcome | Catalog behavior |
| --- | --- |
| Fresh entry, at most 10 minutes old | Use the saved response immediately and skip HTTP. |
| Expired or missing entry, or forced refresh | Attempt HTTP. A successful response replaces the entry and resets its timestamp. |
| Connection failure, timeout, or HTTP 5xx with an entry | Use the saved response, including an expired entry. A product page served this way is marked stale. |
| Recoverable failure with no entry | Show the regular error and retry action, or a retry footer if loading another page. |
| HTTP 4xx or parse failure | Show the error even if a saved response exists. |

The list and grid pin **Offline – showing saved data** above stale results.
Pull-to-refresh and the banner's **Retry** force an HTTP attempt. A failed
refresh keeps the displayed products and their pagination position. When
there's no cached fallback, the failure appears in a SnackBar. A failed next
page shows its error in the footer. A fresh first page replaces the results and
clears the banner. Restarting within the TTL uses saved data immediately with no
banner. Restart after expiry to demonstrate offline fallback, or pull to
refresh after opening the app offline.

```sh
flutter test test/features/products
```

- [27-second Android offline walkthrough](docs/demos/shop-16-offline-catalog.mp4)
- [Sprint 3 exit demo](docs/demos/shop-16-sprint-3-demo.mp4)
- [SHOP-16 verification and Sprint 3 review notes](docs/evidence/SHOP-16-verification.txt)

### Mock checkout (SHOP-17)

From a nonempty cart, **Checkout** pushes the guarded `/checkout` route.
Enter a full name, phone number with 8–15 digits, address, and city. The order
summary shares the cart's integer-hundredths calculation. Payment is cash on
delivery. An empty cart offers **Browse products**.

**Place order** shows a loading indicator while the request is pending.
`CheckoutBloc` drops overlapping submissions. An API failure shows a message
above the order button and preserves the cart and shipping form. Network,
timeout, and service failures offer **Retry** from the same screen.
After success, a checkout listener waits for the cart clear to be saved
before opening `/order-success`. If saving fails, **Retry clearing cart**
retries the local write. The confirmation shows the order ID, item count,
total, and shipping name. Back and **Continue shopping** return to the
catalog. Opening `/order-success` directly without a recent order returns
to the catalog for signed-in users.

`OrderRepository.placeOrder` uses the shared Dio client. The provisional
contract is `POST carts/add` relative to `API_BASE_URL`, with the JSON shape
`{"userId": 1, "products": [{"id": 7001, "quantity": 2}]}` and a positive
integer `id` in the response. Shipping details stay in the app. The
confirmation uses the response ID, the submitted cart's quantity and total,
and the shipping name.

The training backend contract still needs confirmation. The local ShopLite
backend exposes auth and catalog routes. Automated checkout verification uses
a stubbed HTTP adapter and a fake order repository.

- [Architecture and Order history design note](docs/design-note.md)
- [40-second Android checkout walkthrough](docs/demos/shop-17-checkout.mp4)
- [Verification notes and mentor walkthrough](docs/evidence/SHOP-17-verification.txt)

```sh
flutter test test/features/checkout
```

### Error simulation (SHOP-18)

ShopLite keeps user-facing failure messages in `AppFailure`. Unexpected
Bloc and Cubit errors end loading, report a debug stack trace, and use the
generic message. A failed local cart or favorites restore shows an error
screen. A failed cart or favorites edit keeps the previous items, and a
failed theme save restores the previous selection.

| Failure | Message | Retry |
| --- | --- | --- |
| `NetworkFailure` | Unable to connect. Check your internet connection. | Yes |
| `TimeoutFailure` | The request took too long. Please try again. | Yes |
| `ServerFailure` for 5xx | The service is temporarily unavailable. Please try again later. | Yes |
| Other `ServerFailure` | The request could not be completed. | No |
| `InvalidCredentialsFailure` | The email or password is incorrect. | No |
| `ProductNotFoundFailure` | Product not found | No |
| `ParseFailure` | The service returned data we could not read. | No |
| `UnknownFailure` | Something went wrong. Please try again later. | No |
| `InvalidProductLinkFailure` | This product link is invalid. | No |
| `PageNotFoundFailure` | The page you requested could not be found. | No |
| `CartClearFailure` | Order placed. The cart could not be cleared. | Yes, retry the local cart clear |

In a debug run, sign in and open **Settings → Developer tools**. The
**Network fault mode** applies to requests on the shared Dio client. It
starts at `none` on each app launch and keeps the selected mode when you
leave Settings. The modes are `none`, `offline`, `timeout`, `http404`,
`http500`, and `malformedJson`. Simulated failures happen immediately
without sending the request. A fresh catalog cache entry can satisfy a
read before it reaches Dio. Choose `none` to resume normal requests.

**Throw sync error** triggers a widget build failure. **Throw async error**
triggers an uncaught asynchronous error. The debug console shows the
reported error type and stack trace. The build failure shows a friendly
message in place of the failing widget. Release and profile builds omit the
fault controls and interceptor.

[SHOP-18 error handling matrix](docs/error-handling-matrix.md) ·
[Android mentor clip](docs/demos/shop-18-error-handling.mp4) ·
[Verification log](docs/evidence/SHOP-18-verification.txt)

### Showcase and verification

Run `flutter run` in debug mode, sign in, then choose **Open widget showcase**
from the **Developer tools** menu in the catalog app bar.
The page demonstrates enabled/disabled/loading buttons, loading with/without a
message, errors with/without retry, all five failure types (including 404/503),
and empty states with/without an action. Its responsive cards fit narrow and
wide layouts. Change the device/system appearance to check both themes.

The route and app bar action are available only when `kDebugMode` is true. Release
and profile builds treat `/showcase` as an unknown path; there is no runtime
switch enabling it. `flutter build web --release` and a local Chrome check
confirmed the release route is unavailable. Debug Chrome navigation also verified
home/login, showcase back navigation, and unknown-path recovery.

PR evidence captured from the debug app in Chrome using emulated system
light/dark preferences:

- [Light showcase](docs/screenshots/shop-4-showcase-light.png)
- [Dark showcase](docs/screenshots/shop-4-showcase-dark.png)
- [Test output and verification notes](docs/evidence/SHOP-4-verification.txt)

`flutter test` covers button callbacks and tap suppression, failure-aware retry,
optional loading/empty content, theme styling, showcase layouts at 320/1200 pixels,
and navigation stack behavior. Progress indicators animate indefinitely, so
showcase tests use bounded `pump` calls rather than `pumpAndSettle`.

Mentor review, attaching these captures to a SHOP-4 PR, approval, and merge remain
separate delivery steps.

## Running tests

The [SHOP-19 performance report](docs/performance-report.md) records physical
Android baseline measurements and DevTools evidence for the cart and search
rebuild improvements, the profile scroll comparison, and device regression
checks for loading, success, error, and empty states.

```sh
flutter pub get
dart format .
flutter analyze
flutter test
```

The [AI usage log and retrospective](docs/ai-usage-log.md) records the dated
SHOP-2–19 work, current SHOP-20 work, accepted and revised AI output, and a
line-by-line explanation of a cart selector. SHOP-1 is excluded as requested.
The default suite uses in-memory fixtures and mocked external boundaries, with
zero skips and no application network or storage access. Existing disk-backed
Hive checks are retained under `verification/storage`, and live probes under
`verification/live`. These suites run through explicit commands and retain their
real-storage/network purpose. The default command discovers only `test/`.

```sh
flutter test --test-randomize-ordering-seed=20
flutter test verification/storage --test-randomize-ordering-seed=20
```

The storage command creates disposable Hive directories and removes them through
teardown. Live checks require the backend described in their feature sections.
Run `verification/live/device_offline_test.dart` separately while the test
machine is offline. The online and offline-machine probes require different
network conditions.

The SHOP-20 [red/green evidence](docs/evidence/shop-20/phase-4-red.txt)
shows a deliberately incorrect price mapping caught by its test. The
[green result](docs/evidence/shop-20/phase-4-green.txt) was recorded after
restoring the production file. The [final verification notes](docs/evidence/shop-20/phase-4-verification.txt)
record suite counts, isolation, and outstanding mentor requirements.

Analysis must report zero issues. `analysis_options.yaml` includes `flutter_lints`
and explicitly enables `prefer_const_constructors` and
`prefer_const_literals_to_create_immutables`.

SHOP-20's focused data-layer tests use Mocktail for remote/cache boundaries and
in-memory JSON fixtures. The focused suite supports a fixed random seed.

```sh
flutter test test/features/products/data test/core/network/base_remote_data_source_test.dart --test-randomize-ordering-seed=20
```

They cover product mapping and optional brand defaults, repository success,
stale-cache fallback, cache misses, timeout mapping, and HTTP 500 mapping.

The SHOP-20 Bloc sequence tests assert complete states and repository call
counts for login success/invalid credentials and catalog success/error/empty
results. Run the focused cases with the following command.

```sh
flutter test \
  test/features/auth/presentation/bloc/auth_bloc_sequence_test.dart \
  test/features/products/presentation/bloc/product_bloc_sequence_test.dart \
  --test-randomize-ordering-seed=20
```

The widget test verifies that the product list responds to device appearance
changes in both directions. On Android, switch the device between light and
dark mode in Android Settings to see the theme update. Build an Android debug
APK with `flutter build apk --debug`.

SHOP-2 verified the original home placeholder on an Android 16 (API 36)
emulator with Flutter 3.35.7. [Light mode](docs/screenshots/home-light.png)
and [dark mode](docs/screenshots/home-dark.png).

## Contribution workflow

Work on a ticket branch, such as `feature/SHOP-6-login-auth-bloc-guard`.
Use commit messages in the format `SHOP-6: <message>` and open a PR referencing
SHOP-6 (substitute the relevant ticket ID for future work). Obtain mentor review
and approval before merging to `main`. Configure protection for `main` in the
Git hosting settings; repository files alone do not enforce branch protection.

## AI usage log

The tracked [AI usage log](docs/ai-usage-log.md) records dates, tasks, tools,
prompt summaries, accepted output, and changed or rejected suggestions with
reasons. It includes the retrospective and a line-by-line snippet explanation.
Add subsequent entries to this file. The earlier underscore-named log remains a
local historical source. Selected documentation files have explicit Git ignore
exceptions so their links work after a clean checkout.

## Known issues and limitations

- Native platforms use the generated development identifiers and launcher assets;
  production branding and signing are not configured.
- Jira backlog creation, repository branch protection, mentor approval, and PR
  merge are separate delivery steps from the local project setup.
