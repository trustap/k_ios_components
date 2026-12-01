# Changelog

Trustap Components for iOS, Kijiji's package `k_ios_components`.
Versions follow [Semantic Versioning](https://semver.org). Each version is the
git tag of the same name, and `TrustapVersion.current` in the code.

## 1.1.0

- Added: `TrustapTransactionOverviewElement.showBack`, `true` by default:
  `false` leaves the overview's "Back" out, with or without `onBack`, for a
  screen with its own way back or with none. It can change while the
  overview is on screen. The same switch as on Android: "Back" was already
  left out where there is nowhere to go back to.

## 1.0.1

- Fixed: a payment session whose `transaction_id` is empty or blank is
  refused as an answer the SDK can't read (`TrustapError.decoding`), like one
  without a `transaction_id`, instead of opening the payment sheet for a
  transaction that can't be named.

## 1.0.0

The first release: the native counterpart of Trustap Components for the web,
with the same four components, copy and backend contract.

- The package is `https://github.com/trustap/k_ios_components.git`, package
  identity `k_ios_components`, as prebuilt XCFrameworks (Swift Package
  Manager binary targets); the product is `TrustapComponents`, whose modules
  are `TrustapComponents` and `TrustapCore`.
- `Trustap`, one instance per signed-in user. Its components share one
  credential from the host's token provider (`TrustapTokenProvider`) or the
  host's own `actionHandler`, the copy, and the look (`TrustapAppearance`,
  which themes Stripe's sheets too). `update(tokenProvider:buyerScope:locale:)`
  switches accounts.
- Payment (`createPaymentElement`), transactions
  (`createTransactionsElement`), overview
  (`createTransactionOverviewElement`) and verification
  (`createVerificationElement`), on Stripe's native PaymentSheet and Connect.
- Defaults for Kijiji: locale `en-CA` (English copy, Canadian formats), and
  `cad` for an amount without a currency. Canadian English verification copy
  ("Postal code", "Bank account for payouts").
- `TrustapAppearance.kijiji`: Kijiji's look (primary `#373373`, buttons with
  a 4 pt radius).
- Backend: `POST {baseURL}/api/trustap/do_action` on the partner's own proxy,
  with the host's bearer token, or the host's `actionHandler` in place of
  `baseURL`; no Trustap credential ships in the app.
- No Stripe type is part of the public API: the modules import Stripe
  internally, and the look handed to Stripe's sheets is Trustap's own
  `TrustapTheme.stripeAppearance` (`TrustapStripeAppearance`, with
  `TrustapSheetStyle`), mapped onto Stripe's appearance inside the module.
- Requires iOS 16+ and SwiftPM (swift-tools-version 6.0); brings in
  `stripe-ios` `25.14.0..<27.0.0`.
