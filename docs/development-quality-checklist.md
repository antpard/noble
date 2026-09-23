# Development quality checklist

Use this checklist before considering a local storefront change ready for review.

## Environment

- [ ] PostgreSQL is running with `docker compose up -d`.
- [ ] Development schema is current with `bin/rails db:migrate`.
- [ ] Development catalog is loaded with `bin/rails db:seed` when fixtures or seed data changed.
- [ ] The application and asset watcher start with `bin/dev`.
- [ ] Any public preview uses the optional development tunnel only; no deploy is part of this checklist.

## Storefront behavior

- [ ] Catalog search and filters preserve a usable mobile layout.
- [ ] Product pages expose the expected metadata and related wines.
- [ ] Cart quantities are positive, capped by stock, and resilient to stale session lines.
- [ ] Unavailable cart lines provide a recovery path and cannot reach checkout.
- [ ] Checkout validates guest details, locks stock, persists an order, and clears the cart only after success.
- [ ] Confirmation and order lookup recover cleanly from unknown references.

## Verification

- [ ] `bin/rails test` passes.
- [ ] `bin/rails test:system` passes.
- [ ] `bin/ci` passes, including style, security, and dependency audits.
- [ ] Changes are reviewed with `git diff` and the worktree is clean after commit.

## Funnel and SEO

- [ ] Funnel events remain limited to the documented stages and contain no customer data.
- [ ] Funnel reports use an explicit time window and make inconsistent counts visible.
- [ ] Sitemap and robots behavior are checked when catalog or route visibility changes.
