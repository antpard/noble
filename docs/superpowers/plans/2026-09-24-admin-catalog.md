# Admin Wine Catalog Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a server-rendered `/admin` wine catalog back office protected by the existing Rails authentication system and restricted to users with the `admin` role.

**Architecture:** Add persisted `customer`/`admin` roles to `User`, a separate `AdminAuthorization` concern, and an `Admin::BaseController` that protects the namespace with HTTP 403 for authenticated non-admins. Add `Wine#active` as a reversible publication flag, keep public queries scoped to active wines, and implement admin CRUD plus visibility toggling in `Admin::WinesController`.

**Tech Stack:** Rails 8.1, Active Record/PostgreSQL, ERB, Turbo-compatible Rails forms, existing authentication concern, Minitest request/model tests, Capybara system tests, and the existing Noble CSS.

**Spec:** `docs/superpowers/specs/2026-09-24-admin-catalog-design.md`

## Global Constraints

- The back office must use the existing authentication based on `Current.user`, `Current.session`, `require_authentication`, and `allow_unauthenticated_access`.
- User roles are persisted as exactly `customer` or `admin`; role assignment is not exposed in public registration, account, checkout, or the back office.
- Administrative routes live under `/admin`, use `Admin::WinesController`, and use normal Rails IDs rather than public wine slugs.
- `wines.active` is a non-null boolean defaulting to `true`; inactive wines remain stored and are never physically deleted in this phase.
- Public catalog and related-wine queries must exclude inactive wines while historical order data remains intact.
- The wine form manages `name`, `producer`, `slug`, `wine_type`, `region`, `country`, `vintage`, `price_cents`, `stock`, `tasting_notes`, `pairing`, and `visual_tone`.
- The normal wine form must not accept `active`; visibility changes only through the dedicated `toggle_visibility` action.
- No React, SPA, external admin gem, image upload, import/export, order management, audit log, or granular permission system may be introduced.
- Preserve guest checkout, existing authentication, the warm Noble visual language, and unrelated worktree changes.
- Final acceptance requires `bin/ci` to pass when PostgreSQL is available.

## Review Focus

- Anonymous access to every `/admin` action must redirect to the login, while authenticated non-admin access must return 403; cover in `test/controllers/admin/base_controller_test.rb` and `test/controllers/admin/wines_controller_test.rb`.
- A submitted `active` or `role` parameter must not bypass the dedicated visibility action or change authorization; cover in `test/controllers/admin/wines_controller_test.rb`.
- Hiding a wine must remove it from public listing, detail, and related recommendations without deleting its row or breaking an existing order item; cover in `test/controllers/storefront_controller_test.rb`, `test/controllers/wines_controller_test.rb`, and `test/models/wine_test.rb`.
- Invalid admin input must return 422 and preserve submitted values, including a duplicate slug and invalid stock/price; cover in `test/controllers/admin/wines_controller_test.rb`.
- The admin list and form must remain usable at 390x844 with no horizontal overflow and accessible labels/status controls; cover in `test/system/admin_wines_test.rb`.

### Task 1: Add persisted roles and wine publication state

**Files:**
- Create: `db/migrate/TIMESTAMP_add_role_to_users_and_active_to_wines.rb`
- Modify: `app/models/user.rb`
- Modify: `app/models/wine.rb`
- Modify: `test/fixtures/users.yml`
- Modify: `test/fixtures/wines.yml`
- Test: `test/models/user_test.rb`
- Test: `test/models/wine_test.rb`

**Interfaces:**
- Produces `User::ROLES`, `User#admin?`, `Wine.published`, `Wine.active`, `Wine.inactive`, and a non-null `Wine#active` attribute.
- `User` accepts only `customer` and `admin`; existing users default to `customer`.

