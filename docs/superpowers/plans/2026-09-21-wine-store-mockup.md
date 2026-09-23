# Noble Wine Store Mockup Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans (recommended) to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a responsive guest wine-store mockup covering discovery, catalog, product detail, cart, checkout, and simulated order confirmation.

**Architecture:** Use Rails server-rendered pages with local catalog data and a session-backed cart. Use Stimulus only for client-side interactions such as mobile navigation and quantity controls. Keep reusable visual treatment in Rails partials and Tailwind CSS tokens inspired by shadcn/ui.

**Tech Stack:** Rails 8.1, ERB, Active Record/session storage, Turbo, Stimulus, importmap, Tailwind CSS, Minitest system/request tests.

**Spec:** `docs/superpowers/specs/2026-09-21-wine-store-design.md`

## Global Constraints

- No authentication, user accounts, saved addresses, order history, real payments, shipping APIs, email, inventory synchronization, or admin tools.
- The experience must support a complete guest flow from product discovery to simulated confirmation.
- Cart state is stored in the Rails session and quantities cannot exceed available stock.
- The visual direction is contemporary and warm: cream and earth-tone surfaces, terracotta accents, burgundy emphasis, rounded cards, restrained shadows, and editorial placeholders.
- Use the existing Rails/importmap/Turbo/Tailwind stack; do not introduce a separate SPA or frontend build system.
- Preserve unrelated files and do not expose credentials or modify encrypted configuration.

## Review Focus

- Unknown product IDs return a normal not-found response. Test in Task 3.
- Empty catalog results explain active filters and offer reset. Test in Task 3.
- Cart quantities reject zero, negative, non-numeric, and over-stock values. Test in Task 2.
- Stale cart lines are ignored while valid lines still render. Test in Task 2.
- Invalid checkout preserves entered values and the cart. Test in Task 5.

## File map

- `app/models/wine.rb`: catalog record, scopes, and filtering.
- `app/models/cart.rb`: session-cart value object and quantity rules.
- `app/models/order.rb`: non-persistent checkout validation/result object.
- `db/migrate/*_create_wines.rb`, `db/seeds.rb`: local catalog schema and seed data.
- `app/controllers/storefront_controller.rb`, `wines_controller.rb`, `cart_controller.rb`, `checkout_controller.rb`, `orders_controller.rb`: page and flow boundaries.
- `app/views/shared/*`: navigation, controls, cards, summaries, empty/error states, and checkout steps.
- `app/views/storefront/*`, `wines/*`, `cart/*`, `checkout/*`, `orders/*`: page templates.
- `app/javascript/controllers/*`, `app/assets/tailwind/application.css`: interactive behavior and visual system.
- `test/models/*`, `test/controllers/*`, `test/system/*`: unit, request, and end-to-end coverage.

### Task 1: Establish catalog data and domain behavior

**Files:**
- Create: `db/migrate/20260921000000_create_wines.rb`
- Create: `app/models/wine.rb`
- Modify: `db/seeds.rb`
- Create: `test/fixtures/wines.yml`
- Create: `test/models/wine_test.rb`

**Interfaces:** `Wine.available`, `Wine.search(term)`, and `Wine.filter(type:, region:, price_max:)` return relations. Wine records expose `name`, `producer`, `slug`, `wine_type`, `region`, `country`, `vintage`, `price_cents`, `stock`, `tasting_notes`, `pairing`, and `visual_tone`.

- [ ] **Step 1: Write the failing model tests**

```ruby
test "search matches wine name and producer case insensitively" do
  assert_equal [wines(:rioja)], Wine.search("bodega").to_a
end

test "available excludes wines with no stock" do
  assert_equal [wines(:rioja)], Wine.available.to_a
end

test "filter combines type, region, and maximum price" do
  assert_equal [wines(:rioja)], Wine.filter(type: "Red", region: "Rioja", price_max: 2500).to_a
end
```

- [ ] **Step 2: Run and verify the test fails**

Run `bin/rails test test/models/wine_test.rb`. Expected: failure because the model, schema, and fixture do not exist.

