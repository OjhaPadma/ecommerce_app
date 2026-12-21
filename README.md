# ShopSphere

Cross-platform Flutter e-commerce app (iOS, Android, Web): product discovery, cart/checkout, orders, and account management.

[![CI](https://github.com/OjhaPadma/ecommerce_app/actions/workflows/ci.yml/badge.svg)](https://github.com/OjhaPadma/ecommerce_app/actions/workflows/ci.yml) ![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter) ![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)

## Architecture

```mermaid
flowchart LR
  UI[Presentation BLoCs and pages]
  UC[Domain use cases]
  Repo[Repositories]
  FS[FakeStoreAPI via Dio]
  FB[Firebase Auth Firestore FCM]
  Hive[(Hive cache)]
  CF[Cloud Functions]
  Stripe[Stripe test mode]

  UI --> UC --> Repo
  Repo --> FS
  Repo --> FB
  Repo --> Hive
  Repo --> CF --> Stripe
  CF --> FCM
```

UI talks only to BLoCs. BLoCs call framework-agnostic use cases. Repositories hide Dio, Hive, and Firebase so unit tests mock a single interface.

**Why BLoC:** event/state streams make auth, pagination, and cart easy to test with `bloc_test`, and `hydrated_bloc` persists theme/locale without putting storage in widgets.

## Stack

| Layer | Choice |
|---|---|
| State | `flutter_bloc` + `hydrated_bloc` |
| HTTP | `dio` (retry + logging interceptors) |
| Cache | Hive (catalog, demo auth/cart/orders) |
| Cloud | Firebase Auth, Firestore, FCM, Cloud Functions |
| Payments | Stripe test mode (`createPaymentIntent`) |
| DI | `get_it` |
| Routing | `go_router` (product deep links) |

## Run locally (demo mode, no Firebase)

```bash
flutter pub get
flutter run
```

Default mode uses FakeStoreAPI + Hive. Register any email/password (min 6 characters). Promo codes: `SAVE10`, `FREESHIP`, `WELCOME20`. Checkout uses a demo payment that always succeeds.

## Firebase + Stripe

1. `dart pub global activate flutterfire_cli && flutterfire configure` (overwrites [lib/firebase_options.dart](lib/firebase_options.dart)).
2. Enable Email/Password and Google in Firebase Auth. Add Android SHA-1/256.
3. Deploy [firestore.rules](firestore.rules), [functions/index.js](functions/index.js). Set `STRIPE_SECRET_KEY` on Functions.
4. Seed `promos` if you want server-side codes.
5. Run:

```bash
flutter run --dart-define=USE_FIREBASE=true --dart-define=STRIPE_PK=pk_test_xxx
```

Stripe card UI on web is a documented fallback: the client calls `createPaymentIntent` (optionally confirm with `pm_card_visa` in test). Native `flutter_stripe` can be wired later without changing domain code (`PaymentRepository`).

## Pagination note

FakeStore returns ~20 products and has no `skip`. The catalog repository pages in memory (size 8) after fetch+cache so the UI still exercises load-more, filters, and Hive.

## Accessibility

- Icon-only actions have tooltips / semantics.
- Navigation and checkout controls are 48dp tall.
- Text scaling is not locked; Material 3 contrast from `ColorScheme.fromSeed`.

## Testing

```bash
flutter analyze
flutter test
```

Business logic covered: auth BLoC, catalog pagination, cart/promo math, Dio failure mapping, product card / login validation widgets.

## Web deploy

```bash
flutter build web
firebase deploy --only hosting
# or: npx vercel deploy build/web
```

## Metrics

Measure in DevTools after a catalog scroll, then replace this section with real numbers (initial isolate load, image cache, jank frames). Do not invent figures.

## License

MIT. See [LICENSE](LICENSE).
