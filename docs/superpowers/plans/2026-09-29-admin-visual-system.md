# Admin Visual System Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Unify the visual language and responsive behavior of the Noble admin dashboard, wine catalog, orders and audit activity screens without changing business behavior or authorization.

**Architecture:** Extract the administrative visual rules into a focused stylesheet and build a small set of shared ERB partials for the admin shell, page header, filters, statuses, feedback and pagination. Apply those primitives incrementally to existing screens, preserving current routes, controller contracts and server-rendered Rails patterns.

**Tech Stack:** Rails 8.1, ERB partials, CSS, Turbo-compatible forms, Minitest integration tests, Capybara system tests.

**Spec:** `docs/superpowers/specs/2026-09-29-admin-visual-system-design.md`

## Global Constraints

- Preserve all existing admin authorization rules and business behavior.
- Keep the storefront visual language separate from the administrative visual language.
- Do not add a frontend framework or new UI dependency.
- Reuse the existing warm palette and derive administrative tokens from it.
- Every screen must have one `h1`, visible focus, accessible labels and descriptive actions.
- The responsive acceptance widths are 390 px, 768 px and desktop.
- Preserve existing search, filters, pagination, CSV export, bulk actions and audit behavior.

## Review Focus

- A filter bar with five controls must remain usable at 390 px without horizontal overflow; cover the orders and audit filter layouts in system tests.
- A long wine name, order reference or audit value must wrap without pushing actions off-screen; cover representative rendered rows.
- Empty and no-results states must be distinguishable and must not render broken pagination; cover wine, order and audit list tests.
- Bulk actions and status actions must retain descriptive accessible names and confirmation behavior; cover admin and customer request tests.
- Flash errors and validation errors must use the same visual treatment without leaking raw exception details; cover invalid stock, invalid transitions and invalid forms.

## File Map

- Create `app/views/admin/_shell.html.erb`: shared admin page container and navigation.
- Create `app/views/admin/_page_header.html.erb`: eyebrow, title, description and action slot.
- Create `app/views/admin/_status_badge.html.erb`: shared semantic status presentation.
- Create `app/views/admin/_empty_state.html.erb`: empty and no-results presentation.
- Create `app/assets/stylesheets/admin.css`: admin tokens, layout primitives, components and responsive rules.
- Modify `app/assets/stylesheets/application.css`: load the focused admin stylesheet and remove superseded duplicate admin rules.
- Modify `app/views/admin/dashboard/show.html.erb`, `wines/index.html.erb`, `wines/edit.html.erb`, `wines/new.html.erb`, `orders/index.html.erb`, `orders/show.html.erb`, `audit_events/index.html.erb`: consume shared primitives.
- Modify `app/views/admin/_audit_history.html.erb`: use shared status, metadata and panel primitives.
- Modify `app/views/admin/wines/_form.html.erb`: align form fields, actions and validation presentation.
- Modify `app/views/admin/orders_controller.rb` only if view-facing display data needs a named presentation value; do not change filtering or pagination behavior.
- Modify `test/controllers/admin/*_controller_test.rb` and `test/system/*`: structural and responsive regressions.
- Modify `docs/mvp-status.md`: record the completed visual-system work.

### Task 1: Create admin visual tokens and layout primitives

**Files:**
- Create: `app/assets/stylesheets/admin.css`
- Modify: `app/assets/stylesheets/application.css`
- Test: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Produces CSS classes `.admin-shell`, `.admin-nav`, `.admin-page-header`, `.admin-panel`, `.admin-status-badge`, `.admin-empty-state`, `.admin-filter-bar`, `.admin-pagination` and the token variables consumed by later tasks.

- [ ] **Step 1: Write failing structural tests**

  Add system tests that visit `/admin` as an admin and assert the page has the shared shell, navigation, one `h1`, visible focus styling, and no horizontal overflow at desktop and 390 px viewport sizes.

- [ ] **Step 2: Run the focused system test to verify it fails**

  Run `RAILS_ENV=test bin/rails test test/system/admin_visual_system_test.rb`.
  Expected: FAIL because the shared admin selectors and stylesheet do not exist yet.