- [ ] **Step 1: Write failing model tests for role and publication state**

  Add tests with these assertions:

  ```ruby
  test "users default to customer and only admins satisfy admin?" do
    user = User.new(name: "New user", email_address: "new@example.com", password: "password")

    assert_equal "customer", user.role
    assert_not user.admin?
    user.role = "admin"
    assert user.admin?
  end

  test "user rejects unknown roles" do
    user = users(:one)
    user.role = "owner"

    assert_not user.valid?
    assert_includes user.errors[:role], "is not included in the list"
  end
  ```

  In `test/models/wine_test.rb`, assert that `wines(:rioja).active?` is true, an inactive fixture appears in `Wine.inactive`, and `Wine.published` excludes it while `Wine.unscoped` still finds it.

- [ ] **Step 2: Run the focused model tests and verify they fail**

  Run:

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/models/user_test.rb test/models/wine_test.rb
  ```

  Expected: FAIL because `users.role`, `wines.active`, `User#admin?`, and the publication scopes do not exist.

- [ ] **Step 3: Add the reversible migration and model contracts**

  Create a timestamped migration with the equivalent of:

  ```ruby
  class AddRoleToUsersAndActiveToWines < ActiveRecord::Migration[8.1]
    def change
      add_column :users, :role, :string, null: false, default: "customer"
      add_column :wines, :active, :boolean, null: false, default: true
    end
  end
  ```

  In `User`, define `ROLES = %w[customer admin].freeze`, validate inclusion in `ROLES`, and add `def admin? = role == "admin"`. In `Wine`, add `scope :published, -> { where(active: true) }`, `scope :active, -> { published }`, and `scope :inactive, -> { where(active: false) }`; make `available` start from `published` while preserving its stock and ordering behavior.

- [ ] **Step 4: Add fixture coverage and run the focused tests**

  Set `role: customer` explicitly on the existing users fixture, add an admin fixture, and add an inactive wine fixture or mark a dedicated fixture `active: false`. Run the focused command again.

  Expected: PASS, with the migration applied to the test database and no changes to existing wine validation behavior.

- [ ] **Step 5: Commit the data-model change**

  ```bash
  git add db/migrate app/models/user.rb app/models/wine.rb test/fixtures/users.yml test/fixtures/wines.yml test/models/user_test.rb test/models/wine_test.rb
  git commit -m "feat: add admin roles and wine publication state"
  ```

### Task 2: Implement namespace authorization

**Files:**
- Create: `app/controllers/concerns/admin_authorization.rb`
- Create: `app/controllers/admin/base_controller.rb`
- Create: `app/controllers/admin/wines_controller.rb` (minimal `index` response, completed in Task 4)
- Modify: `config/routes.rb`
- Create: `test/controllers/admin/base_controller_test.rb`

**Interfaces:**
- `Admin::BaseController < ApplicationController` exposes a protected `require_admin` before action.
- Anonymous requests continue through the existing `require_authentication` redirect; authenticated non-admin requests receive `head :forbidden`.

- [ ] **Step 1: Write failing authorization tests**

  Create a minimal test-only controller under the admin base namespace or exercise `Admin::BaseController` through the first admin route stub. Pin these cases:

  ```ruby
  test "anonymous users are sent to sign in" do
    get admin_wines_path

    assert_redirected_to new_session_path
  end

  test "customers receive forbidden" do
    sign_in_as(users(:one))

    get admin_wines_path

    assert_response :forbidden
  end

  test "admins are allowed through" do
    sign_in_as(users(:admin))

    get admin_wines_path

    assert_response :success
  end
  ```

  The route and minimal controller response needed by the final assertion belong to this task; the real wine listing implementation belongs to Task 4.

