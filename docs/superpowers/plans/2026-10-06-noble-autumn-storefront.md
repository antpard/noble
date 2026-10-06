# Noble Autumn Storefront Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild Noble's customer-facing wine shop with daisyUI 5, the `autumn` theme, realistic local wine photography, responsive accessible layouts, and progressive Turbo/Stimulus interactions.

**Architecture:** Keep Rails 8.1, ERB, and server-side catalogue/cart/checkout rules. Apply the existing daisyUI theme to the public shell, attach photos to `Wine` through Active Storage, and use Turbo Frames/Streams for server-rendered catalogue and cart updates with normal HTML behavior as fallback.

**Tech Stack:** Rails 8.1, ERB, Active Storage, Propshaft, Tailwind CSS 4, daisyUI 5, Import Maps, Turbo Rails, Stimulus.

**Spec:** `docs/superpowers/specs/2026-10-06-storefront-autumn-redesign-design.md`

## Global Constraints

- Keep all customer-facing copy in English.
- Use the existing Rails-rendered application; do not introduce a JavaScript SPA, frontend framework, or new asset toolchain.
- Apply daisyUI 5 and the built-in `autumn` theme to all public storefront, order, and account pages.
- Keep admin presentation isolated; only add wine-photo upload/preview to its existing wine form.
- Preserve authentication, authorization, catalogue, cart, stock, checkout, order, SEO, and funnel behavior.
- Use Active Storage local disk and preserve the persistent `/rails/storage` production mount.
- Keep server-rendered HTML forms and links functional when Turbo Streams are not used.
- Use daisyUI components for interactive and surface styling; use Tailwind utilities for layout, spacing, sizing, and responsive variants.
- Do not add or run automated tests. Perform the manual route, viewport, keyboard, screen-reader, and state review specified here.

## Review Focus

- **Unsupported or oversized wine-photo uploads:** manually submit an invalid file and verify the current image remains attached, entered wine fields remain present, and an accessible error appears by the upload field. (Task 2.)
- **A seed run after a photo has been replaced in admin:** manually rerun the seed task in a disposable local review state and confirm it does not overwrite an existing wine photo. (Task 2.)
- **Catalogue filters on mobile and with JavaScript unavailable:** manually apply and clear combinations, reload the URL, and confirm query parameters and server-rendered results agree. (Task 3.)
- **Cart stock changes between browsing and checkout:** manually lower stock after adding a larger quantity, then confirm the cart communicates the limit and prevents invalid checkout in HTML and Turbo interactions. (Task 4.)
- **Turbo update removes the focused cart row or replaces catalogue results:** manually navigate by keyboard and confirm focus and live announcements remain understandable. (Tasks 3 and 4.)

---

## File Map

- `app/assets/stylesheets/application.css`: remove the old storefront visual layer and retain only application-level CSS that daisyUI/Tailwind utilities cannot express.
- `app/assets/tailwind/application.css`: existing local daisyUI plugin and `autumn` theme; leave unchanged unless verification shows the public bundle does not include it.
- `app/views/layouts/application.html.erb`: set public document language/theme, skip link, shared shell, flash feedback, main landmark, and footer.
- `app/views/shared/_site_header.html.erb`: daisyUI public navigation and mobile-menu hooks.
- `app/views/shared/_wine_card.html.erb`: reusable photo-backed catalogue/featured/related wine card.
- `app/views/shared/_cart_count.html.erb` and `app/helpers/application_helper.rb`: shared cart-count target and server-derived `cart_item_count` helper.
- `app/views/shared/_empty_state.html.erb` and `app/views/shared/_checkout_steps.html.erb`: shared daisyUI empty and progress patterns.
- `app/models/wine.rb`: Active Storage photo attachment and server-side upload validation.
- `db/seeds.rb` and `app/assets/images/wines/`: idempotent photo attachment for the eight demo wines; include one separate editorial home image under `app/assets/images/storefront/`.
- `app/controllers/admin/wines_controller.rb` and `app/views/admin/wines/_form.html.erb`: accept, validate, preview, and replace the photo without changing admin navigation/layout.
- `app/views/storefront/home.html.erb`, `app/views/storefront/index.html.erb`, and `app/controllers/storefront_controller.rb`: homepage, filter panel, and frame-backed catalogue results.
- `app/views/wines/show.html.erb` and `app/controllers/wines_controller.rb`: photo-backed product detail while retaining SEO structured data and related wines.
- `app/controllers/cart_controller.rb`, `app/views/cart/show.html.erb`, `app/views/cart/`: HTML and Turbo Stream cart responses with shared line, summary, count, and feedback targets.
- `app/javascript/controllers/cart_focus_controller.js`: preserve a sensible keyboard focus target after a Turbo cart-row removal.
- `app/views/checkout/show.html.erb`, `app/views/orders/confirmation.html.erb`, and `app/views/orders/lookup.html.erb`: responsive order form, progress, validation, confirmation, and lookup presentation.
- `app/views/account/*.html.erb`, `app/views/sessions/new.html.erb`, `app/views/users/new.html.erb`, and `app/views/passwords/*.html.erb`: customer account and authentication pages brought into the public autumn system.
- `app/javascript/controllers/mobile_nav_controller.js` and a new `app/javascript/controllers/catalog_filters_controller.js`: accessible mobile navigation and filter-panel state only.

