# Admin daisyUI UX Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Reorganize `/admin` as one daisyUI-based administrative experience with consistent navigation and less repeated content.

**Architecture:** Give admin routes a dedicated Rails layout that loads the existing compiled Tailwind/daisyUI asset and excludes storefront presentation CSS. Keep a shared daisyUI navigation and page-header pattern, then simplify the dashboard, wine catalog/forms, order screens, and activity feed without changing business operations or server-side authorization.

**Tech Stack:** Rails 8.1, ERB, Turbo, Stimulus, Tailwind CSS 4 via `tailwindcss-rails`, Propshaft, daisyUI 5, Minitest, Capybara, RuboCop.

**Spec:** `docs/superpowers/specs/2026-10-06-admin-daisyui-ux-redesign.md`

## Global Constraints

- Toda la presentación de `/admin` debe usar exclusivamente componentes visuales de daisyUI.
- Las utilidades Tailwind se reservan para distribución, espaciado y adaptación responsive.
- El admin usa el tema daisyUI incorporado `autumn`.
- Los filtros de fecha usan el calendario Cally estilizado por daisyUI, con selección directa de mes/año y el mismo contrato ISO de Rails.
- No se crean clases CSS visuales específicas del admin.
- El storefront mantiene su presentación actual.
- Se conservan rutas, filtros, operaciones, autorización server-side y mensajes existentes.
- Los eventos y snapshots completos de auditoría permanecen disponibles en Activity.
- Se mantienen los hooks `data-admin-*` que utilizan pruebas o comportamiento.

## Review Focus

- Fuga de CSS del storefront en el layout admin: la prueba del shell comprueba tema, fondo y ausencia de cabecera/pie públicos (Task 1).
- Usuarios anónimos o no administradores siguen rechazados en las rutas admin: conservar y ejecutar pruebas de autorización existentes (Task 1).
- Listas vacías y listados con filtros activos no muestran estados, contadores ni acciones duplicados: cubrir dashboard, vinos, pedidos y Activity en sus pruebas de vista/controlador (Tasks 2–4).
- Cambios antes/después siguen visibles para sujetos eliminados o existentes en Activity: probar snapshots y fallback de recurso eliminado (Task 4).
- Nombres largos y campos de fecha/búsqueda no desbordan a 390 px: system tests para las listas y formularios afectados (Task 5).

---

### Task 1: Admin layout and shared navigation

**Files:**
- Create: `app/views/layouts/admin.html.erb`
- Create: `app/views/admin/_navigation.html.erb`
- Modify: `app/controllers/admin/base_controller.rb`
- Modify: `app/views/admin/_page_header.html.erb`
- Modify: `app/views/admin/dashboard/show.html.erb`
- Modify: `app/views/admin/wines/index.html.erb`
- Modify: `app/views/admin/wines/new.html.erb`
- Modify: `app/views/admin/wines/edit.html.erb`
- Modify: `app/views/admin/orders/index.html.erb`
- Modify: `app/views/admin/orders/show.html.erb`
- Modify: `app/views/admin/audit_events/index.html.erb`
- Delete: `app/views/admin/_shell.html.erb`
- Test: `test/system/admin_visual_system_test.rb`
- Test: existing admin authorization controller tests

**Interfaces:**
- Consumes: existing compiled asset `app/assets/builds/tailwind.css`, admin routes, `AdminAuthorization`, and the shared page-header partial.
- Produces: `Admin::BaseController` renders with `layouts/admin`; the layout sets `data-theme="autumn"`, renders one shared navigation, feedback, and content container; page views render one shared page header and their content.

- [x] **Step 1: Add the layout isolation regression assertions**

  Extend `AdminVisualSystemTest` to assert the admin body has `data-theme="autumn"`, has no storefront header/footer, and computes a non-storefront background. Keep the current check for the daisyUI navigation and a single `h1`.

