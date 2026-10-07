# Stripe Checkout Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Replace Noble's simulated purchase with a Stripe-hosted, paid checkout for authenticated customers shipping to Península and Baleares.

**Architecture:** Rails creates an order from authoritative prices and reserves stock transactionally, then creates a hosted Stripe Checkout Session. A signed, idempotent webhook is the sole authority for payment state; return pages only display persisted state. Payment state is kept separate from order fulfilment state.

**Tech Stack:** Rails 8.1, Ruby, PostgreSQL, Stripe Checkout Sessions and webhooks, Turbo, Minitest, Capybara, Solid Queue.

**Spec:** `docs/superpowers/specs/2026-10-06-stripe-checkout-design.md`

## Global Constraints

- Checkout requires the existing authenticated user.
- Ship only to Spanish postal codes in Península and Baleares; reject Canarias, Ceuta and Melilla in server-side validation.
- Use EUR and server-calculated order, shipping and tax amounts; never accept amounts or payment state from browser parameters.
- Use Stripe-hosted Checkout; Noble must not receive or store card details.
- Verify webhook signatures on the raw request body and make all event effects idempotent.
- Do not mark an order paid because the customer reached the success URL.
- Do not prepare or ship an order before payment is confirmed.
- Keep Stripe secrets out of source control and separate sandbox from production credentials.
- Do not enable live processing until shipping prices, territory rules, production credentials, HTTPS and Stripe approval are confirmed.

## Review Focus

- Concurrent checkouts for the final bottles must not oversell; lock wines and reserve stock in one transaction (Task 1).
- Old, duplicated or out-of-order Stripe events must not change a later payment attempt or release stock twice (Task 3).
- Invalid signatures and amount, currency, order or session mismatches must never mark an order paid (Task 3).
- Redirects, order references and another customer's account must not disclose order PII (Task 4).
- A Stripe API outage, expiration or delayed webhook must leave a recoverable order and eventually release stale reservations (Tasks 2–3).

---

### Task 1: Order totals, delivery coverage and stock reservation lifecycle

**Files:**
- Create: migration adding `payment_status`, shipping/total amounts, Stripe Checkout Session ID and Stripe PaymentIntent ID to `orders`; create `stripe_webhook_events` table in Task 3 instead.
- Create: `app/services/order_checkout.rb`
- Create: `app/services/spain_delivery_coverage.rb`
- Modify: `app/models/order.rb`
- Modify: `db/schema.rb`
- Test: `test/models/order_test.rb`
- Test: `test/services/order_checkout_test.rb`
- Test: `test/services/spain_delivery_coverage_test.rb`

**Interfaces:**
- Consumes: `Cart`, `Wine.lock`, `OrderItem` snapshots and authenticated `User`.
- Produces: `SpainDeliveryCoverage.covers?(postal_code) -> boolean`; `OrderCheckout.call!(user:, attributes:, cart_state:) -> Order`; `OrderCheckout.retry!(order:) -> Order`; both raise `OrderCheckout::Unavailable` for invalid delivery/stock. Persisted `payment_status` (`pending`, `paid`, `failed`, `expired`, `refunded`) and `Order#mark_paid!`, `#fail_payment!`, `#expire_payment!`, `#mark_refunded!`, `#release_reservation!`.

