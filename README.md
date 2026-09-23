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

Run the integration and model tests:

```bash
bin/rails test
```

Run the browser-based purchase flow:

```bash
bin/rails test:system
```

## Funnel report

The local first-party funnel records aggregate events without customer data. To inspect the last 30 days, run:

```bash
bin/rails 'funnel:report[30]'
```

The report shows catalog, cart, checkout, and completed-order counts plus conversion between consecutive steps. The data is intended for development review; no analytics provider or admin dashboard is included.

The current scope is a simulated guest purchase. Accounts, real payments, shipping integrations, email delivery, inventory synchronization, and back-office tooling are intentionally out of scope.