- [x] **Step 2: Run the focused system test and confirm the new layout assertions fail**

  Run: `env RAILS_ENV=test bin/rails test test/system/admin_visual_system_test.rb`
  Expected: the new isolation assertions fail against the shared storefront layout.

- [x] **Step 3: Add `layouts/admin.html.erb` and `_navigation.html.erb`**

  Load only the compiled `tailwind.css` asset that contains Tailwind/daisyUI; do not include `application.css` or the storefront header/footer. Set `data-theme="autumn"` on `<body>`. Render the persistent `navbar`/`menu` links Dashboard, Wines, Orders and Activity, then one main content container and admin flash alerts.

- [x] **Step 4: Select the admin layout and remove per-view shell duplication**

  Set `layout "admin"` in `Admin::BaseController`. Replace `render "admin/shell"` in each listed view with the shared `admin/page_header` and the page content. Keep one `h1`; use breadcrumbs only on wine/order detail or edit pages. Delete `_shell.html.erb` after no view references it.

- [x] **Step 5: Run system and authorization tests**

  Run: `env RAILS_ENV=test bin/rails test test/system/admin_visual_system_test.rb test/controllers/admin/dashboard_controller_test.rb test/controllers/admin/wines_controller_test.rb test/controllers/admin/orders_controller_test.rb test/controllers/admin/audit_events_controller_test.rb`
  Expected: all layout, focus, responsive smoke and authorization assertions pass; no public site header/footer is rendered in admin.

- [x] **Step 6: Commit**

  Commit as `refactor: isolate admin daisyui layout`.

### Task 2: Focused operational dashboard

**Files:**
- Modify: `app/controllers/admin/dashboard_controller.rb`
- Modify: `app/views/admin/dashboard/show.html.erb`
- Modify: `test/controllers/admin/dashboard_controller_test.rb`
- Test: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Consumes: shared admin layout, navigation and page header from Task 1.
- Produces: `@orders_needing_attention` and `@stock_alert_wines` as the two operational queues; each row links to the relevant order or wine, and each queue has one “View all” link.

- [x] **Step 1: Add tests for the two queues and removal of duplicate summaries**

  Assert the dashboard lists received/preparing orders and low/out-of-stock wines, provides one link per queue to its complete list, and does not render pipeline stats, recent-orders block, or generic navigation cards. Cover empty queues.

- [x] **Step 2: Run the dashboard controller tests and confirm the new content assertions fail**

  Run: `env RAILS_ENV=test bin/rails test test/controllers/admin/dashboard_controller_test.rb`
  Expected: failures identify current repeated dashboard sections and the missing queue contract.

- [x] **Step 3: Build the two attention collections in `DashboardController#show`**

  Fetch the five newest orders in statuses `received` and `preparing`, and retain the existing top-eight low/out-of-stock wines. Remove unused aggregate and recent-order assignments.

- [x] **Step 4: Render only the two queues with daisyUI components**

  Use a shared `card` pattern with `list`/`list-row`, one status badge per resource where it adds meaning, and a single “View all” action for each queue. Remove the generic navigation cards, order pipeline, aggregate stats, and overlapping recent-order/stock-alert blocks.

- [x] **Step 5: Run dashboard controller and system tests**

  Run: `env RAILS_ENV=test bin/rails test test/controllers/admin/dashboard_controller_test.rb test/system/admin_visual_system_test.rb`
  Expected: queue content, empty states, and responsive dashboard checks pass without duplicated sections.

- [x] **Step 6: Commit**

  Commit as `refactor: focus admin dashboard on attention queues`.

### Task 3: Consistent wine catalog and forms

**Files:**
- Modify: `app/views/admin/wines/index.html.erb`
- Modify: `app/views/admin/wines/_form.html.erb`
- Modify: `app/views/admin/wines/new.html.erb`
- Modify: `app/views/admin/wines/edit.html.erb`
- Create: `app/javascript/controllers/admin_wine_selection_controller.js`
- Modify: `app/javascript/controllers/index.js`
- Modify: `test/controllers/admin/wines_controller_test.rb`
- Test: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Consumes: shared layout and page header from Task 1; dashboard links from Task 2.
- Produces: one daisyUI filter card, a bulk-action area controlled by Stimulus controller `admin-wine-selection` with `checkbox` and `submit` targets and an `update()` method, a consistent wine result row, and a grouped create/edit form with stock.