- [x] **Step 1: Add failing coverage tests** for Spanish five-digit postcodes, accepting Península and Balearic examples and rejecting Canary Island (`35`, `38`), Ceuta (`51`), Melilla (`52`), malformed and blank values. Add `OrderCheckout` tests asserting subtotal, configured delivery amount, total, snapshots, user and pending/awaiting states.
- [x] **Step 2: Run the focused model/service tests** with `RAILS_ENV=test bin/rails test test/models/order_test.rb test/services/order_checkout_test.rb test/services/spain_delivery_coverage_test.rb`; confirm the new interfaces fail before implementation.
- [x] **Step 3: Add persisted checkout fields and safe migration defaults.** Keep legacy orders as paid by backfilling `payment_status` to `paid`, shipping to zero and total to existing subtotal; set new checkout creation explicitly to pending. Preserve existing order data and valid DB constraints, including the order status check constraint.
- [x] **Step 4: Implement server-side delivery coverage and required delivery price configuration.** Read `NOBLE_STANDARD_DELIVERY_CENTS` and `NOBLE_EXPRESS_DELIVERY_CENTS`, fail closed when unset, and calculate cents from the selected delivery method. Tests use explicit test-only values; do not introduce production defaults.
- [x] **Step 5: Implement `OrderCheckout.call!`.** Revalidate cart quantities, lock wine rows, reject unavailable stock, create an `awaiting_payment` order with `payment_status: pending`, persist line snapshots and amounts, and decrement available stock atomically. Ensure the operation can be called only once for an active reservation.
- [x] **Step 6: Add lifecycle methods and model/database constraints.** Persist `paid_at`, `reservation_expires_at`, and `stock_released_at`. A paid order becomes operational `received`; failed/expired orders become `cancelled`; release reserved stock exactly once; only paid orders may advance to `preparing` or `shipped`. Extend status labels/messages and preserve existing transitions for old paid/simulated records.
- [x] **Step 7: Add retry tests and implement `OrderCheckout.retry!(order:)`.** For an order in `failed` or `expired` payment state, lock and recheck all wines, reserve stock again atomically, set payment to pending/operation to `awaiting_payment`, and retain the same order and snapshots. Reject retries of paid, preparing, shipped or currently pending orders.
- [x] **Step 8: Run focused tests** and `bin/rubocop`; expected: service, locking, stock release, retry, status constraints, and old-order compatibility pass.
- [x] **Step 9: Commit** as `feat: model pending paid wine orders`.

### Task 2: Hosted Stripe Checkout session creation

**Files:**
- Modify: `Gemfile`
- Modify: `Gemfile.lock`
- Create: `app/services/stripe_checkout_session.rb`
- Modify: `app/controllers/checkout_controller.rb`
- Modify: `config/routes.rb`
- Modify: `config/initializers/filter_parameter_logging.rb`
- Test: `test/services/stripe_checkout_session_test.rb`
- Test: `test/controllers/checkout_controller_test.rb`

**Interfaces:**
- Consumes: `OrderCheckout.call!` and an order with persisted authoritative totals.
- Produces: `StripeCheckoutSession.create(order:) -> Stripe Checkout Session`; controller redirects to Stripe's hosted URL. Stripe SDK version is selected from the current supported Ruby SDK when executing this plan and pinned by Bundler.

