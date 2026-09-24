# Admin Operations Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Extend the existing admin wine back office with safe stock operations and order management while preserving guest checkout and historical order data.

**Architecture:** Keep operations inside the existing `Admin::BaseController` namespace. Add domain methods/scopes for stock and order transitions, dedicated admin endpoints for stock and status mutations, and server-rendered order list/detail views sharing the established admin visual language.

**Tech Stack:** Rails 8.1, Active Record/PostgreSQL, ERB, existing admin authorization, Minitest, Capybara system tests, and existing Noble CSS.

**Spec:** `docs/superpowers/specs/2026-09-24-admin-operations-design.md`

## Global Constraints

- All stock and order operations must reuse `Admin::BaseController` and deny anonymous/customers.
- Stock changes accept only `stock`, require an integer greater than or equal to zero, and use a dedicated action rather than the general wine form.
- `Wine::LOW_STOCK_THRESHOLD` is exactly `3`; low stock means 1 through 3, and out of stock means 0.
- Checkout must retain `Wine.lock` and its current transactional stock decrement behavior.
- Order transitions are exactly `received → preparing → shipped`; current, backward, skipped, and unknown transitions are invalid.
- Order snapshots, prices, lines, and historical data are read-only from this back office.
- No order deletion, payment, shipping integration, refund, notification, audit log, or dashboard is part of this phase.
- Administrative URLs use explicit internal IDs; public wine URLs continue using slugs.
- Preserve the existing guest checkout, warm Noble visual language, and unrelated worktree changes.
- Final acceptance requires `bin/ci` to pass.

## Review Focus

- Concurrent or stale stock updates must not permit negative stock or overwrite a newer value; cover with locked model/controller tests in `test/models/wine_test.rb` and `test/controllers/admin/wines_controller_test.rb`.
- Invalid order transitions must leave the order unchanged and return 422; cover in `test/models/order_test.rb` and `test/controllers/admin/orders_controller_test.rb`.
- Extra stock/status parameters must be ignored or rejected and must never mutate unrelated attributes; cover in both admin controller test files.
- Hidden or out-of-stock wines must remain distinguishable in admin filters while public checkout behavior remains unchanged; cover in admin and checkout tests.
- Orders with missing optional users and historical wine snapshots must render completely; cover in `test/controllers/admin/orders_controller_test.rb`.

### Task 1: Add stock domain operations and order transition rules

**Files:**
- Modify: `app/models/wine.rb`
- Modify: `app/models/order.rb`
- Test: `test/models/wine_test.rb`
- Test: `test/models/order_test.rb`

**Interfaces:**
- `Wine::LOW_STOCK_THRESHOLD`, `Wine.in_stock`, `Wine.low_stock`, `Wine.out_of_stock`, `Wine#low_stock?`, `Wine#out_of_stock?`, and `Wine#adjust_stock!`.
- `Order#advance_to!(target_status)` validates only the next status and returns the updated order.

- [ ] **Step 1: Write failing model tests**

  Add tests for stock classification, rejection of negative/non-integer values, and order transitions:

  ```ruby
  test "classifies low and out of stock wines" do
    assert wines(:rioja).low_stock?
    assert wines(:out_of_stock).out_of_stock?
    assert_includes Wine.low_stock, wines(:rioja)
    assert_includes Wine.out_of_stock, wines(:out_of_stock)
  end

  test "advance_to only permits the next order status" do
    order = orders(:received)

    assert_same order, order.advance_to!("preparing")
    assert_equal "preparing", order.reload.status
    assert_raises(ArgumentError) { order.advance_to!("shipped") }
    assert_equal "preparing", order.reload.status
  end
  ```

  Add tests that `adjust_stock!(-1)` and `adjust_stock!("2.5")` raise `ArgumentError` and leave stock unchanged.

