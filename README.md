# Noble

[![CI](https://github.com/antpard/noble/actions/workflows/ci.yml/badge.svg)](https://github.com/antpard/noble/actions/workflows/ci.yml)

Noble is a Rails wine store for customers in Spain, with a local catalog, a session-backed cart, customer accounts, and Stripe-hosted card checkout. Noble never handles card details; a signed Stripe webhook confirms payment before an order can be fulfilled.

## Requirements

- Ruby and Bundler compatible with the versions in `Gemfile.lock`
- Docker with Docker Compose
- PostgreSQL is provided by the project Compose file

## Local setup

Start the development and test databases:

```bash
docker compose up -d
```

Prepare the development database and load the catalog:

```bash
bin/rails db:migrate
bin/rails db:seed
```

The PostgreSQL container is exposed on `localhost:5433`. Rails connects with the following development defaults:

```text
database: noble_development
username: noble
password: noble
```

The test database is `noble_test`. The first PostgreSQL initialization creates it automatically; Rails creates and migrates its test schema when the test suite runs.

## Run the application

Start Rails and the asset watcher with:

```bash
bin/dev
```

The application is available at <http://localhost:3000>.

## Stripe sandbox checkout

Checkout uses Stripe test mode in development. Set these variables in the Rails process environment before starting the app; keep the secret key and webhook signing secret outside Git:

```text
STRIPE_SECRET_KEY=sk_test_...
STRIPE_WEBHOOK_SECRET=whsec_...
NOBLE_BASE_URL=http://localhost:3000
NOBLE_STANDARD_DELIVERY_CENTS=<approved standard delivery price in cents>
NOBLE_EXPRESS_DELIVERY_CENTS=<approved express delivery price in cents>
NOBLE_CHECKOUT_RESERVATION_MINUTES=<reservation duration>
```

Noble does not supply production delivery prices or a reservation duration. Choose and configure them before testing checkout. Production requires an HTTPS `NOBLE_BASE_URL` and live-mode Stripe credentials supplied through the deployment secret manager.

Kamal passes `STRIPE_SECRET_KEY` and `STRIPE_WEBHOOK_SECRET` as container secrets. Store their live-mode values in the deployment secret source (never in Git); configure `NOBLE_BASE_URL`, both delivery-price variables, and `NOBLE_CHECKOUT_RESERVATION_MINUTES` as destination-specific clear environment values in `config/deploy.yml` after deciding the production domain, prices, and reservation duration.

For local webhook delivery, start Rails, then run the Stripe CLI listener in another terminal:

```bash
stripe listen --forward-to localhost:3000/stripe/webhooks
```

Copy the listener's `whsec_...` value into `STRIPE_WEBHOOK_SECRET` for the Rails process and restart Rails. The webhook endpoint handles `checkout.session.completed`, `checkout.session.async_payment_succeeded`, `checkout.session.async_payment_failed`, `checkout.session.expired`, and `charge.refunded`.

Use Stripe's test mode to exercise these scenarios:

1. Complete a card payment. Confirm the order stays pending until the webhook arrives, then becomes paid and the reserved stock stays reduced.
2. Use a Stripe test payment method that is declined. Confirm Stripe reports the failure in hosted Checkout and allows another attempt there.
3. Abandon/cancel that session or let it expire. Once Stripe reports expiry, confirm the order becomes retryable, the cart remains available and stock is restored once.
4. Replay a webhook event and verify it does not create a second order or change stock twice.

Review the event ID, Noble payment state, fulfilment state, stock and customer-facing confirmation for each scenario. Do not copy secret values into issue reports or logs.

These scenarios were executed against the Noble sandbox account on 2026-10-08: approved card payment (4242…), declined payment (4000…0002), and expired session with retry; each transitioned stock and payment state as described above. The status summary and the production-release checklist are in [docs/mvp-status.md](docs/mvp-status.md).

## Cloudflare Tunnel development

For a temporary public URL, use two terminals. Start Rails first:

```bash
bin/dev
```

In a second terminal, start the tunnel:

```bash
cloudflared tunnel --url http://127.0.0.1:3000
```

Then restart Rails with the hostname from the tunnel URL, without the `https://` prefix:

```bash
CLOUDFLARE_TUNNEL_HOST=<tunnel-hostname> bin/dev
```

Rails allows only that configured hostname in development.

## Tests

Run the complete Rails test suite:

```bash
bin/rails test
```

Run the browser-based purchase flow:

```bash
bin/rails test:system
```

Run all checks used by CI, including style and security audits:

```bash
bin/ci
```

## Funnel report

The local first-party funnel records aggregate events without customer data. Its stages are tracked in this order:

```text
catalog_viewed → product_viewed → cart_item_added → cart_viewed → checkout_viewed → order_completed
```

To inspect the last 30 days from the command line, run:

```bash
bin/rails 'funnel:report[30]'
```

For a read-only browser report during local development, open:

<http://localhost:3000/internal/funnel>

The browser report accepts a `days` query parameter between 1 and 90, for example `/internal/funnel?days=7`. This route returns `404` outside development and test. The report shows raw event counts, conversion between consecutive steps, and consistency warnings; it does not silently deduplicate events.

The sandbox checkout and authenticated order history are implemented. Sandbox purchases still require account credentials, configured delivery prices and webhook forwarding. Production launch remains separate: confirm Stripe live-mode approval for wine sales, VAT and invoice handling, actual delivery pricing, a production domain and HTTPS, email delivery, database backup/restore, monitoring, and refund support before enabling live payments.

The current MVP status and prioritized backlog are documented in [`docs/mvp-status.md`](docs/mvp-status.md).

## Demo order scenarios

After loading the catalog, create reproducible demo orders for local review with:

```bash
RAILS_ENV=development bin/rails demo:reset
```

This creates or refreshes only `NBL-DEMO-RECEIVED`, `NBL-DEMO-PREPARING`, and `NBL-DEMO-SHIPPED` for admin workflow review. Order lookup requires a signed-in account and only shows that customer's orders, so these unowned demo records are not visible through customer lookup. The task is development-only and does not modify the catalog or stock.