- [ ] **Step 2: Run the authorization tests and verify they fail**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/base_controller_test.rb
  ```

  Expected: FAIL because the admin namespace, routes, and authorization concern do not exist.

- [ ] **Step 3: Implement the authorization boundary and minimal route**

  Implement the concern with the following behavior:

  ```ruby
  module AdminAuthorization
    extend ActiveSupport::Concern

    included do
      before_action :require_admin
    end

    private

    def require_admin
      return if Current.user&.admin?

      head :forbidden
    end
  end
  ```

  Have `Admin::BaseController` inherit from `ApplicationController` and include `AdminAuthorization`. Add `namespace :admin do; resources :wines, only: :index; end` and create `Admin::WinesController < Admin::BaseController` with `def index; head :ok; end`. Do not skip the application-level authentication callback. Task 4 will replace the minimal response and expand the routes without changing the authorization boundary.

- [ ] **Step 4: Run the focused authorization tests and verify they pass**

  Run the command from Step 2. Expected: PASS for anonymous redirect, customer 403, and admin access.

- [ ] **Step 5: Commit the authorization boundary**

  ```bash
  git add app/controllers/concerns/admin_authorization.rb app/controllers/admin/base_controller.rb config/routes.rb test/controllers/admin/base_controller_test.rb
  git commit -m "feat: protect admin namespace by role"
  ```

### Task 3: Scope all public catalog queries to published wines

**Files:**
- Modify: `app/models/wine.rb`
- Modify: `app/controllers/storefront_controller.rb`
- Modify: `app/controllers/wines_controller.rb`
- Test: `test/controllers/storefront_controller_test.rb`
- Test: `test/controllers/wines_controller_test.rb`
- Test: `test/models/wine_test.rb`

**Interfaces:**
- Public listing uses `Wine.filter` with `published` as its base relation for both `availability=available` and `availability=all`.
- Public detail resolves with `Wine.published.find_by(slug: params[:id])`.
- `Wine#related` uses `available`, which already excludes inactive wines.

- [ ] **Step 1: Add failing public visibility tests**

  Mark a fixture inactive and add tests that assert:

  ```ruby
  test "public catalog excludes hidden wines even when showing all stock states" do
    wines(:out_of_stock).update!(active: false)

    get wines_path, params: { availability: "all" }

    assert_response :success
    assert_select "[data-wine-card]", count: 1
    assert_select "[data-wine-card]", /Crianza de la Tierra/
    assert_select "[data-wine-card]", /Nocturne Orange/, count: 0
  end

  test "hidden wine detail is not public" do
    wines(:rioja).update!(active: false)

    get wine_path(wines(:rioja))

    assert_response :not_found
  end
  ```

  Add a related-wine assertion showing an inactive related record is excluded.

- [ ] **Step 2: Run the public visibility tests and verify they fail**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/storefront_controller_test.rb test/controllers/wines_controller_test.rb test/models/wine_test.rb
  ```

  Expected: FAIL because current public `all` queries and slug lookup can expose inactive records.

- [ ] **Step 3: Implement the published query boundary**

  Update `Wine.filter` so both branches start from `published`, with the availability choice only controlling stock filtering:

  ```ruby
  relation = availability == "all" ? published : available
  ```

  Update the storefront region scope to use `Wine.published` or `Wine.available`, and update `WinesController#show` to find only published records. Keep stock availability and SEO behavior unchanged for active wines.

- [ ] **Step 4: Run public and regression tests**

  Run the command from Step 2 plus:

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/cart_controller_test.rb test/controllers/checkout_controller_test.rb
  ```

  Expected: PASS; an inactive wine remains queryable through `Wine.unscoped.find` for administrative and historical data but is unavailable to the public cart flow.

- [ ] **Step 5: Commit the public query boundary**

  ```bash
  git add app/models/wine.rb app/controllers/storefront_controller.rb app/controllers/wines_controller.rb test/controllers/storefront_controller_test.rb test/controllers/wines_controller_test.rb test/models/wine_test.rb
  git commit -m "fix: hide inactive wines from storefront"
  ```

### Task 4: Implement admin wine CRUD and visibility actions

**Files:**
- Create: `app/controllers/admin/wines_controller.rb`
- Modify: `config/routes.rb`
- Test: `test/controllers/admin/wines_controller_test.rb`

**Interfaces:**
- Routes expose `admin_wines_path`, `new_admin_wine_path`, `admin_wine_path(id)`, `edit_admin_wine_path(id)`, and `toggle_visibility_admin_wine_path(id)`.
- `Admin::WinesController#index` accepts `q` and `status` (`active`, `inactive`, or `all`) and defaults to active plus inactive visibility in the UI only when requested.
- `create` and `update` permit exactly the twelve wine content fields listed in the spec; `toggle_visibility` changes only `active`.

