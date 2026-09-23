# Noble

[![CI](https://github.com/antpard/noble/actions/workflows/ci.yml/badge.svg)](https://github.com/antpard/noble/actions/workflows/ci.yml)

Noble is a Rails wine-store mockup with a local catalog, a session-backed guest cart, and a simulated checkout flow.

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

The current scope is a simulated guest purchase. Accounts, real payments, shipping integrations, email delivery, inventory synchronization, and back-office tooling are intentionally out of scope.

The current MVP status and prioritized backlog are documented in [`docs/mvp-status.md`](docs/mvp-status.md).

## Demo order scenarios

After loading the catalog, create reproducible order states for local review with:

```bash
RAILS_ENV=development bin/rails demo:reset
```

This creates or refreshes only `NBL-DEMO-RECEIVED`, `NBL-DEMO-PREPARING`, and `NBL-DEMO-SHIPPED`. Look them up at <http://localhost:3000/orders/lookup> to review the confirmation and status timeline. The task is development-only and does not modify the catalog or stock.
