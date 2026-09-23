# Noble Wine Store Mockup Design

## Outcome

Build a responsive guest-shopping mockup for a boutique wine store called Noble. The experience covers discovery, product evaluation, cart management, checkout, and order confirmation without user accounts, real payments, or external commerce integrations.

## Product direction

The visual language is contemporary and warm: cream and earth-tone surfaces, terracotta accents, burgundy used for emphasis, rounded cards, restrained shadows, and editorial product photography/illustration placeholders. The store should feel approachable and curated rather than corporate or luxury-exclusive.

Success means a visitor can discover a wine, understand its key characteristics, add it to a cart, adjust the cart, complete simulated delivery details, review the order, and reach a clear confirmation state on desktop and mobile.

## Scope

### Included

- Home page with brand introduction, featured wines, categories, and a route into the catalog.
- Catalog page with local wine data, search, and filters for type, region, price range, and availability.
- Product detail page with bottle presentation, price, vintage, region, tasting notes, food pairing, stock, and quantity selection.
- Cart page or drawer with line items, quantity controls, removal, subtotal, delivery estimate, and checkout CTA.
- Guest checkout with delivery/contact form, delivery method selection, order review, and simulated submission.
- Confirmation page with generated-looking order reference and summary.
- Responsive navigation and shared visual primitives inspired by shadcn/ui.
- Request/system coverage for the core cart and checkout journey.

### Explicitly excluded

- Authentication, accounts, saved addresses, or order history.
- Real payment processing, tax calculation, shipping APIs, email, or inventory synchronization.
- Admin/back-office tools.
- Real image sourcing or a production content-management workflow.

## Technical approach

Use the existing Rails 8 application with server-rendered views and Stimulus controllers for the few interactive behaviors. Keep the implementation aligned with the current importmap, Turbo, and Tailwind setup rather than introducing a separate SPA or a frontend build system.

Use local catalog data exposed through a small model or a deliberately lightweight catalog layer. Cart state will be stored in the Rails session. Checkout submission will validate guest details, create a simulated order result for the current flow, and render confirmation without requiring persistent user identity.

The existing Tailwind setup will provide the utility layer. Build a small set of reusable view partials and CSS tokens for the shadcn/ui-inspired treatment: buttons, badges, cards, inputs, selects, quantity control, step indicator, and alert/validation states. The goal is consistent behavior and styling, not a literal dependency on a React-specific shadcn package.

## Routes and flow

| Route | Purpose |
| --- | --- |
| `/` | Store landing page and featured wines |
| `/wines` | Searchable and filterable catalog |
| `/wines/:id` | Product detail |
| `/cart` | Editable cart |
| `/checkout` | Guest details, delivery, and review |
| `/orders/:id/confirmation` | Simulated order confirmation |

The primary flow is:

1. Visitor opens the home page or catalog.
2. Visitor filters/searches wines and opens a product.
3. Visitor selects quantity and adds the product to the session cart.
4. Visitor reviews or edits the cart and starts checkout.
5. Visitor submits valid contact and delivery information.
6. Visitor reviews the summary and confirms the simulated order.
7. The app clears the cart and shows confirmation.

## Data and validation

The initial catalog should contain enough varied records to make filtering meaningful: red, white, rosé, sparkling, and orange wines across multiple regions and price points. Each record needs a stable identifier, name, producer, type, region, country, vintage, price, stock, tasting notes, pairing, and visual placeholder metadata.

Cart operations must reject unknown products, prevent quantities below one, and cap quantity at available stock. Checkout requires name, email, phone, address, city, postal code, and a delivery method. Invalid form submissions remain on the checkout screen with field-level feedback and preserve entered values.

## Error and empty states

- Empty catalog results explain the active filters and provide a reset action.
- Empty cart includes a direct link back to the catalog.
- Unknown product IDs render a normal not-found page.
- Out-of-stock products are visible but cannot be added.
- Checkout validation is visible, specific, and non-destructive.
- A stale or invalid cart line is ignored safely and does not block the rest of the cart.

## Testing strategy

- Model/unit tests for catalog filtering and cart quantity rules.
- Controller/request tests for catalog, product, cart, checkout validation, and confirmation behavior.
- A system test for the happy path from product detail through confirmation.
- Responsive/manual verification at mobile and desktop widths, including empty states and validation errors.

## Non-goals and future seams

The catalog and order result should be isolated enough that a later iteration can replace local data with persistent records and a real payment/shipping boundary. This iteration should not add those integrations or design their full APIs.
