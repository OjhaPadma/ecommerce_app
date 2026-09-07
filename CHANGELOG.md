# Changelog

All notable changes to ShopSphere are documented here.

## 1.0.0 - 2026-09-06

- Feature-first BLoC architecture (auth, catalog, cart, checkout, orders, profile).
- FakeStoreAPI catalog with Hive stale-while-revalidate cache and client pagination.
- Local demo auth (Hive) plus Firebase Auth/Firestore/FCM adapters behind `USE_FIREBASE`.
- Cart totals, promo codes, checkout, Stripe PaymentIntent Cloud Function.
- Dark/system theme, English/Spanish localization, offline banner, deep links.
- GitHub Actions for analyze + unit/widget tests.
