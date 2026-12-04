# Trustap Components for iOS

Trustap's escrow checkout, native in your marketplace app: the buyer pays
through Trustap, and buyer and seller follow the transaction to its end
without leaving the app. Four SwiftUI components — payment, the orders list,
a transaction's overview and identity verification — on Stripe's native
PaymentSheet and Connect, with no web views. They are the native counterpart
of Trustap Components for the web, with the same components, copy and
backend contract.

## Requirements

- **iOS 16+.**
- **Xcode 26+ to ship**: since 28 April 2026 App Store Connect accepts only
  apps built with Xcode 26 and the iOS 26 SDK. This release's frameworks were
  built with Xcode 16.4; they load in that Xcode and later ones.
- **`stripe-ios` exactly `25.14.0`**
  (`https://github.com/stripe/stripe-ios`; `StripePaymentSheet`, `StripeConnect`), through
  Swift Package Manager. TrustapComponents is compiled against that Stripe
  release, so the app must resolve the same package at the same version: one
  that also gets Stripe elsewhere (`flutter_stripe`, say) pins the same one.
  A second copy of Stripe through CocoaPods or a binary framework clashes
  with it.

## Installation

Swift Package Manager, shipped as prebuilt XCFrameworks: `TrustapCore` and
`TrustapComponents`, static, one zip each with its SHA-256 checksum, at
versioned URLs that never change. This repository's
[Package.swift](Package.swift) is the release's manifest: both binary
targets, Stripe at its exact version, and the `TrustapComponents` product (a
binary target cannot declare dependencies, so the product is a small wrapper
target, `Sources/TrustapComponentsWrapper`, that links the frameworks and
Stripe).

Either paste its targets into your own package (a Flutter plugin's
`ios/<plugin>/Package.swift`, for example), with the empty wrapper source
file, so that only the zips are downloaded:

```swift
.binaryTarget(
    name: "TrustapCore",
    url: "https://raw.githubusercontent.com/trustap/k_ios_components/1.2.0/TrustapCore.xcframework.zip",
    checksum: "3e896008b2eb3450abfdf2b4e0c5bd9286cefa6a0fa84afec1020d388a9301a9"
),
.binaryTarget(
    name: "TrustapComponents",
    url: "https://raw.githubusercontent.com/trustap/k_ios_components/1.2.0/TrustapComponents.xcframework.zip",
    checksum: "82ce3a2eda0115277b1f54f7ad8eec2d6f9f0bd68a6648b783e51180cf528829"
),
```

or add this repository as a package:

```swift
.package(url: "https://github.com/trustap/k_ios_components.git", exact: "1.2.0"),
// …
.product(name: "TrustapComponents", package: "k_ios_components"),
```

```swift
import TrustapComponents   // includes TrustapCore: configuration, events, errors
```

Releases are the git tags `1.0.0`, `1.1.0`, …; each one's zips are at the
root of that tag, and its manifest names them by the tag. Only a new
major version changes the API incompatibly, and
[CHANGELOG.md](CHANGELOG.md) says how. `TrustapVersion.current` says which
release an app runs.

## Access

The package is public: this repository and its zips need no token,
`~/.netrc` or other credential. Xcode, `xcodebuild -resolvePackageDependencies`
and CI resolve it, or download the zips, anonymously over https.

## Setting up

One `Trustap` instance per signed-in user; its components share its
credential, copy and look.

```swift
import TrustapComponents

let trustap = Trustap(
    configuration: TrustapConfiguration(
        baseURL: URL(string: "https://www.your-marketplace.example")!,  // your backend (see Backend contract)
        locale: "en-CA",
        merchantDisplayName: "Your Marketplace",  // shown in Stripe's sheet
        buyerScope: user.id,       // scopes the purchase keys kept on the device
        site: "your-site",         // optional: sent as `site` on every op
        appearance: .kijiji        // optional; also themes Stripe's sheets
    ),
    tokenProvider: { forceRefresh in try await backend.trustapToken(refresh: forceRefresh) }
)

let payment = trustap.createPaymentElement(
    .init(listingId: listing.id, returnURL: "yourapp://stripe-redirect")
)
payment.on { event in
    if case .paymentSucceeded(let transactionId, _) = event { router.showOrders(selecting: transactionId) }
}
// SwiftUI: `payment.view`. UIKit: `payment.makeViewController()`.
// Or: `for await event in payment.events { … }`, and `trustap.on { … }` for every component.
```

`buyerScope` is whatever your app calls the signed-in user: the components
never send it, but a purchase key scoped to the listing alone would let a
second buyer on the same device replay the first buyer's purchase. `site`
names the listing catalogue for a backend that serves more than one: a
browser's requests carry it in their `Origin`, an app's do not.

## Components