- [ ] **Step 1: Write failing request tests for routes, CRUD, filters, and parameter boundaries**

  Add tests covering:

  ```ruby
  test "admin lists active and hidden wines with search and status filters" do
    sign_in_as(users(:admin))
    wines(:out_of_stock).update!(active: false)

    get admin_wines_path, params: { q: "Crianza", status: "active" }

    assert_response :success
    assert_select "[data-admin-wine-row]", count: 1
    assert_select "[data-admin-wine-row]", /Crianza de la Tierra/
  end

  test "admin can create a wine" do
    sign_in_as(users(:admin))

    assert_difference "Wine.count", 1 do
      post admin_wines_path, params: { wine: valid_wine_params }
    end

    assert_redirected_to admin_wines_path
    assert_equal true, Wine.find_by!(slug: "new-admin-wine").active
  end

  test "invalid create renders 422 and preserves input" do
    sign_in_as(users(:admin))

    post admin_wines_path, params: { wine: valid_wine_params.merge(price_cents: 0) }

    assert_response :unprocessable_entity
    assert_select "input[name='wine[slug]'][value='new-admin-wine']"
  end

  test "active and role parameters cannot bypass their boundaries" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch admin_wine_path(wine), params: { wine: valid_wine_params.merge(active: false, role: "admin") }

    assert_equal true, wine.reload.active
    assert_nil wine.attributes["role"]
  end

  test "admin toggles visibility without deleting the wine" do
    sign_in_as(users(:admin))
    wine = wines(:rioja)

    patch toggle_visibility_admin_wine_path(wine)

    assert_redirected_to admin_wines_path
    assert_not wine.reload.active
    assert Wine.exists?(wine.id)
  end
  ```

  Define a private `valid_wine_params` helper in the test with concrete values for every required field. Add explicit tests for a non-admin receiving 403 on `GET`, `POST`, `PATCH`, and `toggle_visibility`, and for an unknown ID returning 404.