- [ ] **Step 3: Implement the migration, model, fixture, and seeds**

Create the table with the attributes above, store money as integer cents, and index `slug`. Add at least eight deterministic wines covering red, white, rosé, sparkling, and orange types, multiple regions, varied prices, and one out-of-stock record. Implement the three relation methods with allowlisted filter values.

- [ ] **Step 4: Run and verify the focused tests pass**

Run `bin/rails db:test:prepare && bin/rails test test/models/wine_test.rb`. Expected: all catalog behavior tests pass.

- [ ] **Step 5: Commit the domain slice**

```bash
git add app/models/wine.rb db/migrate db/seeds.rb test/fixtures/wines.yml test/models/wine_test.rb
git commit -m "feat: add wine catalog domain"
```

### Task 2: Add the session cart and cart rules

**Files:**
- Create: `app/models/cart.rb`
- Create: `test/models/cart_test.rb`

**Interfaces:** `Cart.new(session_hash)` reads/writes a `"cart"` hash. Public operations are `add(wine, quantity)`, `update(wine, quantity)`, `remove(wine)`, `items`, `subtotal_cents`, and `empty?`. Each item has `wine`, `quantity`, and `line_total_cents`.

- [ ] **Step 1: Write the failing cart tests**

```ruby
test "adding a wine accumulates quantity without exceeding stock" do
  cart = Cart.new({})
  cart.add(wines(:rioja), 2)
  cart.add(wines(:rioja), 99)
  assert_equal 3, cart.items.first[:quantity]
end

test "invalid quantities normalize to one and stale lines are ignored" do
  state = { "cart" => { wines(:rioja).id.to_s => 1, "999999" => 4 } }
  cart = Cart.new(state)
  cart.update(wines(:rioja), -5)
  assert_equal 1, cart.items.length
  assert_equal 1, cart.items.first[:quantity]
end
```

- [ ] **Step 2: Run and verify the test fails**

Run `bin/rails test test/models/cart_test.rb`. Expected: failure because `Cart` is not defined.

- [ ] **Step 3: Implement the value object**

Keep state mutation inside the supplied session hash. Convert identifiers safely, clamp quantities between one and stock, delete removed lines, calculate cents, and ignore missing/out-of-stock records.

- [ ] **Step 4: Run and verify the focused tests pass**

Run `bin/rails test test/models/cart_test.rb`. Expected: quantity, subtotal, removal, and stale-line tests pass.

- [ ] **Step 5: Commit the cart slice**

```bash
git add app/models/cart.rb test/models/cart_test.rb
git commit -m "feat: add session wine cart"
```

### Task 3: Build storefront, catalog, and product pages

**Files:**
- Modify: `config/routes.rb`
- Create: `app/controllers/storefront_controller.rb`
- Create: `app/controllers/wines_controller.rb`
- Create: `app/views/storefront/home.html.erb`
- Create: `app/views/storefront/index.html.erb`
- Create: `app/views/wines/show.html.erb`
- Create: `app/views/shared/_site_header.html.erb`
- Create: `app/views/shared/_wine_card.html.erb`
- Create: `app/views/shared/_empty_state.html.erb`
- Create: `test/controllers/storefront_controller_test.rb`
- Create: `test/controllers/wines_controller_test.rb`

**Interfaces:** Routes expose `/`, `/wines`, and `/wines/:id`. Storefront supplies featured wines and filtered `@wines`; Wines show supplies `@wine` or a 404.

- [ ] **Step 1: Write failing request tests**

```ruby
test "catalog filters by type and renders matching wines" do
  get wines_path, params: { type: "Red" }
  assert_response :success
  assert_select "[data-wine-card]", count: 1
  assert_select "[data-empty-catalog]", count: 0
end

test "unknown wine renders not found" do
  get wine_path("missing-wine")
  assert_response :not_found
end
```

- [ ] **Step 2: Run and verify the tests fail**

Run `bin/rails test test/controllers/storefront_controller_test.rb test/controllers/wines_controller_test.rb`. Expected: failure because routes, controllers, and templates do not exist.

