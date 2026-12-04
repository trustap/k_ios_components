# Changelog

Trustap Components for iOS, Kijiji's package `k_ios_components`.
Versions follow [Semantic Versioning](https://semver.org). Each version is the
git tag of the same name, and `TrustapVersion.current` in the code.

## 1.2.0

- Changed: the orders list is ordered by last update, most recently updated
  first, where it was by creation. A Trustap row is placed and dated by the
  backend's `last_event_at`, a new field on each row of `transaction.list`,
  so a transaction that changes moves to the top at the next refresh of the
  first page: the rows that were above it move down by one, and it is never
  listed twice. "Date" on a Trustap row is the day it last changed. Trustap
  rows that share a time go by transaction id, descending, as the backend
  lists them; before, they kept the order they were fetched in. Your own
  rows (`hostTransactions`) are still placed by their `date`: pass the
  order's last update there to keep the two kinds in one order.
- Changed: the list pages with the backend's page token, read from
  `next_cursor`, then `next_before_transaction_id`, then `next_before_id`,
  and sent back unchanged as `params.before_transaction_id`. The request is
  the one 1.1.0 sends. `TrustapTransactionPage.nextBeforeTransactionId` and
  `TrustapOrdersState.nextBeforeTransactionId` keep their names and hold that
  token: opaque, and no longer always a transaction id.
- Changed: `TrustapOrdersState` keeps `views` in the list's order.
  `refresh(firstPage:)` replaces the whole list with the page when the page
  is the last one too, or when none of its rows is listed already just as
  it stands (a whole page of rows changed since the last fetch): the list
  is back to its first page, and loads on from there. Otherwise it joins
  the page to the rows held, also when only the first page is in; before,
  that page replaced them, so a row a new transaction pushed off the first
  page left the list until the user scrolled to it again. With only the
  first page in, the page token is the new page's, as before.
  `append(nextPage:)` and `refresh(firstPage:)` keep the more recently
  updated copy of a transaction; before, the later answer always won.
- Added: `TrustapTransactionView.lastEventAt`, and a `lastEventAt` argument,
  `nil` by default, at the end of its initialiser.
- Added: `TrustapOrders.updatedAt(_:timeZone:)`, when a Trustap row last
  changed: its `last_event_at`, or when it was created.
- Added: `TrustapOrdersState.append(nextPage:fetchedWith:)`, which takes a
  page only while the token it was fetched with is still where the list
  ends, and says whether it did.
- Added: `TrustapOrders.isRefusedCursor(_:)`. When the backend refuses a page
  token (`400` `invalid_cursor` or `unknown_before_transaction_id`), the list
  starts again from its first page, once, instead of showing "Try again".
- Added: `TrustapOrdersLoads`, the pages of the list that are on their way
  and what becomes of each when it lands: the rules
  `TrustapTransactionsElement` loads by, as a value beside
  `TrustapOrdersState`.
- Added: `TrustapOrdersPolling`, when the list refreshes its first page by
  itself: the rules `TrustapTransactionsElement` polls by, as a value beside
  `TrustapOrdersLoads`.
- Fixed: a first-page refresh that replaced the list while the next page was
  on its way could lose the row the list used to end on. That page is now
  dropped and asked for again from where the list ends.
- Fixed: a list that started over (another tab, or a new `role`) while the
  next page was on its way did not ask for that page again while its end
  stayed in sight, and kept its spinner. The page is now asked for from the
  new list's end once its first page lands.
- Changed: the list refreshes its first page every 60 s by default
  (`TrustapOrders.defaultPollInterval`, the default of `pollInterval`),
  where it was every 15 s. A `pollInterval` you set is still used, at
  least 5 s, and 0 still turns the refresh off.
- Changed: the list polls only while it is on screen and the app is in the
  foreground, never in the background, as before. Back in the foreground
  after longer than `pollInterval` since its first page was last asked for,
  it refreshes at once, then every `pollInterval`; back sooner, it waits
  out the rest of the interval, where before it waited a whole one. Any
  first page asked for (pull to refresh, a new tab) restarts the wait, and
  a poll never starts while a first page is on its way. Pull to refresh
  still fetches at once.
- Changed: a list mounted again with rows (a tab switched back, a screen
  popped back to) fetches its first page at once only when the rows are from
  a first page asked for `pollInterval` or more ago (always, with
  `pollInterval` 0), or an action went through the same `Trustap` since (a
  `transaction:action` or a `payment:succeeded`), or a new tab's first page
  was cut short. Otherwise it keeps its rows and polls after the rest of the
  interval, where before it refreshed them in place every time. A list
  mounted for the first time still loads at once.
- Added: `TrustapOrdersPolling.refreshesOnRemount(now:actions:)` and
  `firstPageLanded()`, and `TrustapEvent.changesOrders`, the actions that
  make a list mounted again refresh at once.
- Compatible with a backend that still lists by creation: with no
  `last_event_at` and no `next_cursor` the rows are ordered and dated by when
  they were created and the list pages with `next_before_transaction_id`, as
  in 1.1.0.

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