- [ ] **Step 2: Run focused model tests and verify RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/models/wine_test.rb test/models/order_test.rb
  ```

  Expected: FAIL because the scopes, methods, and transition operation do not exist.

- [ ] **Step 3: Implement the minimal domain contracts**

  Add stock scopes from `published` while preserving admin visibility filtering separately. Implement `adjust_stock!` with `Wine.transaction`, `lock!`, integer validation, non-negative validation, and `update!`. Implement `advance_to!` by comparing `STATUSES.index(target_status)` to the current index plus one, raising `ArgumentError` before updating when invalid.

- [ ] **Step 4: Run focused and full Rails tests**

  Run the focused command, then `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test`. Expected: all pass with existing checkout behavior unchanged.

- [ ] **Step 5: Commit**

  ```bash
  git add app/models/wine.rb app/models/order.rb test/models/wine_test.rb test/models/order_test.rb
  git commit -m "feat: add stock and order operation rules"
  ```

### Task 2: Add administrative stock endpoint and filters

**Files:**
- Modify: `app/controllers/admin/wines_controller.rb`
- Modify: `config/routes.rb`
- Create/modify: `app/views/admin/wines/_stock_form.html.erb`
- Test: `test/controllers/admin/wines_controller_test.rb`

**Interfaces:**
- `PATCH /admin/wines/:id/stock` named `update_stock_admin_wine_path(id)` accepts only `stock`.
- The index accepts `stock_status` values `all`, `in_stock`, `low_stock`, `out_of_stock`.

- [ ] **Step 1: Write failing controller tests**

  Test admin stock update, negative/decimal rejection with 422, parameter isolation, 404, and customer 403. Test each stock filter returns only matching rows and still includes hidden wines when their stock matches.

- [ ] **Step 2: Run the controller tests and verify RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/wines_controller_test.rb
  ```

  Expected: FAIL because the stock route/action/filter does not exist.

- [ ] **Step 3: Implement route, action, and filter**

  Add a member `patch :stock` route. In `Admin::WinesController`, apply the four valid stock scopes after the existing status/search filters. Add `update_stock` with `Wine.find(params[:id]).adjust_stock!(stock_params[:stock])`; rescue `ArgumentError` and render the index with 422 plus an error, without accepting any other wine attributes.

- [ ] **Step 4: Add stock controls to the index and verify**

  Render current stock, `Low stock`/`Out of stock` labels, and `_stock_form` with a labelled numeric input and submit button. Run focused controller tests and the existing checkout/cart tests.

- [ ] **Step 5: Commit**

  ```bash
  git add app/controllers/admin/wines_controller.rb config/routes.rb app/views/admin/wines test/controllers/admin/wines_controller_test.rb
  git commit -m "feat: add admin stock management"
  ```

### Task 3: Implement admin order listing and detail

**Files:**
- Create: `app/controllers/admin/orders_controller.rb`
- Modify: `config/routes.rb`
- Create: `app/views/admin/orders/index.html.erb`
- Create: `app/views/admin/orders/show.html.erb`
- Test: `test/controllers/admin/orders_controller_test.rb`

**Interfaces:**
- `admin_orders_path`, `admin_order_path(id)`, and `update_status_admin_order_path(id)`.
- `index` exposes `@orders`, `@selected_status`, and `@query`; `show` exposes `@order` with eager-loaded items and optional user.

- [ ] **Step 1: Write failing request tests**

  Cover admin list/search/status filter, detail rendering of snapshots and guest orders, customer/anonymous denial, and missing ID 404. Assert that no order mutation occurs through GET requests.

- [ ] **Step 2: Run tests and verify RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/orders_controller_test.rb
  ```

  Expected: FAIL because the controller, routes, templates, and fixtures do not exist.

- [ ] **Step 3: Add controller and routes**

  Add `namespace :admin` order resources with only `index`, `show`, and member `patch :update_status`. Search with a sanitized pattern across reference/email/name, filter only valid `Order::STATUSES`, eager-load items/user, and use `Order.find(params[:id])`.

- [ ] **Step 4: Build list/detail templates**

  Render reference, created date, customer, email, subtotal, status, and links. Detail must render each snapshot item even when its wine is hidden, and show only the next valid status action.

- [ ] **Step 5: Run tests and commit**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/orders_controller_test.rb
  git add app/controllers/admin/orders_controller.rb config/routes.rb app/views/admin/orders test/controllers/admin/orders_controller_test.rb
  git commit -m "feat: add admin order listing and detail"
  ```