## Tasks

### Task 1: Public autumn shell and shared visual foundation

**Files:**
- Modify: `app/views/layouts/application.html.erb`
- Modify: `app/views/shared/_site_header.html.erb`
- Modify: `app/views/shared/_empty_state.html.erb`
- Modify: `app/views/shared/_checkout_steps.html.erb`
- Modify: `app/assets/stylesheets/application.css`
- Modify: `app/javascript/controllers/mobile_nav_controller.js`
- Modify: `app/helpers/application_helper.rb`
- Create: `app/views/shared/_cart_count.html.erb`

**Interfaces:**
- Consumes: Existing daisyUI 5 local plugin, the current `autumn` theme, and existing shared Rails layout.
- Produces: Public document with `lang="en"` and `data-theme="autumn"`; one skip link, one main landmark, shared `navbar`, reusable daisyUI empty/progress patterns, and `ApplicationHelper#cart_item_count`. Admin continues to use its own layout.

- [x] **Step 1: Replace the public shell markup** with the semantic skip link, themed root, single main landmark, daisyUI flash alerts, and footer.
- [x] **Step 2: Rebuild the header** with `navbar`, `menu`, account/cart actions, current-page indication, and an accessible Stimulus menu button using `aria-expanded` and `aria-controls`.
- [x] **Step 3: Update the mobile-nav controller** to open/close the menu, keep its label and ARIA state in sync, close on Escape, and restore focus to the trigger.
- [x] **Step 4: Remove conflicting global rules** from `application.css` for body colors, headings, links, buttons, and form controls. Leave page-specific selectors temporarily; delete them as their views migrate in Tasks 3–5. Keep focus styling and reduced-motion support accessible.
- [x] **Step 5: Define `ApplicationHelper#cart_item_count`** from the session-backed `Cart` and add `_cart_count.html.erb` with a stable `cart_count` target, accessible count label, and count hidden from duplicate announcement.
- [x] **Step 6: Manually review** home, sign-in, and an admin route at 390, 768, and 1400 px; confirm the public theme applies and admin keeps its separate shell/theme.

### Task 2: Wine photo storage, demo photography, and admin upload

**Files:**
- Modify: `app/models/wine.rb`
- Modify: `db/seeds.rb`
- Create: `app/assets/images/wines/crianza-de-la-tierra.png`
- Create: `app/assets/images/wines/limestone-current.png`
- Create: `app/assets/images/wines/sunset-on-the-terrace.png`
- Create: `app/assets/images/wines/midnight-petal.png`
- Create: `app/assets/images/wines/nocturne-orange.png`
- Create: `app/assets/images/wines/granite-and-smoke.png`
- Create: `app/assets/images/wines/alba-meadow.png`
- Create: `app/assets/images/wines/quiet-geometry.png`
- Create: `app/assets/images/wines/fallback.svg`
- Create: `app/assets/images/storefront/table.png`
- Modify: `app/controllers/admin/wines_controller.rb`
- Modify: `app/views/admin/wines/_form.html.erb`

