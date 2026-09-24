# Admin Audit Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add immutable, admin-only audit events for critical wine and order changes, with atomic persistence and readable activity/history views.

**Architecture:** Introduce `AdminAuditEvent` as an append-only model with explicit before/after snapshots and a constrained action vocabulary. Record events inside the existing admin mutation transactions, then expose a read-only `/admin/audit-events` list and resource-specific histories through server-rendered views.

**Tech Stack:** Rails 8.1, Active Record/PostgreSQL JSONB, ERB, existing `Admin::BaseController`, Minitest request/model tests, Capybara system tests, and Noble CSS.

**Spec:** `docs/superpowers/specs/2026-09-24-admin-audit-design.md`

## Global Constraints

- Audit events are append-only; no application route may update or destroy them.
- The actor is always `Current.user`; clients cannot submit `user_id`, timestamps, or actor data.
- Only admins may create or read audit events.
- Allowed actions are exactly `wine.created`, `wine.updated`, `wine.stock_changed`, `wine.visibility_changed`, and `order.status_changed`.
- Snapshots are explicit filtered hashes; never serialize complete Active Record objects.
- Secrets, passwords, tokens, cookies, and full payment data must never enter snapshots.
- Business mutation and audit event creation happen in one database transaction.
- Failed business operations create no audit event and leave no partial mutation.
- Preserve guest checkout, current stock locking, order snapshots, and unrelated worktree changes.
- Final acceptance requires `bin/ci` to pass.

## Review Focus

- A failed mutation must roll back both business data and its audit event; cover transaction failure in service/controller tests.
- A forged actor or snapshot parameter must not change the recorded actor or introduce unauthorized fields; cover controller request tests.
- Audit reads and HTTP mutation attempts must be admin-only and append-only; cover anonymous/customer/administrator matrix tests.
- Hidden wines and guest orders must still show useful historical audit context without leaking sensitive data; cover resource-history tests.
- Date/action/actor filters must be bounded and deterministic; cover list-controller tests with invalid and valid parameters.

### Task 1: Add the immutable audit event model and database schema

**Files:**
- Create: `db/migrate/TIMESTAMP_create_admin_audit_events.rb`
- Create: `app/models/admin_audit_event.rb`
- Modify: `app/models/user.rb`
- Test: `test/models/admin_audit_event_test.rb`

**Interfaces:**
- `AdminAuditEvent::ACTIONS` contains the five allowed action strings.
- `AdminAuditEvent.record!(actor:, action:, record:, before:, after:)` creates and returns an event.
- `user.admin_audit_events` returns events created by that user.

- [ ] **Step 1: Write failing model tests**

  Test valid recording, rejection of non-admin actors, unknown actions, unsaved records, missing snapshots, and a foreign-key association. Assert serialized JSON contains only supplied keys and that the event has no update/destroy application API.

- [ ] **Step 2: Run RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/models/admin_audit_event_test.rb
  ```

  Expected: FAIL because the table, model, and association do not exist.

- [ ] **Step 3: Implement migration and model**

  Add JSONB `before_data`/`after_data` with `{}` defaults, required actor/action/polymorphic record fields, timestamps, foreign key, and the three indexes in the spec. Implement validations and `record!`; reject non-admin actors and normalize hashes through `to_h.stringify_keys` without adding implicit model attributes.

- [ ] **Step 4: Run focused tests and commit**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/models/admin_audit_event_test.rb
  git add db/migrate app/models/admin_audit_event.rb app/models/user.rb test/models/admin_audit_event_test.rb
  git commit -m "feat: add immutable admin audit events"
  ```

### Task 2: Integrate atomic audit recording into wine operations

**Files:**
- Modify: `app/controllers/admin/wines_controller.rb`
- Modify: `app/models/wine.rb` only if a domain transaction helper is needed
- Test: `test/controllers/admin/wines_controller_test.rb`
- Test: `test/models/admin_audit_event_test.rb`

**Interfaces:**
- Wine create records `wine.created`.
- Wine update records `wine.updated` with changed editorial fields only.
- Stock update records `wine.stock_changed` with `stock` before/after.
- Visibility toggle records `wine.visibility_changed` with `active` before/after.

- [ ] **Step 1: Write failing integration tests**

  For each admin mutation, assert exactly one event, the current admin actor, expected action, and filtered snapshots. Add a forced audit failure test that asserts the wine mutation rolls back.

- [ ] **Step 2: Run RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/wines_controller_test.rb test/models/admin_audit_event_test.rb
  ```

  Expected: FAIL because current mutations do not create events.

- [ ] **Step 3: Add transaction boundaries and explicit snapshots**

  Wrap create/update/stock/toggle operations in `Wine.transaction`. Capture whitelisted before/after values, call `AdminAuditEvent.record!` after the business save, and allow exceptions to roll back the transaction. For updates, compute changes from the permitted attribute set rather than serializing the full record.

- [ ] **Step 4: Run focused and full Rails tests**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/wines_controller_test.rb test/controllers/admin/orders_controller_test.rb test/controllers/checkout_controller_test.rb
  ```

- [ ] **Step 5: Commit**

  ```bash
  git add app/controllers/admin/wines_controller.rb app/models/wine.rb test/controllers/admin/wines_controller_test.rb test/models/admin_audit_event_test.rb
  git commit -m "feat: audit admin wine mutations"
  ```