| Component | Create with | What it shows |
|-----------|-------------|---------------|
| Payment | `createPaymentElement(_:)` | "Buy now" (a quiet "Powered by Trustap" under it) opening Trustap's checkout — item, "Price", "Protection fee", "Shipping"/"Extra charges" when present, "Total", "Pay $650.00" — then Stripe's native PaymentSheet (card first, the billing country prefilled), "Payment processing" while Trustap confirms, and "Payment complete" only on Trustap's paid status. `presentation: .checkout` draws the checkout in place instead. |
| Transactions | `createTransactionsElement(_:)` | "Your orders": the Trustap transactions merged with your app's own orders (`hostTransactions`), most recently updated first, each row like yours (photo, the Trustap mark and "Protected by Trustap", the status badge, "Date", "Price", a chevron). With `showControls`: the heading, "Show only active orders" and the "Purchases"/"Sales" tabs, reported as `orders:filter`. Opened on `selectedTransactionId` (the one just paid) it marks that row, brings it into view and says "Payment confirmed…" or "Payment sent…". The next page loads as the end scrolls into sight, until 20 pages in a row bring nothing to show (all the other tab's, say): then "Next" asks for the next. The first page refreshes every 60 s (`pollInterval`) while a row can still change, the list is on screen and the app is in the foreground, never in the background; back after longer than that (in the foreground, or a tab or screen it is on shown again) it refreshes at once, as it does when shown again after an action or a payment made through the SDK; otherwise it keeps its rows until the next poll. Pull to refresh always fetches: a transaction that changed moves to the top. |
| Overview | `createTransactionOverviewElement(_:)` | "Back" where it leads somewhere (`showBack = false` leaves it out); the status, "Protected by Trustap", the viewer's total, title, date and photo; the actions open to the viewer (forward ones first), with their prompts ("Why are you cancelling?", "Carrier"/"Tracking code"…) and a reload after each; "Order details" (the steps); "Payment details"; the Trustap protection card. "Order not found" for a 404, "Try again" otherwise. |
| Verification | `createVerificationElement(_:)` | "Verify your identity": `kyc.createSession` and Stripe Connect's native account onboarding, "Identity verification", on an `STPAPIClient` of its own. It makes the user's Trustap account if they have none yet. When it cannot start, Trustap's sheet says "Verification could not be started." and why. When the onboarding closes, `verification:closed`'s `completed` is read back from `kyc.getStatus`. |

Navigation stays your app's: the components call back where the web
components follow a link.

```swift
let orders = trustap.createTransactionsElement(
    .init(selectedTransactionId: paidId, hostTransactions: myOrders, activeOnly: true, showControls: true)
)
orders.onSelectTransaction = { id in router.push(.trustapOrder(id)) }     // after `transaction:selected`
orders.onSelectHostTransaction = { order in router.push(.myOrder(order.id)) }
orders.on { event in                                                      // mirror the controls into your rows
    if case .ordersFilter(_, let activeOnly) = event { /* orders.update(…hostTransactions…) */ }
}

let overview = trustap.createTransactionOverviewElement(.init(transactionId: id))
overview.onBack = { router.pop() }   // unset: it dismisses itself; at a stack's root, no "Back"
// overview.showBack = false         // no "Back" at all: the screen has its own way back, or none

let verification = trustap.createVerificationElement()
// In a ScrollView, e.g. `verification.view` above `orders.view`.
```

The orders list is ordered by last update. A Trustap row is placed, and
dated under "Date", by when Trustap last recorded something new about the
transaction (a payment, a tracking code, a complaint…), so the transaction
that just changed is first; one of your own rows is placed by its `date`,
and rows without one come last. To keep the two kinds in one order, pass your
order's own last update as `date` (and `dateLabel` for what the row shows).
When a transaction changes while the list is open, the next refresh moves its
row to the top and the rows that were above it down by one: it is never
listed twice. With a backend that still lists by creation, the rows are
ordered and dated by when they were created, as before.

