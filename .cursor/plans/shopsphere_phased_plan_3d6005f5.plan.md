---
name: ShopSphere Phased Plan
overview: "Build ShopSphere from the current blank Flutter template into a cross-platform e-commerce app over six weeks: FakeStoreAPI for catalog, Firebase Auth/FCM + Firestore for accounts/cart/wishlist/orders, Stripe test mode via Cloud Functions, and feature-first clean architecture with BLoC."
todos:
  - id: week1-foundation
    content: "Week 1: DI, Dio, go_router shell, theming, Hive/Firebase bootstrap, GitHub Actions"
    status: completed
  - id: week2-auth-catalog
    content: "Week 2: Firebase Auth + FakeStore catalog (search/filter/sort/detail) + AuthBloc tests"
    status: completed
  - id: week3-cart-checkout
    content: "Week 3: Cart/wishlist Firestore sync, promos, checkout forms, Stripe PaymentIntent via Cloud Functions"
    status: completed
  - id: week4-orders-fcm
    content: "Week 4: Order history/status, profile, FCM on order updates, product deep links"
    status: completed
  - id: week5-offline-a11y
    content: "Week 5: Offline Hive cache + banner, EN/ES l10n, dark theme polish, accessibility pass"
    status: completed
  - id: week6-polish-release
    content: "Week 6: Coverage, integration tests, DevTools metrics, web deploy, README/CHANGELOG/demo"
    status: completed
isProject: false
---

# ShopSphere — 6-Week Implementation Plan

The repo today is a default Flutter counter app ([lib/main.dart](lib/main.dart), [pubspec.yaml](pubspec.yaml)). All architecture, features, CI, and recruiter polish are net-new.

**Locked stack:** FakeStoreAPI (catalog) + Firebase Auth (email + Google) + Firestore (cart, wishlist, orders, addresses) + FCM + Stripe test mode (PaymentIntents via Cloud Functions) + Hive (offline product cache).

```mermaid
flowchart LR
  UI[Presentation BLoCs and Pages]
  UC[Domain Use Cases]
  Repo[Repositories]
  FS[FakeStoreAPI via Dio]
  FB[Firebase Auth Firestore FCM]
  Hive[(Hive product cache)]
  CF[Cloud Functions]
  Stripe[Stripe test mode]

  UI --> UC --> Repo
  Repo --> FS
  Repo --> FB
  Repo --> Hive
  Repo --> CF --> Stripe
  CF --> FCM
```



**FakeStore constraints (plan around them, do not fight the API):**

- ~20 products; `limit`/`sort` exist, but no `skip`. Paginate in the repository (page size 8, in-memory after fetch + Hive) so the UI still demonstrates pagination, caching, and load-more.
- No review text, promo codes, or related-items endpoint. Derive related items by category; store reviews and promo rules in Firestore (seeded).
- Carts/users on FakeStore are ignored; user data lives in Firestore keyed by Firebase UID.

---

## Week 1 — Foundation (architecture, shell, CI)

**Goal:** Empty-feature skeleton that compiles, navigates, analyzes, and tests in CI.

**App bootstrap**

- Replace counter `MaterialApp` with `MaterialApp.router`, `ThemeMode` (light/dark from a `ThemeCubit`), and `EasyLocalization` or `flutter_localizations` + `intl` (EN + ES).
- `main.dart`: `WidgetsFlutterBinding`, `Firebase.initializeApp`, `HydratedBloc.storage`, Hive init, `configureDependencies()`, then `runApp`.

**Core layer** (`lib/core/`)

- `network/`: Dio client, `AuthInterceptor` (no FakeStore token; reserved), `RetryInterceptor`, `LoggingInterceptor`, `Failure` mapping (`DioException` → `ServerFailure` / `NetworkFailure` / `CacheFailure`).
- `di/`: `get_it` + `injectable` (`@lazySingleton` Dio, Firebase, repos).
- `routing/`: `go_router` with `StatefulShellRoute` tabs: Home, Categories, Cart, Orders, Profile. Auth redirect: unauthenticated → `/onboarding` | `/login`.
- `theme/`: Material 3 `ColorScheme.fromSeed`, text scale, semantic colors.
- `utils/`: `Result`/`Either` (keep domain free of Dio/Firebase types), connectivity stream.