**Interfaces:**
- Consumes: Existing `active_storage` tables, `image_processing`, local service, and persistent `/rails/storage` mount.
- Produces: `Wine` exposes `has_one_attached :photo`; admin wine create/update accepts `photo`; seeds attach a local file only when that seed wine has no existing attachment.

- [ ] **Step 1: Create the realistic local image assets** in a consistent natural editorial style: distinct photorealistic bottle still-life for each demo wine and one table scene for the home hero. Keep all factual wine text in HTML, not generated image labels.
- [ ] **Step 2: Add the Wine attachment and upload validation** for JPEG, PNG, or WebP images up to 10 MB; keep an existing valid attachment when a replacement is invalid.
- [ ] **Step 3: Attach seed photos idempotently** from repository-local files without replacing an already attached photo on subsequent seed runs.
- [ ] **Step 4: Add admin photo controls** with `accept` hints, current-image preview, and field-level validation feedback; permit `:photo` in strong parameters without changing admin navigation or surrounding design.
- [ ] **Step 5: Manually review** all seeded image paths, image variants, one valid replacement, unsupported MIME type, oversized file, and repeated seed behavior; confirm the admin shell is otherwise unchanged.

### Task 3: Home, catalogue, cards, and wine detail

**Files:**
- Modify: `app/views/storefront/home.html.erb`
- Modify: `app/views/storefront/index.html.erb`
- Modify: `app/controllers/storefront_controller.rb`
- Modify: `app/views/shared/_wine_card.html.erb`
- Modify: `app/views/wines/show.html.erb`
- Modify: `app/controllers/wines_controller.rb` to eager-load photo attachments for the product and related wines
- Modify: `app/javascript/controllers/catalog_filters_controller.js`
- Create: `app/views/storefront/_catalog_results.html.erb`

**Interfaces:**
- Consumes: `Wine#photo`, local fallback asset, shared public shell, existing `Wine.filter`/`Wine.search`, and existing routes.
- Produces: Photo-backed shared wine cards; `catalog_results` Turbo Frame containing result count, empty state, and cards; GET filter form preserving `q`, `type`, `region`, `price_max`, `availability`, and `sort`.

- [ ] **Step 1: Rebuild the featured-wine partial** as a daisyUI card with photo variant, meaningful alt, wine metadata, textual availability, price, and one clear product link.
- [ ] **Step 2: Rebuild the home page** with one `h1`, editorial local hero photo, collection action, featured cards, and the existing selection story.
- [ ] **Step 3: Rebuild the catalogue filter/results structure** with labeled daisyUI controls and a server-rendered results frame. Keep Clear as a normal GET link and preserve the current filter values in the query string.
- [ ] **Step 4: Add mobile filter-panel behavior** in `catalog_filters_controller.js`; Apply submits the GET form, Clear resets it, and panel state remains keyboard accessible.
- [ ] **Step 5: Rebuild wine detail** with responsive photo/details columns, product availability and add-to-cart action, related photo cards, and the existing JSON-LD product data.
- [ ] **Step 6: Manually review** filtered, sorted, empty, and all-types catalogue states at mobile/tablet/desktop widths; reload a copied filter URL and confirm same results; check keyboard filter flow and polite result announcement.

### Task 4: Cart Turbo updates and purchase screens

**Files:**
- Modify: `app/controllers/cart_controller.rb`
- Modify: `app/views/cart/show.html.erb`
- Create: `app/views/cart/_items.html.erb`
- Create: `app/views/cart/_summary.html.erb`
- Modify: `app/views/shared/_cart_count.html.erb`
- Create: `app/views/cart/add.turbo_stream.erb`
- Create: `app/views/cart/update.turbo_stream.erb`
- Create: `app/views/cart/remove.turbo_stream.erb`
- Create: `app/javascript/controllers/cart_focus_controller.js`
- Modify: `app/views/shared/_site_header.html.erb` to render `cart_item_count` through the shared count partial from Task 1
- Modify: `app/views/checkout/show.html.erb`
- Modify: `app/views/shared/_checkout_steps.html.erb`
- Modify: `app/views/orders/confirmation.html.erb`
- Modify: `app/views/orders/lookup.html.erb`

