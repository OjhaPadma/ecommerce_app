class AppConfig {
  static const useFirebase = bool.fromEnvironment(
    'USE_FIREBASE',
    defaultValue: false,
  );

  static const stripePublishableKey = String.fromEnvironment(
    'STRIPE_PK',
    defaultValue: '',
  );

  static const fakeStoreBaseUrl = 'https://fakestoreapi.com';
  static const pageSize = 8;
  static const shippingFee = 5.99;
  static const taxRate = 0.08;
  static const freeShippingThreshold = 100.0;
}