**CI / repo hygiene**

- `.github/workflows/ci.yml`: `flutter pub get`, `dart run build_runner build`, `flutter analyze`, `flutter test`.
- Branch model: `main` + `develop` + `feature/*`.
- Rename package display name to ShopSphere; keep Dart package `ecommerce_app` unless you want a rename (optional, noisy).

**Deliverable:** Bottom-nav shell, light/dark toggle stub, CI badge on a rewritten README skeleton.

**Tests this week:** widget test that shell renders 4–5 destinations; analyzer clean.

---

## Week 2 — Auth + Catalog

**Auth (`features/auth`)**

- Firebase email/password register, login, logout, `authStateChanges`.
- Google Sign-In (`google_sign_in`); Apple only if you later add iOS capability (defer to Week 6 if no Apple Developer setup).
- Domain: `UserEntity`, `AuthRepository`, use cases `SignIn`, `SignUp`, `SignOut`, `WatchAuth`.
- Presentation: `AuthBloc` (`hydrated` optional; prefer Firebase as source of truth).
- Pages: onboarding (3 screens), login, register, forgot-password.
- Firestore `users/{uid}` created on first login (displayName, email, createdAt).

**Catalog (`features/catalog`)**

- Remote: `GET https://fakestoreapi.com/products`, `/products/categories`, `/products/{id}`.
- Local: Hive box `products` + timestamp; stale-while-revalidate (show cache immediately, refresh in background).
- Domain: `Product`, `Category`, `ProductRepository`; use cases `GetProductsPage`, `SearchProducts`, `GetProductDetail`, `GetCategories`.
- `CatalogBloc`: search debounce, category chip filter, sort (price / rating / title as “newest” proxy — FakeStore has no created date), pagination events.
- UI: grid with shimmer skeletons, empty/error with retry, product detail (image carousel from single image + placeholders), rating, related by category, add-to-cart / wishlist.
- Image caching: `cached_network_image`; list `cacheExtent` + const widgets for scroll performance.

**Deliverable:** Browse live FakeStore after login; unit tests for `AuthBloc` and catalog pagination/filter use cases (`bloc_test` + `mocktail`).

---

## Week 3 — Cart + Checkout + Stripe

**Cart (`features/cart`)**

- `CartBloc` (hydrated locally + Firestore `users/{uid}/cart/{productId}` for cross-session sync). Merge rule: Firestore wins on login; local guest cart merges then uploads.
- Quantity +/- , line/subtotal, promo codes (`SAVE10`, `FREESHIP`) validated against Firestore `promos`.
- Add-to-cart micro-interaction (Hero or overlay fly-to-cart).

**Checkout (`features/checkout`)**

- Address form (`flutter_form_builder`): validation, save to `users/{uid}/addresses`.
- Order summary, payment method: card via `flutter_stripe`.
- **Cloud Function `createPaymentIntent`:** amount from server-computed cart (never trust client totals). Test keys only.
- On PaymentIntent success: write `orders/{orderId}` (`status: paid`, items snapshot, totals, address), clear cart, navigate to confirmation.

**Deliverable:** Full purchase in Stripe test mode (e.g. `4242…`). Widget tests for promo math; unit tests for cart totals.

---

## Week 4 — Orders, Profile, FCM

**Orders (`features/orders`)**

- History list from Firestore (query `userId`, `orderBy createdAt`).
- Detail + status timeline: `paid` → `processing` → `shipped` → `delivered` (admin/script or Cloud Function on a timer/callable `advanceOrderStatus` for demo).
- Deep link: `/product/:id` and `/orders/:id` via `go_router` (`https://shopsphere.example/product/1` for web; Android App Links / iOS Universal Links config in Week 6).

**Profile**

- Edit name, saved addresses, theme, language, wishlist, sign out, delete account (Firebase + Firestore cleanup callable).

**Wishlist**

- Firestore `users/{uid}/wishlist`; `WishlistBloc`; heart on catalog/detail.

**FCM**