- [ ] **Step 3: Implement routes, controllers, and templates**

Add allowlisted search/filter params, featured records, normal 404 handling, a responsive hero, filter bar, product cards, product detail, stock badge, quantity form, and an empty-result reset link. Use local CSS visual tones rather than remote image dependencies.

- [ ] **Step 4: Run and verify focused tests pass**

Run `bin/rails test test/controllers/storefront_controller_test.rb test/controllers/wines_controller_test.rb`. Expected: route, filter, empty-state, detail, and not-found assertions pass.

- [ ] **Step 5: Commit the discovery slice**

```bash
git add config/routes.rb app/controllers/storefront_controller.rb app/controllers/wines_controller.rb app/views/storefront app/views/wines app/views/shared/_site_header.html.erb app/views/shared/_wine_card.html.erb app/views/shared/_empty_state.html.erb test/controllers
git commit -m "feat: add wine discovery pages"
```

### Task 4: Implement cart routes and the shared visual system

**Files:**
- Modify: `config/routes.rb`
- Create: `app/controllers/cart_controller.rb`
- Create: `app/views/cart/show.html.erb`
- Create: `app/views/shared/_button.html.erb`
- Create: `app/views/shared/_badge.html.erb`
- Create: `app/views/shared/_cart_summary.html.erb`
- Create: `app/javascript/controllers/quantity_controller.js`
- Modify: `app/views/layouts/application.html.erb`
- Modify: `app/assets/tailwind/application.css`
- Create: `test/controllers/cart_controller_test.rb`

**Interfaces:** Routes expose `POST /cart/items`, `PATCH /cart/items/:id`, `DELETE /cart/items/:id`, and `GET /cart`. Cart actions use `Cart.new(session)` and redirect after mutation. Shared partials receive explicit locals.

- [ ] **Step 1: Write failing controller tests**

```ruby
test "adding a wine redirects to cart with selected quantity" do
  post cart_items_path, params: { wine_id: wines(:rioja).id, quantity: 2 }
  assert_redirected_to cart_path
  follow_redirect!
  assert_select "[data-cart-line]", count: 1
  assert_select "[data-cart-quantity='2']"
end

test "empty cart renders a catalog link" do
  get cart_path
  assert_response :success
  assert_select "[data-empty-cart] a[href='#{wines_path}']"
end
```

- [ ] **Step 2: Run and verify the tests fail**

Run `bin/rails test test/controllers/cart_controller_test.rb`. Expected: failure because cart routes, controller, and page do not exist.

- [ ] **Step 3: Implement the cart endpoints and shell**

Parse parameters safely, render line items and totals, show checkout only for a non-empty cart, and add flash feedback. Replace the starter layout with accessible Noble navigation, responsive main content, and footer. Define CSS variables/utilities for cream, bark, terracotta, burgundy, muted text, borders, focus rings, cards, and bottle placeholders. Keep controls keyboard accessible.

- [ ] **Step 4: Run and verify cart tests pass**

Run `bin/rails test test/controllers/cart_controller_test.rb test/models/cart_test.rb`. Expected: mutations, empty state, subtotal, and quantity behavior pass.

- [ ] **Step 5: Commit the cart and shell slice**

```bash
git add config/routes.rb app/controllers/cart_controller.rb app/views/cart app/views/shared app/javascript/controllers/quantity_controller.js app/views/layouts/application.html.erb app/assets/tailwind/application.css test/controllers/cart_controller_test.rb
git commit -m "feat: add cart flow and store shell"
```

### Task 5: Add guest checkout and confirmation

**Files:**
- Create: `app/models/order.rb`
- Create: `app/controllers/checkout_controller.rb`
- Create: `app/controllers/orders_controller.rb`
- Create: `app/views/shared/_checkout_steps.html.erb`
- Create: `app/views/checkout/show.html.erb`
- Create: `app/views/orders/confirmation.html.erb`
- Create: `test/models/order_test.rb`
- Create: `test/controllers/checkout_controller_test.rb`
- Create: `test/controllers/orders_controller_test.rb`