**Interfaces:**
- Consumes: Existing `Cart` model and controller HTML behavior; Task 1 public shell; Task 2 photo helpers; Task 3 card conventions.
- Produces: Stable Turbo targets `cart_items`, `cart_summary`, `cart_count`, and `storefront_feedback`; each cart mutation responds with HTML redirect or stream replacement based on requested format.

- [ ] **Step 1: Extract cart items and summary** into focused partials with the stable target IDs above; use the same partials for initial HTML rendering and stream rendering. Use the shared `cart_count` partial from Task 1 for the header and cart responses.
- [ ] **Step 2: Add Turbo Stream responses** to add, update, and remove while preserving HTML redirects, server-side quantity parsing, stock caps, funnel events, and unavailable-item handling.
- [ ] **Step 3: Rebuild cart presentation** with responsive photo rows, accessible quantity controls, remove actions, subtotal, unavailable alerts, and empty-cart recovery. Add a live feedback target and preserve focus after a row is removed.
- [ ] **Step 4: Add cart focus restoration**: `rememberRemoval(event)` records the row position before submission; `restoreAfterRemoval(event)` focuses the next row's remove control, the previous row's control, or the cart heading when the list is empty after a successful Turbo response.
- [ ] **Step 5: Rebuild checkout and order lookup** with labeled fieldsets, accessible server errors, visible progress, and mobile order-summary placement; keep the checkout POST/transaction unchanged.
- [ ] **Step 6: Rebuild order confirmation** with semantic status `steps`, textual status, reference, line items, delivery details, and the existing lookup path.
- [ ] **Step 7: Manually review** add/update/remove as normal HTML and Turbo requests; stale stock and empty cart; checkout validation and signed-out redirect; order confirmation and lookup. Confirm announcement/focus behavior after stream replacement.

### Task 5: Account and authentication screens

**Files:**
- Modify: `app/views/account/show.html.erb`
- Modify: `app/views/account/edit.html.erb`
- Modify: `app/views/account/sessions.html.erb`
- Modify: `app/views/sessions/new.html.erb`
- Modify: `app/views/users/new.html.erb`
- Modify: `app/views/passwords/new.html.erb`
- Modify: `app/views/passwords/edit.html.erb`
- Modify: `app/views/passwords/edit_authenticated.html.erb`
- Modify: `app/assets/stylesheets/application.css` to remove remaining page-specific legacy selectors after their views migrate

**Interfaces:**
- Consumes: Task 1 public theme/shell, existing Rails forms, account/order/session locals, and current account/auth route behavior.
- Produces: All account/auth views using the same autumn semantic colors, daisyUI cards/controls/alerts, responsive form patterns, and accessible errors.

- [ ] **Step 1: Migrate sign-in, registration, and password reset/change forms** to daisyUI `card`, `fieldset`, `label`, `input`, `btn`, and `alert` patterns while preserving form URLs and parameters.
- [ ] **Step 2: Migrate account overview, order history, profile editing, and session management** to shared card/list/status patterns and semantic color tokens; keep revocation/sign-out forms intact.
- [ ] **Step 3: Remove obsolete storefront CSS selectors** after all included pages use component classes/utilities; retain no changes to admin layout styling.
- [ ] **Step 4: Manually review** account with/without orders, validation errors, sign-in, registration, password reset, and active sessions at 390, 768, and 1400 px using keyboard-only navigation and a screen reader.

## Final review

- [ ] Walk the spec acceptance criteria against the changed pages and record any remaining deviations before completion.
- [ ] Review one representative route for each customer-facing area at mobile, tablet, and desktop widths, including empty, error, and unavailable-stock states.
- [ ] Confirm all seeded wines have working local images and the production Active Storage mount is still present.
- [ ] Confirm `git status` contains only the intended implementation changes and the plan's manual review found no page-level horizontal overflow or keyboard trap.

Automated test suites are intentionally omitted here unless the user separately requests adding or running them.