- [ ] **Step 3: Implement `admin.css` and load it from `application.css`**

  Define the administrative tokens from the existing palette, shared spacing/radius/control heights, desktop and mobile breakpoints, and the primitives listed in the Interfaces block. Keep the existing storefront rules unchanged.

- [ ] **Step 4: Run the focused system test and asset checks**

  Run `RAILS_ENV=test bin/rails test test/system/admin_visual_system_test.rb` and `bin/rubocop`.
  Expected: PASS with no horizontal overflow assertion failures and no Ruby style offenses.

- [ ] **Step 5: Commit**

  ```bash
  git add app/assets/stylesheets/admin.css app/assets/stylesheets/application.css test/system/admin_visual_system_test.rb
  git commit -m "style: add shared admin visual primitives"
  ```

### Task 2: Add shared ERB shell, header, status and empty-state partials

**Files:**
- Create: `app/views/admin/_shell.html.erb`
- Create: `app/views/admin/_page_header.html.erb`
- Create: `app/views/admin/_status_badge.html.erb`
- Create: `app/views/admin/_empty_state.html.erb`
- Test: `test/controllers/admin/dashboard_controller_test.rb`

**Interfaces:**
- `_shell` accepts `title`, `eyebrow`, optional `description`, and a block for page content.
- `_page_header` accepts `title`, `eyebrow`, optional `description`, and an optional action block.
- `_status_badge` accepts `label` and `tone` where tone is one of `neutral`, `success`, `warning` or `danger`.
- `_empty_state` accepts `title`, `message`, and an optional action block.

- [ ] **Step 1: Add failing dashboard assertions**

  Assert that `/admin` renders the shared shell, page header, primary navigation links, and semantic metric/status classes while retaining the existing admin-only access test.

- [ ] **Step 2: Implement the partials**

  Keep partial markup semantic and block-based so screens can provide actions without duplicating header structure. Restrict status tones to the declared vocabulary.

- [ ] **Step 3: Migrate the dashboard**

  Replace dashboard-specific wrapper/header markup with `_shell` and `_page_header`; retain the existing metrics, alerts, recent orders and links.

- [ ] **Step 4: Run tests**

  Run `RAILS_ENV=test bin/rails test test/controllers/admin/dashboard_controller_test.rb test/system/admin_visual_system_test.rb`.
  Expected: PASS.

- [ ] **Step 5: Commit**

  ```bash
  git add app/views/admin app/assets/stylesheets/admin.css test/controllers/admin/dashboard_controller_test.rb test/system/admin_visual_system_test.rb
  git commit -m "style: add shared admin shell components"
  ```

### Task 3: Unify wine catalog, filters and forms

**Files:**
- Modify: `app/views/admin/wines/index.html.erb`
- Modify: `app/views/admin/wines/_form.html.erb`
- Modify: `app/views/admin/wines/_stock_form.html.erb`
- Modify: `app/views/admin/wines/new.html.erb`
- Modify: `app/views/admin/wines/edit.html.erb`
- Test: `test/controllers/admin/wines_controller_test.rb`
- Test: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Consumes the shared shell, page header, status badge, empty state and filter primitives from Tasks 1–2.
- Preserves `admin_wines_path`, `bulk_update_admin_wines_path`, stock editing, visibility actions and audit history exactly.

- [ ] **Step 1: Add failing catalog visual assertions**

  Assert one shared page header, a shared filter bar, consistent status badge classes, a distinct bulk-action panel, a no-results empty state, and accessible selection/action names.

- [ ] **Step 2: Migrate the index**

  Apply the shared shell/header/filter/list-row structure. Keep bulk selection and row actions separate in the DOM, preserve all query parameters, and use shared status tones for visibility and stock.

- [ ] **Step 3: Migrate new/edit forms and stock controls**

  Use the shared form panel, field spacing, validation summary, action row and history panel. Preserve stock in the edit form and all existing permitted parameters.

- [ ] **Step 4: Add responsive catalog checks**

  At 390 px assert filters stack, bulk controls become full-width, row actions remain reachable, and long wine metadata wraps without overflow.

