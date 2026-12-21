const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {onDocumentUpdated} = require("firebase-functions/v2/firestore");
const {setGlobalOptions} = require("firebase-functions/v2");
const admin = require("firebase-admin");
const Stripe = require("stripe");

admin.initializeApp();
setGlobalOptions({region: "us-central1"});

exports.createPaymentIntent = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in required");
  }
  const amount = Number(request.data.amount);
  const currency = request.data.currency || "usd";
  if (!Number.isFinite(amount) || amount < 50) {
    throw new HttpsError("invalid-argument", "Invalid amount");
  }
  const stripe = new Stripe(process.env.STRIPE_SECRET_KEY);
  const intent = await stripe.paymentIntents.create({
    amount: Math.round(amount),
    currency,
    automatic_payment_methods: {enabled: true},
    metadata: {uid: request.auth.uid},
  });
  // Test-mode helper: confirm with Stripe's visa test method when requested.
  if (request.data.confirmWithTestCard) {
    const confirmed = await stripe.paymentIntents.confirm(intent.id, {
      payment_method: "pm_card_visa",
    });
    return {id: confirmed.id, status: confirmed.status, clientSecret: confirmed.client_secret};
  }
  return {id: intent.id, clientSecret: intent.client_secret, status: intent.status};
});

exports.onOrderUpdated = onDocumentUpdated("orders/{orderId}", async (event) => {
  const before = event.data.before.data();
  const after = event.data.after.data();
  if (!after || before.status === after.status) return;
  const userDoc = await admin.firestore().collection("users").doc(after.userId).get();
  const token = userDoc.get("fcmToken");
  if (!token) return;
  await admin.messaging().send({
    token,
    notification: {
      title: "Order update",
      body: `Order ${event.params.orderId} is now ${after.status}`,
    },
    data: {
      orderId: event.params.orderId,
      status: String(after.status),
    },
  });
});

exports.advanceOrderStatus = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in required");
  }
  const orderId = request.data.orderId;
  const ref = admin.firestore().collection("orders").doc(orderId);
  const snap = await ref.get();
  if (!snap.exists || snap.get("userId") !== request.auth.uid) {
    throw new HttpsError("not-found", "Order not found");
  }
  const current = snap.get("status");
  const next = {paid: "processing", processing: "shipped", shipped: "delivered"}[current];
  if (!next) return {status: current};
  await ref.update({status: next});
  return {status: next};
});