- [ ] **Step 2: Run the admin request tests and verify they fail**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/admin/wines_controller_test.rb
  ```

  Expected: FAIL because the admin routes and controller actions do not exist.

- [ ] **Step 3: Add namespace routes and the controller**

  Add:

  ```ruby
  namespace :admin do
    resources :wines, except: :destroy do
      member do
        patch :toggle_visibility
      end
    end
  end
  ```

  Implement `Admin::WinesController < Admin::BaseController` with `index`, `new`, `create`, `edit`, `update`, and `toggle_visibility`. Use `Wine.order(:name)` as the admin base relation; for `status`, apply `Wine.active`, `Wine.inactive`, or no active filter; for `q`, apply `Wine.search`. Use `params.expect(wine: [...])` or the repository’s Rails 8 strong-parameter convention, excluding `active`, `role`, timestamps, and IDs. Render invalid `new`/`edit` with `status: :unprocessable_entity`; redirect successful mutations to `admin_wines_path` with a notice.

  Implement `toggle_visibility` by loading `Wine.find(params[:id])`, calling `update!(active: !wine.active)`, and redirecting with a state-specific notice. Do not call `destroy` anywhere in this controller.

- [ ] **Step 4: Run the admin request tests and verify they pass**

  Run the command from Step 2. Expected: PASS for all auth, CRUD, filter, validation, parameter, visibility, and 404 cases.

- [ ] **Step 5: Commit the admin controller layer**

  ```bash
  git add app/controllers/admin/wines_controller.rb config/routes.rb test/controllers/admin/wines_controller_test.rb
  git commit -m "feat: add admin wine catalog actions"
  ```

### Task 5: Build accessible responsive admin views

**Files:**
- Create: `app/views/admin/wines/index.html.erb`
- Create: `app/views/admin/wines/new.html.erb`
- Create: `app/views/admin/wines/edit.html.erb`
- Create: `app/views/admin/wines/_form.html.erb`
- Modify: `app/views/shared/_site_header.html.erb`
- Modify: `app/assets/stylesheets/application.css`
- Create: `test/system/admin_wines_test.rb`

**Interfaces:**
- The index exposes `[data-admin-wines]`, `[data-admin-wine-row]`, status labels, filter controls, and non-GET visibility forms.
- New and edit render the same `_form` partial with an explicit `wine` local.
- Admin users see a link to `admin_wines_path`; customer and anonymous storefront navigation does not expose admin controls.

- [ ] **Step 1: Write failing system tests for the main admin workflow and mobile layout**

  Add a system test that signs in as the admin fixture through the existing UI helper or direct session setup, then asserts:

  ```ruby
  test "admin can create and hide a wine on mobile without overflow" do
    page.driver.browser.manage.window.resize_to(390, 844)
    sign_in_as_via_ui(users(:admin))
    visit admin_wines_path

    assert_selector "h1", text: "Wine catalog"
    click_link "Add wine"
    fill_in "Name", with: "Admin Reserve"
    fill_in "Producer", with: "Noble Cellars"
    fill_in "Slug", with: "admin-reserve"
    select "Red", from: "Wine type"
    fill_in "Region", with: "Rioja"
    fill_in "Country", with: "Spain"
    fill_in "Vintage", with: "2022"
    fill_in "Price cents", with: "2500"
    fill_in "Stock", with: "4"
    fill_in "Tasting notes", with: "Plum and cedar."
    fill_in "Pairing", with: "Lentils."
    fill_in "Visual tone", with: "clay"
    click_button "Create wine"

    assert_text "Admin Reserve"
    within "[data-admin-wine-row]", text: "Admin Reserve" do
      click_button "Hide"
    end
    assert_text "Hidden"
    assert_equal true, page.evaluate_script("document.documentElement.scrollWidth <= window.innerWidth")
  end
  ```

  Also test that a customer signing in does not see an admin link, and that all form fields have labels plus an alert region for errors.

- [ ] **Step 2: Run the system test and verify it fails**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/system/admin_wines_test.rb
  ```

  Expected: FAIL because the admin templates and controls do not exist.

- [ ] **Step 3: Implement the index, form, and layout integration**

  Build a semantic index with a filter form using GET, a responsive table/list, visible status text, `link_to` edit actions, and `button_to` PATCH visibility actions. Use `form_with model: [:admin, wine]` in `_form`, explicit labels for all twelve fields, `number_field` for vintage/price/stock, `select` for `wine_type`, and a `role="alert"` error block. Keep `active` out of the form.

  Add `New wine`/`Back to catalog` links and a compact admin link in the authenticated header only when `Current.user.admin?`. Ensure the admin link is not rendered for customers.

  Add focused CSS under admin-specific selectors. At max-width 480px, allow list rows to stack, make action buttons full width, keep controls readable, and preserve `document.documentElement.scrollWidth <= window.innerWidth` at 390px. Do not alter unrelated storefront styles.