- [x] **Step 1: Add rendering assertions for stock and wine-row duplication**

  Assert edit exposes exactly one stock field; a wine row displays stock quantity once alongside its availability/visibility state; filters and bulk actions remain separate; and no “Wine catalog” navigation button duplicates the global menu. Add a system assertion that bulk submit starts disabled and becomes enabled after selecting a wine. Include filtered-empty results.

- [x] **Step 2: Run the focused wine controller tests and confirm the new assertions fail**

  Run: `env RAILS_ENV=test bin/rails test test/controllers/admin/wines_controller_test.rb test/system/admin_visual_system_test.rb`
  Expected: any failures point to duplicate or absent content before changing the views.

- [x] **Step 3: Recompose the catalog with daisyUI controls and results**

  Use a single `card` for search, visibility and stock filters, with `input`, `select` and `btn`. Keep bulk actions in a separate `card`. Add Stimulus controller `admin-wine-selection`; its `connect()` and checkbox `change` action call `update()`, which disables the submit target when no checkbox target is checked. Do not add visual CSS. Use one `table` or `list` structure for wine rows with name, producer/region/vintage, price, stock, visibility and row actions; remove repeated stock phrases and redundant navigation links.

- [x] **Step 4: Group wine fields into form sections**

  Use daisyUI `card`, `fieldset`, `input`, `select`, `textarea`, `checkbox`, `alert` and `btn`. Keep stock in the edit form exactly once. Preserve Rails field names, validation errors, IDs and form endpoints.

- [x] **Step 5: Run wine controller and system tests**

  Run: `env RAILS_ENV=test bin/rails test test/controllers/admin/wines_controller_test.rb test/system/admin_visual_system_test.rb`
  Expected: CRUD, stock, visibility, bulk actions, filtered empty state and mobile layout pass.

- [x] **Step 6: Commit**

  Commit as `refactor: unify admin wine catalog and forms`.

### Task 4: Orders and centralized audit activity

**Files:**
- Modify: `app/controllers/admin/orders_controller.rb`
- Modify: `app/controllers/admin/wines_controller.rb`
- Modify: `app/controllers/admin/audit_events_controller.rb`
- Modify: `app/helpers/admin_helper.rb`
- Modify: `app/views/admin/orders/index.html.erb`
- Modify: `app/views/admin/orders/show.html.erb`
- Modify: `app/views/admin/audit_events/index.html.erb`
- Create: `app/views/admin/_latest_audit_event.html.erb`
- Modify: `app/views/admin/wines/edit.html.erb`
- Delete: `app/views/admin/_audit_history.html.erb`
- Modify: `test/controllers/admin/orders_controller_test.rb`
- Modify: `test/controllers/admin/wines_controller_test.rb`
- Modify: `test/controllers/admin/audit_events_controller_test.rb`
- Test: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Consumes: shared admin layout, navigation, header, and wine form patterns from Tasks 1 and 3.
- Produces: order list/detail using the common list pattern; Activity as the canonical snapshot view; optional subject filters `auditable_type` (`Wine` or `Order`) and `auditable_id`; shared `_latest_audit_event(event:)` summary for wine edit and order detail.

- [x] **Step 1: Add regression assertions for order content and audit snapshots**

  Assert order index shows reference, customer, date, total and status once; detail shows line items and total without a duplicate status/history block. Assert Activity renders actor, time, subject and before/after values, including a deleted-subject fallback. Assert invalid subject type/ID is ignored safely.