- Request permission, save `fcmToken` on user doc.
- Cloud Function `onOrderUpdated` sends data+notification payload.
- Foreground banner (`firebase_messaging` + local notifications plugin).

**Deliverable:** Order history, status change triggers a push (Android emulator / physical device).

---

## Week 5 — Offline, i18n, a11y, theming polish

- `connectivity_plus`: global banner “You’re offline — showing cached catalog.” Writes (cart/checkout) queue or disable checkout with explanation.
- Hive: persist last product list + detail; Firestore persistence enabled (`persistenceEnabled: true`) for cart/orders when possible.
- Dark mode finalized; dynamic seed color optional (`flex_color_scheme` only if it stays thin).
- ARB files `app_en.arb` / `app_es.arb`; all user-facing strings via `AppLocalizations`.
- A11y: `Semantics` on icon-only buttons, 48dp targets, don’t block text scale, contrast check.
- Shimmers on catalog, cart, order list.

**Deliverable:** Airplane-mode catalog still opens; language switch; a11y checklist in README.

---

## Week 6 — Tests, performance, polish, showcase

**Testing**

- Unit: use cases, cart/promo, failure mapping (target 85%+ on `domain` + Blocs).
- Widget: login form validation, product card, cart line.
- Integration (`integration_test`): login (Firebase emulator **or** a documented test user) → search → add to cart → checkout up to Stripe test sheet (skip real 3DS in CI if flaky; document manual Stripe step).
- Prefer **Firebase Emulator Suite** for Auth/Firestore in tests so CI doesn’t hit production.

**Performance**

- DevTools: catalog scroll of all products (and duplicated mock list of 200+ in a profile-only fixture) — document jank.
- `ListView.builder`, image cache width, avoid rebuilds (`BlocSelector`).

**Release / recruiter pack**

- `flutter build web` → Firebase Hosting or Vercel.
- README: mermaid architecture, stack, env setup (Firebase, Stripe test keys, FakeStore), CI badge, Loom placeholder, metrics after you measure them (do not invent).
- `CHANGELOG.md`, `.env.example` (never commit secrets; use `--dart-define` or FlutterFire).
- Optional BrowserStack pass on 2–3 devices.

**Out of Week 6 unless time remains:** Apple Sign-In, Codemagic iOS signing, real App Store/Play listing.

---

## Target `lib/` layout (create incrementally, not all at once)

```
lib/
  app.dart
  main.dart
  core/{network,theme,di,utils,routing,l10n,offline,notifications}
  features/{auth,catalog,cart,checkout,orders,profile,wishlist,onboarding}
    each: data/ domain/ presentation/
```

Shared widgets (`AppButton`, `ErrorView`, `EmptyView`, `ShimmerGrid`) live in `lib/core/widgets/`, not copied per feature.

---

## Firebase + Stripe project setup (do in Week 1–2, not during feature crunch)

- Firebase project, FlutterFire CLI (`firebase_options.dart`), Auth providers, Firestore rules (`request.auth.uid == userId`), FCM, Hosting.
- `functions/`: `createPaymentIntent`, `onOrderUpdated`, optional `advanceOrderStatus`.
- Stripe test publishable key in app; **secret key only in Functions config**.
- Google Sign-In: SHA-1/256 on Android; iOS URL scheme from `GoogleService-Info.plist`.

---

## Suggested PR slices (meaningful history)

1. chore: architecture skeleton, DI, router, theme, CI
2. feat(auth): Firebase email + Google
3. feat(catalog): FakeStore + Hive cache + search/filter
4. feat(cart): Firestore sync + promos
5. feat(checkout): Stripe PaymentIntent
6. feat(orders): history + FCM
7. feat: offline banner, l10n, a11y
8. test: bloc/widget/integration + README/demo

---

## Risks to manage early

- **Stripe on Flutter Web** is weaker than mobile; Week 3 optimize native, Week 6 web with a fallback “test pay” callable if `flutter_stripe` web is painful.
- **FCM on iOS/web** needs extra setup; prove Android first.
- **FakeStore downtime:** Hive cache + a thin fixture JSON for tests/demo.
- **Pagination story:** be honest in README — client-side pages over FakeStore’s small catalog, still exercising BLoC events and cache.

