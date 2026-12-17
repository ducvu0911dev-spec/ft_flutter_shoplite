# ShopLite design note

## As built

ShopLite organizes auth, products, cart, favorites, settings, and checkout
by feature. Domain holds pure Dart entities and repository contracts, plus
use cases where they coordinate work. Presentation uses those contracts.
Data implements them and maps Dio responses or local snapshots into domain
types. `main.dart` and `AppDependencies` wire the implementations and app-wide
providers. Shared routing, networking, storage setup, and UI live in `core`.

```text
lib/
├── main.dart + app_dependencies.dart     wire repositories, state, and routes
├── core/                                 shared infrastructure and widgets
└── features/<feature>/
    ├── presentation/ ──→ domain/         pages, Bloc/Cubit → Dart contracts
    ├── domain/                            entities, contracts, use cases
    └── data/ ───────────→ domain/         repositories, sources, DTOs
```

## State management

The comparison weighs state complexity and scope, async ordering,
traceability, testability, and boilerplate.

| Feature | Choice and rationale |
| --- | --- |
| Auth | `AuthBloc` makes restore, login, and logout explicit for router guards. Droppable login events suppress duplicates. Fake repositories exercise session transitions without widgets. |
| Products | `ProductBloc` manages search, filters, pagination, and refresh. Restartable filters and refresh favor the newest intent, and droppable pagination avoids overlapping page loads. Display mode and product detail use Cubits for narrower state. |
| Cart and favorites | App-wide Blocs restore Hive snapshots and serialize writes so rapid edits have a predictable order. The cart publishes after persistence. Favorites publish immediately and roll back failed saves. |
| Checkout | App-wide `CheckoutBloc` drops overlapping submissions and keeps the confirmation available across routes. A page listener handles cart clearing, SnackBars, and navigation. Controlled futures test the pending and retry paths. |
| Theme | SHOP-15 uses `SettingsCubit` for one SharedPreferences value. It applies changes immediately, queues saves, and rolls back a failed latest selection. Provider with `ChangeNotifier` could also fit. Cubit reuses the app's providers and state-stream tests with less boilerplate than an event Bloc. |

## Proposed module — Order history

**Goal.** Let signed-in users revisit past orders and open details offline.
Add a catalog action for the guarded `/orders` list and
`/orders/:id` detail. Keep the confirmation route for the latest checkout.

```text
features/order_history/
├── domain/       entities/{order,order_line,order_page}.dart
│                 repositories/order_history_repository.dart
├── data/         datasources/{order_local,order_remote}_data_source.dart
│                 models/order_dto.dart, repositories/order_history_repository_impl.dart
└── presentation/ bloc/order_history_bloc.dart, pages/{order_list,order_detail}_page.dart
```

`Order` holds a stable history ID, checkout receipt ID, user ID, date,
shipping name, total in hundredths, and immutable lines. `OrderLine` holds
product ID, title, quantity, and line total in hundredths. `OrderPage` holds
orders, the next cursor, and a stale flag.

```dart
abstract interface class OrderHistoryRepository {
  Future<void> record(Order order);
  Future<OrderPage> list(int userId, {String? cursor, bool forceRefresh = false});
  Future<({Order? order, bool isStale})> find(
    int userId, String id, {bool forceRefresh = false});
}
```

**Storage and recovery.** Upsert receipts by stable history ID in a
versioned, user-scoped Hive store. A future Dio history source would read the
server's list and detail endpoints. Apply SHOP-16's policy per user and page
or detail key. A snapshot up to 10 minutes old skips HTTP. An expired or
forced refresh attempts HTTP and writes a fresh snapshot on success. Offline,
timeout, and 5xx fall back to saved data with a stale banner and Retry.
With no snapshot, show a retryable error. Surface 4xx and parse failures,
evict corrupt cache entries, and show a missing-order view for a missing
detail. Keep local receipts when a remote page is empty.

**Checkout handoff.** Capture immutable cart lines at submission. After
`OrderConfirmation` arrives, combine its values with those lines, the user,
and a timestamp. Upsert before clearing the cart. A failed local write
retries the upsert without another POST. Use a client-generated history ID
so reused mock receipt IDs cannot overwrite separate orders. Persist only the
shipping name and scope reads to the signed-in user.

**State and trade-offs.** Use Bloc for list, refresh, and pagination so stale
responses and retry ordering can be tested with separate events. Cubit would
reduce boilerplate for a local-only list but would need explicit request guards
once paging lands. Provider with `ChangeNotifier` would be simple for a single
list and require manual async state and notification ordering. Call the history
repository directly for reads. Add a use case if creating an order, saving the
receipt, and clearing the cart need one coordinated outcome. A crash after the
POST and before the local save can still lose the receipt. A production server
would need stable IDs and idempotency keys for recovery across retries.

**Estimate.** About 14–18 hours for storage and mapping (4–5), checkout handoff
and recovery (3–4), UI and navigation (4–5), and tests (3–4). A production
history API and server-side idempotency would be separate work.
