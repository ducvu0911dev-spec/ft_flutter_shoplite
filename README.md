# ShopLite

ShopLite is a learning project for a shopping app using feature-first Clean
Architecture. The SHOP-2 foundation provides an empty feature structure, lint
rules, and a Material 3 placeholder home screen that follows the device's light
or dark appearance. SHOP-3 adds shared networking and safe error mapping.
SHOP-4 adds reusable UI states and a centralized router with home/login
placeholders and a debug-only widget showcase. Shopping features and feature
endpoints beyond auth are not implemented. SHOP-5 adds the login data/domain
layers and secure session persistence; the auth screens remain placeholders.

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
public DummyJSON service and requires internet access; session restoration is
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
│   │   ├── placeholder_home_screen.dart
│   │   ├── placeholder_login_screen.dart
│   │   └── widget_showcase_page.dart
│   ├── router/
│   │   ├── app_routes.dart
│   │   └── app_router.dart
│   └── theme/
│       └── app_theme.dart
└── features/
    ├── auth/
    │   ├── data/
    │   │   ├── datasources/
    │   │   │   ├── auth_remote_data_source.dart
    │   │   │   └── auth_local_data_source.dart
    │   │   ├── models/login_response_dto.dart (+ generated parts)
    │   │   └── repositories/auth_repository_impl.dart
    │   ├── domain/
    │   │   ├── entities/auth_user.dart
    │   │   └── repositories/auth_repository.dart
    │   └── presentation/
    ├── products/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
    ├── cart/
    │   ├── data/
    │   ├── domain/
    │   └── presentation/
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
├── features/auth/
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
  `MaterialApp.router` and owns the router for the app lifetime; the temporary
  home/login screens live in `core/widgets` until replaced by feature screens.
- Define colors and app themes in `core/theme/app_theme.dart`. Read colors and
  typography through `Theme.of(context)` in UI code. Keep `ThemeMode.system` so
  changing the device appearance changes the app theme.
- Prefer `const` constructors and collections wherever possible.
- Dio is the shared HTTP dependency, pinned to an exact version in
  `pubspec.yaml` with its resolved dependencies tracked in `pubspec.lock`.
  SHOP-4 adds `go_router` for navigation. SHOP-5 adds secure storage and
  Freezed/JSON code generation for auth. State management, authentication guards,
  and shopping endpoints belong to later tickets.

## Network setup (SHOP-3)

`lib/core/network/api_config.dart` is the source of truth for the DummyJSON base
URL (`https://dummyjson.com`) and the 10-second connect, send, and receive
timeouts. `DioClient(tokenProvider: provider).dio` creates a configured Dio instance with JSON `Accept`
and `Content-Type` headers. Dio 5.11.1 is pinned; no credentials are required.

`main.dart` initializes the Flutter binding and creates `AppDependencies`, the
composition root in `lib/app_dependencies.dart`. It wires `DioClient` to
`AuthLocalDataSource.readToken` and exposes `AuthRepository` to the app. Creating
the graph makes no API or storage call; the placeholder UI performs no login.
Use the same `networkClient.dio` for future data sources.

`DioClient` and `AuthInterceptor` require a token provider; there is no default
stub. The provider can return `String?` or `Future<String?>` and is consulted for
every request. A non-null token adds `Authorization: Bearer <token>`; null adds
no header. Tests that need an anonymous client pass `tokenProvider: () => null`.
Storage failures pass through the guard as app failures. No token refresh,
401-specific behavior, retries, or caching are implemented.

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
    final response = await dio.get<Map<String, dynamic>>('/test');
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
| Dio HTTP error with status code | `ServerFailure(statusCode)` | Only 500–599 |
| `FormatException` or `TypeError` from parsing/casts, directly or wrapped by Dio | `ParseFailure` | No |
| Cancellation, invalid certificate, missing HTTP status, other exceptions | `UnknownFailure` | No |
| Existing `AppFailure` | Same failure instance | Unchanged |