- [ ] **Step 5: Run focused tests and commit**

  Run `RAILS_ENV=test bin/rails test test/controllers/admin/wines_controller_test.rb test/system/admin_visual_system_test.rb` and `bin/rubocop`.
  Commit with `git commit -m "style: unify admin wine catalog interface"`.

### Task 4: Unify orders, pagination and activity filters

**Files:**
- Modify: `app/views/admin/orders/index.html.erb`
- Modify: `app/views/admin/orders/show.html.erb`
- Modify: `app/views/admin/audit_events/index.html.erb`
- Modify: `app/views/admin/_audit_history.html.erb`
- Test: `test/controllers/admin/orders_controller_test.rb`
- Test: `test/controllers/admin/audit_events_controller_test.rb`
- Test: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Consumes the shared shell/header/filter/list/status/pagination/empty-state primitives.
- Preserves order date filters, status/search filters, pagination, CSV export and audit filtering parameters.

- [ ] **Step 1: Add failing order/activity visual assertions**

  Assert shared headers, filter bars, result counters, pagination classes, CSV action hierarchy, readable status badges, empty states and history panels.

- [ ] **Step 2: Migrate orders index and detail**

  Use the same list-row metadata order as wines, show status through the shared badge, align export and pagination actions, and place order history in the shared panel without changing transitions.

- [ ] **Step 3: Migrate activity index and history**

  Use the same filter and list language, show actor/action/resource metadata consistently, keep raw JSON hidden, and render no-results state through `_empty_state`.

- [ ] **Step 4: Add responsive and long-content checks**

  Verify date filters, CSV action, order references and audit snapshot values remain usable at 390 px and do not create horizontal overflow.

- [ ] **Step 5: Run focused tests and commit**

  Run `RAILS_ENV=test bin/rails test test/controllers/admin/orders_controller_test.rb test/controllers/admin/audit_events_controller_test.rb test/system/admin_visual_system_test.rb` and `bin/rubocop`.
  Commit with `git commit -m "style: unify admin orders and activity interface"`.

### Task 5: Standardize feedback, accessibility and visual regression coverage

**Files:**
- Modify: `app/views/layouts/application.html.erb` or the current flash partial location discovered during implementation.
- Modify: `app/views/admin/*` only where shared feedback or labels remain inconsistent.
- Modify: `app/assets/stylesheets/admin.css`
- Test: `test/system/admin_visual_system_test.rb`
- Test: relevant admin controller tests

**Interfaces:**
- Consumes all shared primitives created by Tasks 1–4.
- Produces final admin-wide behavior for flash messages, focus, empty states, validation errors and responsive breakpoints.

- [ ] **Step 1: Add failing accessibility and feedback assertions**

  Cover visible flash success/error states, one `h1` per admin screen, descriptive button/link names, keyboard focus, and invalid form/transition feedback.

- [ ] **Step 2: Normalize feedback and semantic markup**

  Apply one flash treatment, one validation treatment, explicit labels, semantic landmarks and accessible names. Do not expose exception messages or raw audit JSON.

- [ ] **Step 3: Verify responsive states**

  Run system checks at 390 px, 768 px and desktop for dashboard, wines, orders and activity; assert no horizontal overflow and that primary actions remain visible.

- [ ] **Step 4: Run the complete verification suite**

  Run `git diff --check` and `bin/ci`.
  Expected: all Rails tests, system tests, style checks, security audits and seed checks pass.

- [ ] **Step 5: Update documentation and commit**

  Add the completed visual-system capability to `docs/mvp-status.md`, then commit with `git commit -m "style: complete admin visual system"`.

## Final Acceptance

- `/admin`, `/admin/wines`, `/admin/orders` and `/admin/audit-events` visibly share shell, navigation, typography, spacing, filters, statuses, panels, feedback and responsive behavior.
- Existing admin authorization, catalog operations, order transitions, CSV export, bulk operations and audit behavior are unchanged.
- The complete `bin/ci` suite passes and the worktree contains only intended changes.