- [ ] **Step 4: Run the system tests and verify they pass**

  Run the command from Step 2 plus the existing mobile suite:

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/system/admin_wines_test.rb test/system/wine_purchase_test.rb
  ```

  Expected: PASS with no regressions to public navigation or checkout.

- [ ] **Step 5: Commit the admin UI**

  ```bash
  git add app/views/admin app/views/shared/_site_header.html.erb app/assets/stylesheets/application.css test/system/admin_wines_test.rb
  git commit -m "feat: add responsive admin wine catalog UI"
  ```

### Task 6: Add safe development admin setup and update product documentation

**Files:**
- Create: `lib/tasks/admin.rake`
- Modify: `test/fixtures/users.yml`
- Modify: `docs/mvp-status.md`
- Test: `test/models/user_test.rb`

**Interfaces:**
- Development data has one explicitly named admin fixture/user for local verification.
- Production seed execution does not promote an arbitrary existing user or create a known-password admin account.

- [ ] **Step 1: Add a failing role safety test**

  Pin that the admin role is explicit and that a normal user remains `customer`; do not add a test that creates credentials or promotes arbitrary users.

- [ ] **Step 2: Implement an explicit promotion task**

  Add `role: customer` to normal fixture data and `role: admin` only to the dedicated admin fixture. Create `lib/tasks/admin.rake` with a task that requires an existing email argument and changes only that existing user:

  ```ruby
  namespace :admin do
    desc "Promote an existing Noble user to admin"
    task :promote, [:email] => :environment do |_task, args|
      email = args.fetch(:email)
      user = User.find_by!(email_address: email)
      user.update!(role: "admin")
      puts "Promoted #{user.email_address} to admin"
    end
  end
  ```

  The task must not create users, set passwords, print credentials, or run implicitly from `db:seed`.

- [ ] **Step 3: Update MVP documentation**

  Update `docs/mvp-status.md`: remove the now-stale “accounts/authentication/back office out of scope” statements that conflict with the implemented state, add the admin catalog capabilities, retain the exclusions for user management, order management, imports/exports, physical deletion, and production deployment, and document the local verification flow.

- [ ] **Step 4: Run seed and documentation checks**

  Run:

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails db:seed
  bin/rails admin:promote[existing@example.com]
  git diff --check
  ```

  Expected: seed remains idempotent, the promotion task requires an existing user, no credentials are printed, and documentation has no contradictory scope statement. Do not run the promotion command against production without an explicitly selected user.

- [ ] **Step 5: Commit setup and documentation**

  ```bash
  git add lib/tasks/admin.rake test/fixtures/users.yml docs/mvp-status.md test/models/user_test.rb
  git commit -m "docs: record admin catalog workflow"
  ```

### Task 7: Run the complete verification gate

**Files:**
- Modify only files required by verification failures; do not include unrelated worktree changes.
- Test: all existing and new Rails/model/controller/system test files.

**Interfaces:**
- The branch must leave the public guest purchase flow intact and provide a fully protected admin catalog.

- [ ] **Step 1: Inspect the final worktree and migration state**

  ```bash
  git status --short
  git diff --check
  bin/rails db:migrate:status
  bin/rails routes | rg 'admin|session|account|wines'
  ```

  Expected: only intended admin-catalog changes are present, all migrations are up, and every admin route is namespaced under `/admin`.

- [ ] **Step 2: Run focused tests**

  ```bash
  RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/models/user_test.rb test/models/wine_test.rb test/controllers/admin/base_controller_test.rb test/controllers/admin/wines_controller_test.rb test/controllers/storefront_controller_test.rb test/controllers/wines_controller_test.rb test/system/admin_wines_test.rb
  ```

  Expected: PASS with zero failures and zero errors.

- [ ] **Step 3: Run the repository CI gate**

  ```bash
  bin/ci
  ```

  Expected: all Rails tests/system tests, RuboCop, Bundler Audit, Importmap Audit, Brakeman, and seed checks pass.

- [ ] **Step 4: Manually verify the security matrix**

  Exercise these exact cases in development:

  ```text
  anonymous GET /admin/wines       -> redirect to /session/new
  customer  GET /admin/wines       -> 403
  customer  PATCH /admin/wines/:id -> 403 and unchanged wine
  admin     GET /admin/wines       -> 200
  admin     PATCH toggle route     -> 302 and active flips once
  public    GET /wines             -> inactive wine absent
  public    GET /wines/:slug       -> 404 for inactive wine
  ```

- [ ] **Step 5: Review the final diff and commit any verification-only fixes**

  ```bash
  git diff main...HEAD --stat
  git diff main...HEAD --check
  git status --short
  ```

  If verification requires a correction, add a focused test first, implement the smallest fix, rerun the affected test, then commit it with a message describing the verified behavior. Do not claim completion until `bin/ci` has passed in an environment with PostgreSQL available.