**Interfaces:** `Order` is an `ActiveModel::Model` with `name`, `email`, `phone`, `address`, `city`, `postal_code`, and `delivery_method`. Checkout validates, stores a sanitized snapshot in session, clears the cart only on success, and redirects to a reference. Confirmation reads that snapshot or redirects to the catalog.

- [ ] **Step 1: Write failing validation and request tests**

```ruby
test "requires contact and delivery fields" do
  order = Order.new
  assert_not order.valid?
  assert_includes order.errors[:email], "can't be blank"
  assert_includes order.errors[:delivery_method], "can't be blank"
end

test "invalid checkout preserves form values and cart" do
  post checkout_path, params: { order: { name: "Ana", email: "bad" } }
  assert_response :unprocessable_entity
  assert_select "input[name='order[name]'][value='Ana']"
  assert_select "[data-checkout-error]"
  assert_equal 1, Cart.new(session).items.length
end
```

- [ ] **Step 2: Run and verify the tests fail**

Run `bin/rails test test/models/order_test.rb test/controllers/checkout_controller_test.rb test/controllers/orders_controller_test.rb`. Expected: failure because order, checkout, and confirmation behavior do not exist.

- [ ] **Step 3: Implement validation and flow**

Require a non-empty cart, preserve invalid form objects on 422, validate required fields and a basic email format, generate a short reference, store only checkout fields and cart summary in session, clear the cart after valid submission, and render delivery details plus item totals. Missing confirmation snapshots redirect to the catalog.

- [ ] **Step 4: Run and verify focused tests pass**

Run `bin/rails test test/models/order_test.rb test/controllers/checkout_controller_test.rb test/controllers/orders_controller_test.rb`. Expected: validation, preservation, confirmation, empty-cart guard, and missing-confirmation tests pass.

- [ ] **Step 5: Commit the checkout slice**

```bash
git add app/models/order.rb app/controllers/checkout_controller.rb app/controllers/orders_controller.rb app/views/shared/_checkout_steps.html.erb app/views/checkout app/views/orders test/models/order_test.rb test/controllers/checkout_controller_test.rb test/controllers/orders_controller_test.rb config/routes.rb
git commit -m "feat: add guest checkout confirmation"
```

### Task 6: Cover the complete flow and verify the finished mockup

**Files:**
- Create: `test/system/wine_purchase_test.rb`
- Modify: page templates for responsive/accessibility polish.

- [ ] **Step 1: Write the failing happy-path system test**

```ruby
test "guest can purchase a wine through confirmation" do
  visit wine_path(wines(:rioja))
  click_button "Add to cart"
  click_link "Checkout"
  fill_in "Name", with: "Ana García"
  fill_in "Email", with: "ana@example.com"
  fill_in "Phone", with: "+34 600 000 000"
  fill_in "Address", with: "Calle del Vino 7"
  fill_in "City", with: "Madrid"
  fill_in "Postal code", with: "28001"
  choose "Standard delivery"
  click_button "Confirm order"
  assert_text "Order confirmed"
end
```

- [ ] **Step 2: Run and verify the test fails at any missing interaction**

Run `bin/rails test:system test/system/wine_purchase_test.rb`. Expected: failure only where the end-to-end flow or accessible labels are incomplete.

- [ ] **Step 3: Polish responsive behavior and accessibility**

Ensure headings, labels, buttons, focus states, and navigation links are accessible; the catalog becomes one column on narrow screens; checkout has no horizontal overflow; and the cart count remains discoverable when navigation collapses. Do not add features outside the approved specification.

- [ ] **Step 4: Run the full verification suite**

Run `bin/rails test && bin/rails test:system`. Expected: exit status 0 with all model, controller, and system tests passing.

- [ ] **Step 5: Run static checks and inspect the final diff**

Run `bin/rubocop && bin/brakeman --no-pager && git diff --check && git status --short`. Expected: no RuboCop offenses, no high-confidence Brakeman warnings introduced, no whitespace errors, and only approved store files changed.

- [ ] **Step 6: Commit the completed flow**

```bash
git add app config db test
git commit -m "feat: complete Noble wine store mockup"
```