Dio categories follow the [official exception enum documentation](https://pub.dev/documentation/dio/latest/dio/DioExceptionType.html).
`TypeError` from a response cast is treated as a parse error; keep unrelated
application logic outside the guard so programming errors are easier to locate.
No `DioException` escapes the guard.

### Network verification

`flutter test` runs deterministic tests for configuration, sync/async tokens,
provider failures, sensitive-log omission, malformed JSON, failure recoverability,
and all Dio exception types. Live scenarios are opt-in so normal tests need no
network access:

```sh
flutter test test/manual/network_scenarios_test.dart \
  --dart-define=SHOP3_LIVE_NETWORK=true --reporter expanded
```

Recorded [SHOP-3 console evidence](docs/evidence/SHOP-3-network-scenarios.txt)
shows live DummyJSON success (200), live missing path (404), a local delayed
server exceeding a low receive timeout, and a simulated offline socket failure.
The low timeout is a test-only per-request override; production defaults remain
centralized. These scenario calls exist only in the test data-source harness.

**Actual device offline verification remains pending.** The recorded offline
case injects an unreachable socket; it is not proof of airplane-mode behavior.
On the test machine, disconnect Wi-Fi/Ethernet and run only the offline case,
then reconnect:

```sh
flutter test test/manual/network_scenarios_test.dart \
  --dart-define=SHOP3_DEVICE_OFFLINE=true \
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
Future<AuthUser> login(String username, String password);
Future<AuthUser?> restoreSession();
Future<void> logout();
```

Presentation depends on that interface. `ShopLiteApp.authRepository` receives it
from the composition root; a later ticket can pass it to auth state management.
There is no login form, Bloc, logout button, route guard, or automatic session
restoration in this ticket.

`AuthRemoteDataSource` posts to `/auth/login` through `guard`, then parses a
Freezed `LoginResponseDto` inside that boundary. Live verification confirmed the
API returns `accessToken` (not `token`) and `image`; `toEntity()` maps every
required user field, the optional image, and the access token. The API also
returns a refresh token, which is intentionally neither modeled nor persisted.
DTOs remain inside auth's data layer. Generated DTO `toString` output is disabled
so printing a DTO does not expose its token.

`AuthRepositoryImpl` saves a successful session before returning `AuthUser` and
maps login HTTP 400 to non-recoverable `InvalidCredentialsFailure`. Other HTTP
statuses retain `ServerFailure`; offline and timeout errors retain
`NetworkFailure`/`TimeoutFailure`. Malformed responses or persisted JSON become
`ParseFailure`; platform storage failures become `UnknownFailure`. Raw Dio or
storage exceptions do not cross the repository boundary.

`AuthLocalDataSource` uses `flutter_secure_storage` exclusively. One encrypted
`auth_session_v1` record contains the token and serialized user, preventing a
partially updated token/user pair. Passwords and refresh tokens are never saved.
The Android storage namespace is `shoplite_auth`. `restoreSession()` reads only
this record and returns null when it is absent. It does not call `/auth/me`,
validate token expiry, or refresh tokens. `logout()` deletes only auth's record,
preserving unrelated secure-storage entries. The injected token provider reads
this record afresh, so it returns the stored token after login and null after
logout. A failed login leaves any previously stored session intact.

### Packages, generation, and native configuration

Runtime additions are `freezed_annotation`/`json_annotation` for the annotated
DTO and `flutter_secure_storage` for secure persistence. Dev additions are
`freezed`, `json_serializable`, and `build_runner` to generate the implementation
and JSON mapping. No dependency-injection framework was added.

Generate DTO code after editing its source:

```sh
dart run build_runner build --delete-conflicting-outputs
dart format lib test
flutter analyze
flutter test
```

SHOP-5's proposed generated-source convention is to **commit** `.freezed.dart`
and `.g.dart` alongside the DTO, while keeping `.dart_tool` and build artifacts
ignored. Confirm this convention during mentor review. The resolved build_runner
2.15.1 accepts the command above but reports that `--delete-conflicting-outputs`
has been removed and ignores that flag; generation still succeeds.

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

### Public test account and auth verification

Use DummyJSON's public example account only:

- Username: `emilys`
- Password: `emilyspass`

These are public fixture credentials from the [official auth documentation](https://dummyjson.com/docs/auth),
not a real user's account. Keep them in documentation rather than application
source. Never print issued tokens, passwords, request bodies, or full responses;
the shared debug logger continues to emit metadata only.

The unit tests use deliberately fake DTO/token values and the secure-storage
plugin's in-memory test backend. They cover all mapped fields, optional image,
malformed responses, HTTP credential failures, network/timeouts, secure storage
errors, restoration without requests, logout, and token injection before/after
logout. Reconstructing the dependency graph tests loss of in-memory state;
native process-restart evidence is recorded separately.

See [SHOP-5 verification evidence](docs/evidence/SHOP-5-auth-verification.txt) for
live/native checks. Temporary verification code and test-account build defines
are removed before delivery. Mentor demonstration, PR attachment, generated-code
convention agreement, approval, and merge remain delivery steps.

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

`core/router/app_routes.dart` defines `AppRoutes.home` (`/`), `AppRoutes.login`
(`/login`), and `AppRoutes.showcase` (`/showcase`). `createAppRouter()` registers
the routes and handles unknown paths with `ErrorView` and a way back home.
`ShopLiteApp` owns/disposes one router instance, keeping navigation state when
the system theme changes.

Use `context.go(AppRoutes.login)` and `context.go(AppRoutes.home)` to switch
between the home and login placeholders. Each switch replaces the page stack,
so login has no in-app back button. Home opens the showcase with
`context.push(AppRoutes.showcase)`; its app-bar back button pops to the existing
home page. These choices follow [go_router's navigation API](https://pub.dev/documentation/go_router/latest/topics/Navigation-topic.html).
No authentication redirects or real login flow are implemented.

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

### Showcase and verification

Run `flutter run` in debug mode, then select **Open widget showcase** on home.
The page demonstrates enabled/disabled/loading buttons, loading with/without a
message, errors with/without retry, all five failure types (including 404/503),
and empty states with/without an action. Its responsive cards fit narrow and
wide layouts. Change the device/system appearance to check both themes.

The route and home link are registered only when `kDebugMode` is true. Release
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

## Testing and code quality

```sh
dart format .
flutter analyze
flutter test
```

Analysis must report zero issues. `analysis_options.yaml` includes `flutter_lints`
and explicitly enables `prefer_const_constructors` and
`prefer_const_literals_to_create_immutables`.

The widget test verifies the placeholder and its response to device appearance
changes in both directions. To verify on Android, launch the app, switch the
device between light and dark mode in Android Settings, and check that the home
screen updates. Attach screenshots or a short recording of both appearances to
the SHOP-2 PR. Build an Android debug APK with `flutter build apk --debug`.

Verified locally with Flutter 3.35.7 on an Android 16 (API 36) emulator: debug APK
build, installation, launch, and device light/dark switching. Captured evidence:
[light mode](docs/screenshots/home-light.png) and
[dark mode](docs/screenshots/home-dark.png).

## Contribution workflow

Work on a ticket branch, such as `feature/SHOP-5-auth-data-domain`.
Use commit messages in the format `SHOP-5: <message>` and open a PR referencing
SHOP-5 (substitute the relevant ticket ID for future work). Obtain mentor review
and approval before merging to `main`. Configure protection for `main` in the
Git hosting settings; repository files alone do not enforce branch protection.

## AI usage log

The local [docs/ai_usage_log.md](docs/ai_usage_log.md) records tasks, prompt
summaries, changes accepted, and suggestions rejected. Markdown files under
`docs/` are ignored by Git at the developer's request; screenshots and text
evidence can be tracked.

## Known issues and limitations

- Products, cart, favorites, checkout, and settings are empty architecture
  folders. Auth has data/domain implementations; home and login remain
  placeholders.
- Loading, error, and empty UI states are shared widgets demonstrated in the
  debug showcase; feature-specific states and real login UI are not implemented.
- Native platforms use the generated development identifiers and launcher assets;
  production branding and signing are not configured.
- Jira backlog creation, repository branch protection, mentor approval, and PR
  merge are separate delivery steps from the local project setup.