Without `onBack`, the overview's "Back" dismisses it from the enclosing
navigation (a pushed screen or a sheet); at the root of a tab or of a
navigation stack there is nowhere to go back to, and no "Back". Set `onBack`
to decide it yourself. `overview.showBack = false` leaves "Back" out, with or
without `onBack`: for a screen with its own way back (a navigation bar's), or
with none. It is `true` by default, and can change while the overview is on
screen. It is the same switch as on Android; on iOS "Back" was already left
out where there is nowhere to go back to.

Events (`TrustapEvent`, named as on the web): `ready`, `loading`, `change`,
`error`, `payment:processing`, `payment:succeeded`, `payment:failed`
(`payment_failed`, `payment_not_completed`, `confirmation_timeout`),
`payment:cancelled` (the buyer closed Stripe's sheet), `transaction:action`,
`transaction:selected`, `verification:opened`, `verification:closed`,
`orders:filter`.

The payment component never shows Stripe's sheet for a purchase that is over:
a replayed create answered `payment_already_made` reads "This transaction has
already been paid.", and so does a replay in any status past payment; a replay
whose transaction ended starts afresh with a new key; and `transaction_exists`
opens the buyer's existing transaction, with "Buy now" asking again (a new
purchase once that one has ended).

`trustap.update(tokenProvider:buyerScope:locale:)` is the account switch: a new
`tokenProvider` or `buyerScope` drops the cached credential (the provider is
asked afresh, for the new user), and every live component starts over as the
new user. `trustap.destroy()` ends them all.

## Look and copy

`TrustapConfiguration.appearance` (and each component's own `appearance`)
sets the variables of the web components' appearance — primary, text,
danger, success, background and border colours, corner and button radius,
font — on the components *and* on Stripe's PaymentSheet and Connect, so what
Stripe draws blends in. The components map it onto Stripe's appearance
themselves: no Stripe type is part of the API. `TrustapTheme.stripeAppearance`
(`TrustapStripeAppearance`: colours, radii, font and `TrustapSheetStyle`) is
what they hand Stripe, for an app that themes Stripe sheets of its own to
match. `componentHighlight: true` (for demos, not
production) gives each component a faint accent outline and a tiny "Trustap"
tag.

The components are light by default: the orders list's heading, switch, tabs
and empty state, and the attribution under "Buy now", are drawn on your
app's own background (cards, sheets and Stripe's sheets fill their own). An
app in dark mode either passes dark `appearance` colours (text, background,
border) or keeps the screens that show the components light
(`.preferredColorScheme(.light)`, `overrideUserInterfaceStyle`).

`locale` picks the English or Italian copy and the money and date format:
`"en-CA"` writes "$650.00" for an amount in CAD.

## What the host app needs

- `CFBundleLocalizations` with `en` in its `Info.plist`: Stripe's own sheets
  use the languages the app declares.
- `NSCameraUsageDescription`: Stripe Connect's verification asserts it.
- A URL scheme for the payment component's `returnURL`, passed back with
  `Trustap.handleRedirect(url)` from `onOpenURL`.

## Backend contract

The components talk only to your backend, with the contract of Trustap
Components for the web: your backend knows the signed-in user and the
listing, and forwards each op to Trustap. Every call is

```
POST {baseURL}/api/trustap/do_action
{"op": "transaction.get", "transaction_id": "tx_…", "site": "your-site", "params": {…}}
```

with `Content-Type`/`Accept: application/json`, `Accept-Language`, and an
`Idempotency-Key` for `transaction.create` (`pay_<listingId>_<uuid>`, kept on the
device until the purchase is confirmed paid, or the backend reports it over:
`payment_already_made`, or a replay whose transaction ended) and the actions
(`act_<tx>_<action>_<epochMs>`). Op inputs (`description`, `carrier`,
`tracking_code`, the list's page token `before_transaction_id`) go under
`params`; `site` is sent on every op when configured. Results are snake_case.

| Op | `TrustapOps` |
|----|--------------|
| `transaction.create` | `createTransaction(listingId:listingSource:idempotencyKey:)` |
| `transaction.get` | `getTransaction(id:)` |
| `transaction.list` | `listTransactions(before:role:limit:)` |
| `transaction.<camelCaseAction>` (9) | `perform(_:transactionId:input:idempotencyKey:)` |
| `kyc.getStatus` / `kyc.createSession` | `getKycStatus()` / `createVerificationSession()` |
| `system.ping` | `ping()` |

`transaction.list` answers one page, most recently updated first: each row
with its `last_event_at` (RFC 3339, beside `transaction`), and a page token
while more rows follow, as `next_cursor` and, the same value, as
`next_before_transaction_id`. The components read the first of `next_cursor`,
`next_before_transaction_id` and `next_before_id` that holds a value and
send it back unchanged as `params.before_transaction_id` for the next page;
the first page sends no `params`. The token is opaque: it is a place in the
list (`cur1_…`), not a transaction id, so a proxy must pass
`before_transaction_id` through as it is and never validate or rebuild it.
A backend that sends neither `last_event_at` nor `next_cursor` keeps working:
its `next_before_transaction_id` is echoed the same way and its rows are
ordered by `events.by_key.created`.

Errors are `{code, message | error, context?, trustap_code?}` → `TrustapError`
with a stable `code`. When the backend refuses a page token (`400`
`invalid_cursor` or `unknown_before_transaction_id`, as while its instances
are being replaced), the orders list starts again from its first page, once.

Auth is a **Bearer token** from your provider closure —
`TrustapTokenProvider = (_ forceRefresh: Bool) async throws -> String` — your
app's credential for your own backend; no Trustap credential ships in the
app. `TrustapAuthSession` caches it and shares one in-flight fetch; on a
`401` the transport refreshes once, then surfaces `authRejected`. The base
URL is `TrustapConfiguration.baseURL`, your backend's origin; to send the
calls yourself instead, pass `Trustap`'s `actionHandler` and no `baseURL`
(exactly one of the two; with both or neither, every op fails with
`invalid_options`). Timeouts:
connect 10 s, read 60 s (a create makes several sequential Trustap calls).

## Changes and licence

[CHANGELOG.md](CHANGELOG.md) lists what each release changed;
[LICENSE](LICENSE) holds the terms.
