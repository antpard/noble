# Noble

[![CI](https://github.com/antpard/noble/actions/workflows/ci.yml/badge.svg)](https://github.com/antpard/noble/actions/workflows/ci.yml)

Noble is a Rails wine store for customers in Spain, with a local catalog, a session-backed cart, customer accounts, and Stripe-hosted card checkout. Noble never handles card details; a signed Stripe webhook confirms payment before an order can be fulfilled.

## Requirements

- Ruby `4.0.10` from `.ruby-version` and its bundled Bundler
- Docker with Docker Compose
- PostgreSQL is provided by the project Compose file

## Local setup

Install Ruby `4.0.10` with your Ruby version manager, then start PostgreSQL:

```bash
docker compose up -d
```

Install gems and prepare the database, then load the wine catalog:

```bash
bin/setup
bin/rails db:seed
```

The PostgreSQL container is exposed on `localhost:5433`. Rails connects with the following development defaults:

```text
database: noble_development
username: noble
password: noble
```

Local development checkout uses a standard delivery price of €4.95, express delivery of €9.95, and a 30-minute stock reservation. These are development-only defaults and can be overridden with `NOBLE_STANDARD_DELIVERY_CENTS`, `NOBLE_EXPRESS_DELIVERY_CENTS`, and `NOBLE_CHECKOUT_RESERVATION_MINUTES` in the Rails process environment. They do not configure production prices.

The test database is `noble_test`. The first PostgreSQL initialization creates it automatically; Rails creates and migrates its test schema when the test suite runs.

## Run the application

Start Rails and the asset watcher with:

```bash
bin/dev
```

The application is available at <http://localhost:4500>.

## Stripe sandbox checkout

Checkout uses Stripe test mode in development. Set these variables in the Rails process environment before starting the app; keep the secret key and webhook signing secret outside Git:

```text
STRIPE_SECRET_KEY=sk_test_...
STRIPE_WEBHOOK_SECRET=whsec_...
NOBLE_BASE_URL=http://localhost:4500
NOBLE_STANDARD_DELIVERY_CENTS=<approved standard delivery price in cents>
NOBLE_EXPRESS_DELIVERY_CENTS=<approved express delivery price in cents>
NOBLE_CHECKOUT_RESERVATION_MINUTES=<reservation duration>
```

Noble does not supply production delivery prices or a reservation duration. Choose and configure them before testing checkout. Production requires an HTTPS `NOBLE_BASE_URL` and live-mode Stripe credentials supplied through the deployment secret manager.

Production uses live-mode Stripe credentials stored outside Git. Set `NOBLE_BASE_URL`, the delivery prices and `NOBLE_CHECKOUT_RESERVATION_MINUTES` in the deployment environment after deciding the production domain, prices and reservation duration. See [Production deployment with Kamal](#production-deployment-with-kamal) for the full setup.

For local webhook delivery, start Rails, then run the Stripe CLI listener in another terminal:

```bash
stripe listen --forward-to localhost:4500/stripe/webhooks
```

Copy the listener's `whsec_...` value into `STRIPE_WEBHOOK_SECRET` for the Rails process and restart Rails. The webhook endpoint handles `checkout.session.completed`, `checkout.session.async_payment_succeeded`, `checkout.session.async_payment_failed`, `checkout.session.expired`, and `charge.refunded`.

Use Stripe's test mode to exercise these scenarios:

1. Complete a card payment. Confirm the order stays pending until the webhook arrives, then becomes paid and the reserved stock stays reduced.
2. Use a Stripe test payment method that is declined. Confirm Stripe reports the failure in hosted Checkout and allows another attempt there.
3. Abandon/cancel that session or let it expire. Once Stripe reports expiry, confirm the order becomes retryable, the cart remains available and stock is restored once.
4. Replay a webhook event and verify it does not create a second order or change stock twice.

Review the event ID, Noble payment state, fulfilment state, stock and customer-facing confirmation for each scenario. Do not copy secret values into issue reports or logs.

These scenarios were executed against the Noble sandbox account on 2026-10-08: approved card payment (4242…), declined payment (4000…0002), and expired session with retry; each transitioned stock and payment state as described above. The status summary and the production-release checklist are in [docs/mvp-status.md](docs/mvp-status.md).

## Production deployment with Kamal

The Kamal configuration targets one AMD64 server and GitHub Container Registry. Cloudflare terminates public HTTPS and the existing Tunnel sends HTTP to Nginx at `http://localhost:80`. Nginx forwards to Kamal Proxy at `http://127.0.0.1:8080`; both listeners are loopback-only. Nginx forwards the public HTTPS scheme and original host to Rails. Remove the Cloudflare Access application for `noble.spluca.org` when the site should be public. PostgreSQL runs as a Kamal accessory on the private Docker network, with persistent data under `/home/apardo/noble-db/data` and no published database port. Database connections use that private network without TLS. The application uses four databases: `noble_production`, `noble_production_cache`, `noble_production_queue` and `noble_production_cable`.

Before the first deployment, prepare:

- An AMD64 server with Docker and Nginx installed, SSH access for `apardo`, and port 22 reachable from the deploy machine. The active Cloudflare Tunnel routes `noble.spluca.org` to `http://localhost:80`.
- Cloudflare DNS/Tunnel for `noble.spluca.org`. Remove the matching Access application to make the website public; Cloudflare Access otherwise continues to require sign-in.
- A public HTTPS webhook relay to `/stripe/webhooks` if the site is internal-only. Stripe must be able to deliver payment events to Noble for paid orders to be confirmed and fulfilled.
- A GitHub CLI login for `antpard` with permission to publish and pull packages (`gh auth refresh --hostname github.com --scopes read:packages,write:packages`).
- Production Stripe keys, delivery prices and stock-reservation duration. Keep credentials in a password manager or secret manager, never in Git. The deploy setup keeps generated `SECRET_KEY_BASE` and PostgreSQL passwords in ignored local files under `.kamal/`.

Set these variables in the deployment shell or secret manager:

```text
NOBLE_STANDARD_DELIVERY_CENTS=<standard delivery price in cents>
NOBLE_EXPRESS_DELIVERY_CENTS=<express delivery price in cents>
NOBLE_CHECKOUT_RESERVATION_MINUTES=<reservation duration>
KAMAL_REGISTRY_PASSWORD=<GitHub token with write:packages>
STRIPE_SECRET_KEY=<production Stripe secret key>
STRIPE_WEBHOOK_SECRET=<production webhook signing secret>
```

After refreshing the GitHub CLI permissions, load its package token without printing it:

```bash
export KAMAL_REGISTRY_PASSWORD="$(gh auth token)"
```

`.kamal/secrets` reads the Stripe credentials from the deployment environment and reads generated `SECRET_KEY_BASE` and database passwords from ignored local files. Stripe webhooks must be reachable through the public HTTPS hostname so Stripe can reach `/stripe/webhooks` if live payments are enabled. Back up `noble-db/data` regularly and verify restoration before relying on the production database. After the server, tunnel, delivery policy and Stripe live approval are ready, build and deploy with:

```bash
bin/kamal setup
```

The container entrypoint prepares the Rails databases during startup. Check the release with `bin/kamal details` and inspect logs with `bin/kamal logs`. Do not run `kamal setup` until the infrastructure and production values above are set; they are not yet present in this repository.

## Cloudflare Tunnel development

For a temporary public URL, use two terminals. Start Rails first:

```bash
bin/dev
```

In a second terminal, start the tunnel:

```bash
cloudflared tunnel --url http://127.0.0.1:4500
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

The system tests require a local Chrome/Chromium installation.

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

<http://localhost:4500/internal/funnel>

The browser report accepts a `days` query parameter between 1 and 90, for example `/internal/funnel?days=7`. This route returns `404` outside development and test. The report shows raw event counts, conversion between consecutive steps, and consistency warnings; it does not silently deduplicate events.

The sandbox checkout and authenticated order history are implemented. Sandbox purchases still require account credentials, configured delivery prices and webhook forwarding. Production launch remains separate: confirm Stripe live-mode approval for wine sales, VAT and invoice handling, actual delivery pricing, a production domain and HTTPS, email delivery, database backup/restore, monitoring, and refund support before enabling live payments.

The current MVP status and prioritized backlog are documented in [`docs/mvp-status.md`](docs/mvp-status.md).

## Noble Journal

The public journal is available at `/journal`. Admins can create and edit stories from **Admin → Journal**. Leave the publication time blank to save a draft, choose a future time to schedule it, or choose a current or past time to publish it. Each article needs a unique URL-friendly slug, a short excerpt, and a body with paragraphs separated by blank lines. The public journal only shows articles whose publication time has arrived. Load the sample stories with `bin/rails db:seed`.

## Demo order scenarios

After loading the catalog, create reproducible demo orders for local review with:

```bash
RAILS_ENV=development bin/rails demo:reset
```

This creates or refreshes only `NBL-DEMO-RECEIVED`, `NBL-DEMO-PREPARING`, and `NBL-DEMO-SHIPPED` for admin workflow review. Order lookup requires a signed-in account and only shows that customer's orders, so these unowned demo records are not visible through customer lookup. The task is development-only and does not modify the catalog or stock.
