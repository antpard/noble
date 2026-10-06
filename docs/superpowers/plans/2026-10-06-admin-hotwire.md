# Admin Hotwire Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add Turbo Frames and Turbo Stream updates to the admin workflows described in the approved spec while preserving full HTML behavior.

**Architecture:** Keep server-rendered Rails and ERB as the source of truth. Extract stable result and row partials for frame/stream rendering, answer HTML and Turbo requests from the same controller actions, and retain existing Stimulus controllers for local interactions.

**Tech Stack:** Rails 8.1, Turbo Rails, Stimulus, ERB.

**Spec:** `docs/superpowers/specs/admin-hotwire.md`

## Global Constraints

- Preserve server-side admin authorization, transactional mutations and audit events.
- Preserve HTML behavior and equivalent operation without JavaScript.
- Keep list filters in the URL and preserve query parameters through pagination.
- Keep CSV export as a normal download with applied filters.
- Add no frontend dependencies and no live updates, autosave, inline editing or visual redesign.
- Do not add or run tests unless the user requests testing/verification.

## Review Focus

- Filtered-out rows after a mutation must disappear from the visible results.
- Invalid form submissions must return HTTP 422 and preserve entered values.
- Frame and stream requests from a customer must remain forbidden.
- CSV requests must retain filters and download normally.
- Stimulus controllers must reconnect after a frame replacement.

---

### Task 1: Extract result regions and add filter frames

**Files:**
- Modify: `app/views/admin/wines/index.html.erb`
- Create: `app/views/admin/wines/_results.html.erb`
- Modify: `app/views/layouts/admin.html.erb`
- Create: `app/views/admin/_feedback.html.erb`
- Modify: `app/views/admin/orders/index.html.erb`
- Create: `app/views/admin/orders/_results.html.erb`
- Modify: `app/views/admin/audit_events/index.html.erb`
- Create: `app/views/admin/audit_events/_results.html.erb`

**Interfaces:**
- Each results partial owns the stable Turbo Frame wrapping its result count, list/empty state and pagination. It consumes the current instance variables assigned by its controller.
- Task 1 also provides the persistent `admin-feedback` region in the admin layout for later mutation streams.

- [ ] **Step 1: Extract each list result region into its partial** and wrap it in a stable frame: `admin-wines-results`, `admin-orders-results`, `admin-audit-events-results`.
- [ ] **Step 2: Set filter forms and pagination links to target the corresponding results frame**; keep CSV export as a native download with the current filters.
- [ ] **Step 3: Keep each index action's existing complete HTML render** so the same response contains the requested frame for Turbo's extraction and the full page for ordinary requests.
- [ ] **Step 4: Review all three response paths** to confirm frame IDs match their forms/links, parameters remain in pagination URLs, and CSV uses a native download.

### Task 2: Add Turbo Stream responses for wine mutations

**Files:**
- Modify: `app/controllers/admin/wines_controller.rb`
- Modify: `app/views/admin/wines/index.html.erb`
- Modify: `app/views/admin/wines/_results.html.erb`
- Create: `app/views/admin/wines/toggle_visibility.turbo_stream.erb`
- Create: `app/views/admin/wines/stock.turbo_stream.erb`
- Create: `app/views/admin/wines/bulk_update.turbo_stream.erb`

**Interfaces:**
- Successful action streams replace `admin-wines-results` with freshly filtered results and replace the stable admin feedback region with the action notice.
- Invalid stock/bulk streams replace the feedback region with an alert; HTML requests retain their existing error behavior.

- [ ] **Step 1: Make catalog result assignment reusable** so mutation stream responses render results using current query parameters and existing filters.
- [ ] **Step 2: Use the persistent layout feedback target from Task 1** and preserve the current feedback markup semantics.
- [ ] **Step 3: Add Turbo Stream responses to visibility, stock and bulk actions** that replace the result frame and feedback after successful transactional mutation; retain existing redirect/render responses for HTML.
- [ ] **Step 4: Return an alert stream for invalid stock/bulk input** while retaining existing HTML error behavior.
- [ ] **Step 5: Review each mutation response** to confirm result filtering, feedback, audit events and HTML redirects retain their current behavior.

### Task 3: Add Turbo Stream response for order status changes

**Files:**
- Modify: `app/controllers/admin/orders_controller.rb`
- Modify: `app/views/admin/orders/show.html.erb`
- Create: `app/views/admin/orders/_status_panel.html.erb`
- Create: `app/views/admin/orders/_latest_audit_event.html.erb`
- Create: `app/views/admin/orders/update_status.turbo_stream.erb`

**Interfaces:**
- The status stream replaces the order status/action region, latest audit event and feedback region. The error stream replaces status/action and returns 422.
- The status stream depends on the persistent `admin-feedback` region supplied by Task 2's shared layout partial.

- [ ] **Step 1: Wrap the mutable status and next-action controls in a stable order detail target** and add the feedback target.
- [ ] **Step 2: Add Turbo Stream templates for successful and invalid status updates**; the invalid response returns HTTP 422, and HTML requests keep the existing redirect/render behavior.
- [ ] **Step 3: Review the valid and invalid response paths** to confirm status/audit persistence and current HTML behavior.

### Task 4: Preserve Turbo form validation and verify complete admin behavior

**Files:**
- Modify: `app/controllers/admin/wines_controller.rb`
- Modify: `app/views/admin/wines/_form.html.erb`
- Modify: `app/views/admin/wines/new.html.erb`
- Modify: `app/views/admin/wines/edit.html.erb`
- Create: `app/views/admin/wines/_form_page.html.erb`
- Create: `app/views/admin/wines/create.turbo_stream.erb`
- Create: `app/views/admin/wines/update.turbo_stream.erb`

- [ ] **Step 1: Extract each wine form page into a stable `admin-wine-form` container partial** containing its existing page header, form, and edit audit panel.
- [ ] **Step 2: Add create/update Turbo Stream templates** that replace `admin-wine-form` with the rendered form page on validation errors and return HTTP 422; preserve submitted values and the current HTML error render.
- [ ] **Step 3: Review a valid form submission** to confirm Turbo Drive follows the existing redirect to the catalog and HTML fallback remains unchanged.
- [ ] **Step 4: Review filtered activity frame navigation and pagination**, including URL query parameters.
- [ ] **Step 5: Review controller reconnection after frame replacement** for wine selection, and confirm the date picker remains usable because its filter form is outside the replaced results frame.
- [ ] **Step 6: Review frame, stream, HTML and authorization behavior** across every admin endpoint changed by this plan.

## Coverage check

- Dashboard remains HTML rendered with Turbo Drive navigation as specified.
- Wines, orders and activity receive result frames, URL-preserving filtering/pagination and HTML fallbacks.
- Wine and order mutations receive Turbo Stream updates; validation errors retain input and status codes.
- CSV, Stimulus selection/date controls, authorization, audit events and transaction semantics are explicitly retained.