### Task 4: Add safe order status transitions

**Files:**
- Modify: `app/controllers/admin/orders_controller.rb`
- Modify: `app/views/admin/orders/show.html.erb`
- Test: `test/controllers/admin/orders_controller_test.rb`

**Interfaces:**
- `PATCH update_status_admin_order_path(order.id)` accepts only `status` and calls `Order#advance_to!`.

- [ ] **Step 1: Write failing transition endpoint tests**

  Assert `received → preparing` redirects and persists, `received → shipped` returns 422 unchanged, shipped cannot advance, and extra params do not modify order fields.

- [ ] **Step 2: Run RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/orders_controller_test.rb
  ```

  Expected: FAIL because the endpoint is not implemented.

- [ ] **Step 3: Implement the action**

  Load by ID, call `advance_to!(status_params[:status])`, redirect on success, and rescue `ArgumentError` to add a base error and render `show` with 422. Permit only `status`.

- [ ] **Step 4: Render the next transition control and verify**

  Use `Order::STATUSES` to show only the next action; run focused order tests and the full Rails suite.

- [ ] **Step 5: Commit**

  ```bash
  git add app/controllers/admin/orders_controller.rb app/views/admin/orders/show.html.erb test/controllers/admin/orders_controller_test.rb
  git commit -m "feat: add guarded admin order transitions"
  ```

### Task 5: Complete responsive operations UI and navigation

**Files:**
- Modify: `app/views/admin/wines/index.html.erb`
- Modify: `app/views/admin/orders/index.html.erb`
- Modify: `app/views/admin/orders/show.html.erb`
- Modify: `app/assets/stylesheets/application.css`
- Test: `test/system/admin_operations_test.rb`

**Interfaces:**
- Admin navigation links between wine catalog and orders.
- Stock controls and order cards expose accessible labels, status text, and action buttons.

- [ ] **Step 1: Write failing system tests**

  Cover a 390×844 admin view of stock filters, stock update control, order list/detail, and absence of horizontal overflow. Cover that a customer sees no admin operations links.

- [ ] **Step 2: Run RED**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test:system test/system/admin_operations_test.rb
  ```

  Expected: FAIL because the operations navigation and responsive controls do not exist.

- [ ] **Step 3: Implement navigation and responsive styles**

  Add `Orders` and `Wine catalog` links to the admin area, stack rows/cards below 700px, keep forms full-width on mobile, and retain explicit labels and `role="alert"` errors.

- [ ] **Step 4: Run system and full test suites**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test:system test/system/admin_operations_test.rb
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test
  ```

- [ ] **Step 5: Commit**

  ```bash
  git add app/views/admin app/assets/stylesheets/application.css test/system/admin_operations_test.rb
  git commit -m "feat: add responsive admin operations UI"
  ```

### Task 6: Update documentation and run the complete verification gate

**Files:**
- Modify: `docs/mvp-status.md`
- Test: all existing and new tests

- [ ] **Step 1: Update MVP documentation**

  Document stock filters/adjustments and order list/detail/status transitions. Keep payments, shipping integrations, refunds, notifications, audit logs, and dashboards explicitly out of scope.

- [ ] **Step 2: Run repository checks**

  ```bash
  git diff --check
  bin/ci
  ```

  Expected: setup, RuboCop, Bundler Audit, Importmap Audit, Brakeman, Rails tests, seed checks, and system tests all pass.

- [ ] **Step 3: Verify the security and consistency matrix manually**

  ```text
  anonymous/customer admin routes -> redirect/403
  admin negative stock            -> 422, unchanged stock
  admin valid stock update        -> persisted value
  received -> preparing           -> 302 and persisted
  received -> shipped             -> 422 and unchanged
  hidden order wine snapshot      -> rendered
  public checkout                 -> existing stock lock behavior
  ```

- [ ] **Step 4: Review diff and commit documentation**

  ```bash
  git add docs/mvp-status.md
  git commit -m "docs: record admin operations scope"
  git status --short
  ```

  Expected: clean worktree with only intended changes.