- [x] **Step 1: Add failing service/controller tests** for EUR, one-time payment, persisted line item names/quantities/cents, shipping in total, order ID metadata, customer email, success/cancel URLs, and redirect to hosted URL. Stub Stripe at the network boundary; assert no card data or client-supplied total is sent.
- [x] **Step 2: Run focused tests** with `RAILS_ENV=test bin/rails test test/services/stripe_checkout_session_test.rb test/controllers/checkout_controller_test.rb`; verify missing adapter behavior fails.
- [x] **Step 3: Add and lock the Stripe Ruby SDK dependency** using Bundler, selecting a supported stable release compatible with the app's Ruby version.
- [x] **Step 4: Implement Stripe session creation** from the persisted order only, with configured test/live API key, metadata containing internal order ID, success URL and cancel URL. Store the Stripe session ID on the order before redirecting.
- [x] **Step 5: Refactor `CheckoutController#create`** to validate form/cart, update the signed-in user's contact details, call `OrderCheckout.call!`, create the Stripe session, and redirect. On Stripe API failure, mark the attempt failed and release reserved stock; preserve cart and submitted form values for retry.
- [x] **Step 6: Add authenticated payment retry route** `POST /orders/:id/payment-attempt`; call `OrderCheckout.retry!`, create and store a new session, and redirect to Stripe. On API failure, return the order to a retryable failed state and release the reservation.
- [x] **Step 7: Add required `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, `NOBLE_BASE_URL`, `NOBLE_STANDARD_DELIVERY_CENTS`, `NOBLE_EXPRESS_DELIVERY_CENTS`, and `NOBLE_CHECKOUT_RESERVATION_MINUTES` configuration** with environment-specific secrets; filter secret values from logs. Require explicit test-only values in test config. Do not add secret values or production shipping defaults to committed config.
- [x] **Step 8: Run focused tests and `bin/rubocop`; expected: session payload uses order totals and Stripe outages do not strand stock.**
- [x] **Step 9: Commit** as `feat: redirect wine checkout to Stripe`.

### Task 3: Signed webhooks, idempotency and stale reservation recovery

**Files:**
- Create: migration and `app/models/stripe_webhook_event.rb`
- Create: `app/controllers/stripe_webhooks_controller.rb`
- Create: `app/services/stripe_webhook_processor.rb`
- Create: `app/jobs/expire_pending_orders_job.rb`
- Modify: `config/routes.rb`
- Modify: `config/recurring.yml`
- Test: `test/controllers/stripe_webhooks_controller_test.rb`
- Test: `test/services/stripe_webhook_processor_test.rb`
- Test: `test/jobs/expire_pending_orders_job_test.rb`

**Interfaces:**
- Consumes: Stripe's signed event body and order/session association from Task 2.
- Produces: `StripeWebhookProcessor.call(event:)`; unique persisted event IDs; verified handling of `checkout.session.completed`, `checkout.session.async_payment_succeeded`, `checkout.session.async_payment_failed`, `checkout.session.expired`, and full `charge.refunded` events; scheduled recovery for expired pending orders.

- [x] **Step 1: Add failing webhook tests** for valid signature, invalid signature, malformed payload, duplicate event ID and all five supported event types. Assert signature is verified against raw body and that only a matching session with expected amount and currency can mark an order paid; a full refund event changes payment state once.
- [x] **Step 2: Run focused webhook tests** and verify failure before implementation.
- [x] **Step 3: Add webhook event persistence** with a unique Stripe event ID, event type, resource/order references and processed timestamp; avoid storing full customer/card payloads.
- [x] **Step 4: Implement the unauthenticated public webhook endpoint** with a route-specific authentication and CSRF exemption, signature verification using the environment's webhook secret, and safe error responses for invalid events.
- [x] **Step 5: Implement the processor transactionally and idempotently.** Ignore already-processed events; reject stale sessions; verify event outcome, amount and currency; mark payment and fulfilment state; persist PaymentIntent ID for later refunds; find full refunds through that ID; release stock once for failure/expiry; record event completion atomically with the order update.
- [x] **Step 6: Add stale-pending recovery** that finds due orders, checks or expires the corresponding Stripe session where possible, and releases only reservations still held. Schedule the job through Solid Queue recurring configuration.
- [x] **Step 7: Run focused webhook/job tests and `bin/rubocop`; expected: duplicate, delayed, failed and expired deliveries preserve stock and state invariants.**
- [x] **Step 8: Commit** as `feat: process Stripe checkout webhooks`.

### Task 4: Private order status, account history and admin payment operations

**Files:**
- Modify: `app/controllers/orders_controller.rb`
- Modify: `app/controllers/account_controller.rb`
- Modify: `app/controllers/admin/orders_controller.rb`
- Modify: `app/controllers/admin/dashboard_controller.rb`
- Modify: `app/views/orders/confirmation.html.erb`
- Modify: `app/views/orders/lookup.html.erb`
- Modify: `app/views/account/show.html.erb`
- Modify: `app/views/admin/orders/index.html.erb`
- Modify: `app/views/admin/orders/show.html.erb`
- Modify: `app/views/admin/dashboard/show.html.erb`
- Modify: `config/routes.rb`
- Test: `test/controllers/orders_controller_test.rb`
- Test: `test/controllers/account_controller_test.rb`
- Test: `test/controllers/admin/orders_controller_test.rb`
- Test: `test/controllers/admin/dashboard_controller_test.rb`
- Test: `test/system/wine_purchase_test.rb`

**Interfaces:**
- Consumes: paid/pending/cancelled order lifecycle from Tasks 1–3.
- Produces: authenticated order status/confirmation and account history; operational admin actions disabled until paid; display of item subtotal, shipping, total, and payment/fulfilment states.

- [x] **Step 1: Add failing privacy and state tests.** Confirm unauthenticated lookup cannot retrieve customer/order details, a customer sees only their own order, success redirect before webhook remains pending, another user's order is inaccessible, and admin cannot advance an unpaid order.
- [x] **Step 2: Run focused controller/system tests** to capture existing reference exposure and simulated-checkout assumptions.
- [x] **Step 3: Remove public reference-based order disclosure.** Require the existing authenticated user for confirmation and order lookup; query via `Current.user.orders`; use an unguessable reference only as a display/support identifier, never as authorization. On an authenticated confirmation/status request, clear the browser cart only after the order is persisted as paid and only when its contents exactly match that order's item IDs and quantities; preserve a cart changed since checkout. Update order links in account views.
- [x] **Step 4: Rework confirmation and account views** to explain pending, paid and cancelled payment states; render item subtotal, delivery charge and total; keep fulfillment timeline meaningful only after payment; provide a retry-payment action only for the current user's failed/expired order.
- [x] **Step 5: Rework admin order operations.** Include payment state and totals in list/detail/CSV; ensure only paid orders can be advanced; show unpaid/cancelled states and prevent preparing/shipping actions. Include pending payments requiring attention in dashboard.
- [x] **Step 6: Update existing order lookup routes/views and their tests** to preserve an authenticated account recovery/status path without exposing existence or PII by reference. Show a pending state and a safe way to recheck status after returning from Stripe; do not treat the return URL as payment evidence.
- [x] **Step 7: Run focused order/account/admin/system tests and `bin/rubocop`; expected: order data is isolated and admin lifecycle reflects payment state.**
- [x] **Step 8: Commit** as `feat: secure paid order status and operations`.

### Task 5: Stripe sandbox purchase and release readiness checks

**Files:**
- Modify: `test/system/wine_purchase_test.rb`
- Modify: `docs/mvp-status.md`
- Modify: `README.md`
- Review: Stripe Dashboard test-mode webhook configuration and local/public sandbox configuration; do not commit secrets.

**Interfaces:**
- Consumes: complete hosted-checkout and webhook flow from Tasks 1–4.
- Produces: reproducible instructions and verification evidence for one successful, one declined, and one expired/cancelled sandbox purchase.

- [x] **Step 1: Add/adjust system coverage** for pending state before webhook, paid state after webhook, preserved cart after cancellation and no duplicate order/stock effects after webhook retry.
- [x] **Step 2: Run the focused system test and full `bin/ci`**; expected: checkout, account, admin, and existing security/style checks pass.
- [x] **Step 3: Configure sandbox webhook endpoint** for Noble and subscribe only to the required checkout session events; store the endpoint signing secret outside Git.
    - Sandbox account `acct_1UNfy0R3rrkfoP3h`; `stripe listen` subscribes only to `checkout.session.completed/async_payment_succeeded/async_payment_failed/expired` + `charge.refunded`, forwarding to `localhost:3000/stripe/webhooks` (HTTP 200 in listener log). Signing secret is the ephemeral listen value held only in the git-ignored `.env`, never committed.
- [x] **Step 4: Perform sandbox scenarios** using Stripe's test payment methods; record event IDs, resulting Noble payment state, stock changes, and user-visible status without logging secrets.
    - success: card 4242… → `checkout.session.completed` `evt_1UO4AbR3rrkfoP3hLKGKlFLI`; order `pending`→`paid` (`received`), storefront "Payment received", stock 9→8, 1 stored event.
    - declined: card 4000…0002 → hosted "declined" notice; order stays `pending`, stock held (before−1), session stays `open`, 0 stored events.
    - expired + retry: API-expire → expired event → order `expired`/`cancelled`, stock released; "Try payment again" created a distinct new open session, re-expired cleanly. Full runbook in README / SDD ledger (local).
- [x] **Step 5: Update README and MVP status** to distinguish sandbox-ready from production-ready and document required environment variables, delivery-price configuration, test steps, and operational reconciliation.
- [ ] **Step 6: Review deployment prerequisites separately.** Confirm live Stripe approval, real delivery rates, production domain/HTTPS, outbound email, PostgreSQL backups/restores and monitoring before any live-mode activation.
    - Review documented 2026-10-08 in the "Checklist de producción" of `docs/mvp-status.md` with the current status per item. Everything depends on external decisions/confirmations (Stripe live approval for wine sales, delivery amounts and labels, VAT/invoicing, HTTPS domain via `config/deploy.yml` proxy SSL, email provider, PostgreSQL backup/restore, monitoring, and operational refund contact); code poses no blocker. Keep this checkbox open until those items are confirmed.
- [x] **Step 7: Commit** as `docs: document Stripe checkout verification`.

## Unresolved release inputs

- Standard and express delivery prices in cents and their customer-facing labels.
- Whether shipping is tax-inclusive and the approved VAT/invoice handling for Noble's catalogue and delivery fees.
- Stock reservation duration and whether any asynchronous payment methods should be enabled initially.
- Confirmation from Stripe that the account is approved for online wine sales; sandbox access alone is not live-processing approval.
- Operational contact, refund handling and customer email provider for launch.