- [x] **Step 2: Run the focused orders and audit tests and confirm missing assertions fail**

  Run: `env RAILS_ENV=test bin/rails test test/controllers/admin/orders_controller_test.rb test/controllers/admin/wines_controller_test.rb test/controllers/admin/audit_events_controller_test.rb`
  Expected: newly added assertions fail for absent subject filtering or audit snapshot presentation.

- [x] **Step 3: Simplify the order list and detail**

  Use the same filter card and result-card/table pattern as Wines. Place CSV export with result actions; remove the unrelated Wines header link. Present customer/delivery, line items, total, status and the allowed next-state action once each. Replace full embedded audit history with a concise latest-event summary linking to scoped Activity.

- [x] **Step 4: Make Activity the complete audit view**

  Keep current action/user/date filters and add safe optional filters for `auditable_type` and `auditable_id`, restricted to `Wine` and `Order` and valid integer IDs. When a subject scope is active, show it as a daisyUI `badge` with a clear-scope link, and preserve it when submitting other filters. Render the existing before/after snapshots with `audit_changes(event)` in a daisyUI `collapse` or equivalent detail within each event. Paginate the complete filtered history with preserved query filters and a total count; retain `audit_subject_label` fallback for deleted records.

- [x] **Step 5: Remove duplicate contextual history fetching and render the latest summary**

  Replace the 50-event collections fetched by order show and wine edit with `@latest_audit_event`. Render the shared `_latest_audit_event` partial with the actor, action and date, linked to Activity with the event's `auditable_type` and `auditable_id`. Delete `_audit_history`; preserve all underlying audit records and snapshots.

- [x] **Step 6: Run order, audit and system tests**

  Run: `env RAILS_ENV=test bin/rails test test/controllers/admin/orders_controller_test.rb test/controllers/admin/wines_controller_test.rb test/controllers/admin/audit_events_controller_test.rb test/system/admin_visual_system_test.rb`
  Expected: status transitions, CSV export, filtering, snapshot visibility, deleted subjects and responsive order/activity screens pass.

- [x] **Step 7: Commit**

  Commit as `refactor: centralize admin order and audit views`.

### Task 5: Cross-screen consistency and final verification

**Files:**
- Modify: `test/system/admin_visual_system_test.rb`
- Modify: `docs/mvp-status.md`
- Review: all `app/views/admin/**/*.erb` and `app/assets/stylesheets/application.css`

**Interfaces:**
- Consumes: completed shared shell, dashboard, catalog, orders and activity from Tasks 1–4.
- Produces: verified admin pages at mobile, tablet and desktop widths, updated product status documentation, and no custom admin visual CSS or redundant links/sections.

- [x] **Step 1: Extend system coverage across the four admin areas**

  At 390, 768 and 1400 px, visit dashboard, wines, orders, activity, wine edit and order detail. Assert no document-level horizontal overflow, visible focus, one page `h1`, one global navigation, and no storefront header/footer. Cover populated and empty list states.

- [x] **Step 2: Audit markup and stylesheet boundaries**

  Search admin ERB for bespoke visual classes, old `.button`/`.input` styling assumptions, duplicate navigation links and obsolete shell/history partials. Confirm all visual components use daisyUI classes and remaining Tailwind classes are layout/spacing/responsive utilities only. Confirm the admin layout loads no storefront CSS.

  Confirm order and Activity date filters use the daisyUI-styled calendar with direct month/year selection and preserve `from`/`to` values.

- [x] **Step 3: Update the back-office status documentation**

  Describe the Autumn daisyUI layout, reduced operational dashboard and centralized Activity snapshots in `docs/mvp-status.md`.

- [x] **Step 4: Run focused system tests and full CI**

  Run: `env RAILS_ENV=test bin/rails test test/system/admin_visual_system_test.rb`
  Expected: all visual system assertions pass.

  Run: `bin/ci`
  Expected: setup, RuboCop, security audits, Rails tests, seeds and system tests all pass.

- [x] **Step 5: Commit**

  Commit as `test: verify unified admin daisyui experience`.