### Task 3: Integrate atomic audit recording into order transitions

**Files:**
- Modify: `app/controllers/admin/orders_controller.rb`
- Test: `test/controllers/admin/orders_controller_test.rb`
- Test: `test/models/admin_audit_event_test.rb`

**Interfaces:**
- Valid status changes create `order.status_changed` with status before/after.
- Invalid transitions create no event and preserve the order.

- [ ] **Step 1: Write failing order audit tests**

  Assert valid `received → preparing` and `preparing → shipped` events, actor correctness, snapshots, and no event for invalid jumps/retrogressions.

- [ ] **Step 2: Run RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/orders_controller_test.rb
  ```

  Expected: FAIL because order transitions are not audited.

- [ ] **Step 3: Wrap transition and audit in one transaction**

  Capture the current status, call `advance_to!`, record the event with the new status, and let any audit exception roll back the order transition. Keep invalid transitions rendering 422 with no event.

- [ ] **Step 4: Run order and full Rails tests, then commit**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/orders_controller_test.rb test/models/order_test.rb
  git add app/controllers/admin/orders_controller.rb test/controllers/admin/orders_controller_test.rb test/models/admin_audit_event_test.rb
  git commit -m "feat: audit admin order transitions"
  ```

### Task 4: Add admin audit activity listing and filters

**Files:**
- Create: `app/controllers/admin/audit_events_controller.rb`
- Create: `app/views/admin/audit_events/index.html.erb`
- Modify: `config/routes.rb`
- Modify: `app/views/admin/dashboard/show.html.erb`
- Test: `test/controllers/admin/audit_events_controller_test.rb`

**Interfaces:**
- `GET /admin/audit-events` named `admin_audit_events_path`.
- Filters: `action`, `user_id`, `from`, and `to`; invalid values normalize to no filter.
- Results eager-load actor and auditable record and order newest first.

- [ ] **Step 1: Write failing request tests**

  Cover admin access, anonymous/customer denial, action/user/date filters, readable event summaries, and 404/400-safe handling of invalid filter values.

- [ ] **Step 2: Run RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/audit_events_controller_test.rb
  ```

  Expected: FAIL because route/controller/view do not exist.

- [ ] **Step 3: Implement route, controller, and bounded filters**

  Add `resources :audit_events, only: :index` under admin. Build the relation from `AdminAuditEvent.includes(:user, :auditable).order(created_at: :desc)`, apply only known actions/users and parsed dates, and cap the page to a bounded initial result size without claiming pagination.

- [ ] **Step 4: Build readable activity cards and dashboard link**

  Render actor, action, resource, timestamp, and before/after field pairs. Add an `Activity` link from `/admin` and keep raw JSON hidden from the UI.

- [ ] **Step 5: Run focused tests and commit**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/audit_events_controller_test.rb
  git add app/controllers/admin/audit_events_controller.rb app/views/admin/audit_events config/routes.rb app/views/admin/dashboard/show.html.erb test/controllers/admin/audit_events_controller_test.rb
  git commit -m "feat: add admin audit activity list"
  ```

### Task 5: Add resource history and security regression coverage

**Files:**
- Modify: `app/controllers/admin/wines_controller.rb`
- Modify: `app/controllers/admin/orders_controller.rb`
- Modify: `app/views/admin/wines/edit.html.erb`
- Modify: `app/views/admin/orders/show.html.erb`
- Modify: `app/assets/stylesheets/application.css`
- Test: controller/system tests for resource history

- [ ] **Step 1: Write failing history tests**

  Assert wine edit and order detail show relevant history, guest-order snapshots render, hidden wines remain identifiable, and POST/PATCH/DELETE attempts against audit events are unavailable.

- [ ] **Step 2: Implement scoped history queries and partial**

  Load only the current resource’s events, eager-load actors, render a shared readable history partial, and expose no mutation controls.

- [ ] **Step 3: Add responsive styles and run system tests**

  Ensure history cards stack at 390×844 and sensitive keys never render. Run the focused system test and existing suite.

- [ ] **Step 4: Commit**

  ```bash
  git add app/controllers/admin app/views/admin app/assets/stylesheets/application.css test
  git commit -m "feat: show audit history on admin resources"
  ```

### Task 6: Document and verify the complete feature

**Files:**
- Modify: `docs/mvp-status.md`

- [ ] **Step 1: Document audit scope and exclusions**

  Add immutable admin audit events, activity listing, and resource history to the implemented capabilities; retain exclusions for read auditing, sensitive data, editing/deleting events, retention, notifications, and dashboards.

- [ ] **Step 2: Run all verification gates**

  ```bash
  git diff --check
  bin/ci
  ```

  Expected: setup, style, security audits, Brakeman, Rails tests, seeds, and system tests pass.

- [ ] **Step 3: Verify the security matrix manually**

  ```text
  admin mutation       -> business change plus exactly one event
  audit failure        -> no business change and no event
  customer audit GET  -> 403
  audit POST/PATCH/DELETE -> unavailable
  forged user_id       -> ignored; actor is Current.user
  sensitive snapshot  -> omitted
  ```

- [ ] **Step 4: Commit documentation and inspect status**

  ```bash
  git add docs/mvp-status.md
  git commit -m "docs: record admin audit capability"
  git status --short
  ```

  Expected: clean worktree with only intended audit changes.
