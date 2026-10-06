# Noble Storefront Autumn Redesign

## Outcome

Rewrite Noble's public wine-store experience as a clear, accessible, responsive boutique shop using daisyUI 5 and its built-in `autumn` theme. Preserve Rails-rendered ERB, the existing catalogue and purchase rules, and the current English storefront copy. Use Hotwire (Turbo and Stimulus) for progressive interactions, and show realistic product photography for the demo wines.

Success means a customer can discover and compare wines, understand a bottle, manage a cart, complete the simulated checkout, and access their account on desktop and mobile, with clear keyboard and assistive-technology behavior.

## Approved direction

Use a warm editorial boutique style consistent with Noble's existing brand. daisyUI supplies the visual language for navigation, cards, controls, status badges, alerts, and checkout steps. Tailwind utilities provide responsive layout and spacing. The `autumn` theme applies across the public storefront. Keep the admin's existing shell and visual system separate; add only the wine-photo upload field to its existing wine form.

The existing application supports English storefront text. All rewritten customer-facing copy remains in English.

## Scope

### Included

- Storefront home and featured wines.
- Wine catalogue, current search and filter options, result count, and empty state.
- Wine detail and related-wine sections.
- Cart, including quantity edits, removal, unavailable-item recovery, and summary.
- Checkout form, delivery choice, validation feedback, simulated order creation, confirmation, and order lookup.
- Public account, registration, sign-in, password recovery, account settings, order history, and session management screens that use the customer-facing layout.
- Shared public navigation, flash feedback, footer, and reusable storefront view partials.
- Realistic local demo photography attached to seeded wine records and an upload control in the existing admin wine form.
- Responsive layouts and accessible focus, labels, errors, status announcements, and image alternatives.

### Excluded

- Changes to admin navigation, dashboard, catalogue presentation, order management, or audit pages beyond adding the photo control to the existing wine form.
- Changes to authentication, authorization, cart quantity, stock, order, or simulated-checkout business rules.
- Real payments, email, shipping integrations, taxes, or inventory synchronization.
- A JavaScript SPA, a new frontend framework, or a new asset toolchain.

## Existing context and constraints

- Rails 8.1 with ERB, Import Maps, Turbo Rails, Stimulus, Tailwind CSS 4, daisyUI 5, Propshaft, and Active Storage.
- The compiled daisyUI setup already enables `autumn` as the default theme, but the public application layout currently applies it only to admin pages.
- Public wine records live in PostgreSQL. Catalogue search/filter behavior and session-backed cart operations are implemented in Rails.
- Checkout requires an authenticated user and creates a simulated order. Preserve this behavior and the existing registration and account flows.
- Active Storage uses local disk in production, and the deployment mounts `/rails/storage` persistently.
- The current visual layer is concentrated in `app/assets/stylesheets/application.css` and includes custom CSS bottle illustrations; replace these storefront-specific visual patterns with daisyUI components and responsive Tailwind layout.

## Visual system and components

Apply `data-theme="autumn"` to the public document root so native form controls, surfaces, and daisyUI components share the theme. Use semantic theme colors and maintain readable contrast. Avoid reintroducing the old fixed cream/burgundy palette as a competing system.

Use current daisyUI components for the relevant visual roles:

- `navbar` and `menu` for the shared site header and responsive navigation.
- `hero` or a tailored responsive grid for the home introduction and editorial photo.
- `card` for wine items, content groups, empty states, and account/order summaries.
- `btn`, `input`, `select`, `fieldset`, and `label` for navigation actions, catalogue controls, quantity editing, and forms.
- `badge` for wine type and stock availability.
- `alert` for flash feedback, unavailable stock, validation, and recoverable errors.
- `steps` for checkout progress and order state where the existing state model supports it.

Tailwind utilities are allowed for grid/flex composition, spacing, sizing, and responsive variants. Do not create a parallel custom component styling system in CSS. Keep semantic `data-*` hooks needed by Rails responses and existing automation independent of styling.

## Screen structure

### Shared shell

- One public `navbar` with the Noble home link, catalogue navigation, account actions, and cart quantity.
- A Stimulus-controlled mobile menu with an accessible name, `aria-expanded`, keyboard operation, and clear close behavior.
- Flash notices and alerts announced with appropriate live roles.
- A restrained footer with the store identity and existing brand message.
- A skip link and a single main landmark around page content.

### Home

- Editorial introduction with one `h1`, short supporting copy, a prominent collection action, and a realistic wine/table photograph.
- A featured-wine section using the shared wine-card partial and a direct link to all wines.
- A short producer/selection story section retained from the current page.

### Catalogue

- Search and the existing type, region, maximum-price, availability, and sort controls.
- Query parameters remain canonical in the URL and are validated against current server-side options.
- On desktop, controls appear as a compact filter area above results. On mobile, filters open in an accessible compact panel with explicit Apply and Clear actions.
- Results render in a responsive grid. Cards show a realistic wine photo, name, producer, type, region, vintage, price, and textual availability. Empty results explain the state and offer a reset.
- Result count is announced politely when the result frame changes.

### Wine detail

- Desktop two-column composition with bottle photo and purchase/details content; mobile stacks the photo before product information.
- Preserve product structured data, tasting notes, producer, region/country, vintage, wine type, pairing, occasion, price, and stock state.
- Quantity and add-to-cart controls remain clearly labeled. Out-of-stock wines cannot be added.
- Related wines reuse the same photo-backed wine-card component.

### Cart and checkout

- Cart rows use the attached wine photo, product identity, editable quantity, remove action, line total, and an order summary.
- Empty-cart and stale/unavailable-item states retain clear recovery paths. Unavailable products prevent checkout until resolved.
- Desktop summary can remain visually associated with cart lines; on mobile it follows the lines in reading order and has no fixed/sticky overlay.
- Checkout retains customer, address, and delivery fields, saved account details, server-side validation, error summary, and order review.
- Checkout progress is conveyed with text as well as visual state. The order summary remains visible without obscuring the form on narrow screens.
- Confirmation retains the order reference, simulated-order explanation, status timeline, items, subtotal, delivery method, and order-lookup path.

### Account and authentication

Reuse the public form/card patterns for account overview, order history, profile editing, active sessions, registration, sign-in, password reset, and password change. Keep all existing route behavior, authorization, and messages. The account views currently contain a mix of legacy gray utilities and storefront classes; migrate them to the same autumn semantic colors and daisyUI controls.

## Photography and storage

- Add `has_one_attached :photo` to `Wine` using the existing Active Storage installation.
- Prepare one locally stored, photorealistic product image for each seeded demo wine. Use a consistent, natural editorial studio style with bottle shapes and wine colors appropriate to the wine type; avoid dependence on remote image hosts and avoid generated label text being used to convey product facts.
- Attach those image files idempotently from the seed workflow. Store source assets in the repository and use Active Storage variants for catalogue and detail dimensions.
- Add an image upload control and current-photo preview to the existing admin wine form. Keep it in the current form/layout and preserve existing authorization.
- Validate uploads server-side for supported image content types and a bounded file size. Surface validation errors beside the upload field.
- Include meaningful alt text based on the wine identity; avoid repeating nearby text when the image is decorative within a linked card. Provide a local fallback image for records without an attachment.
- Confirm generated variants use the existing image-processing dependency and persistent production storage mount.

## Hotwire behavior and data flow

- Turbo Drive handles ordinary navigation and form redirects.
- Catalogue filtering remains a GET flow with query parameters. Put the result count, empty state, and wine cards inside a Turbo Frame. Stimulus may submit the filter form on deliberate Apply/change interactions, but the server response and URL remain authoritative and usable without JavaScript.
- Add/update/remove cart actions retain HTML redirects and also respond to Turbo Stream requests. Replace the affected cart-line/list, subtotal, header count, and feedback targets from server-rendered partials. The request must use the same `Cart` model and stock checks as the HTML path.
- Turbo Stream responses announce changes through a dedicated live region. Preserve focus sensibly after removing a cart row or replacing a frame.
- Stimulus is limited to local interface state such as opening/closing the mobile menu and catalogue filter panel. Do not duplicate stock, price, or cart totals in client state.
- Checkout remains a Rails form and server transaction. Turbo submits normally; successful submission redirects to confirmation and invalid submission renders the same form with values/errors preserved.

## Accessibility and responsive acceptance

- Use landmarks, a skip link, one descriptive `h1`, hierarchical headings, semantic lists/definitions, and accessible names for icon-only controls.
- All fields have associated labels, autocomplete values where applicable, and error descriptions. Error summaries are announced and link to affected inputs where feasible.
- Keyboard users can open and close navigation/filter panels, reach all controls, identify focus, and continue after Turbo replacement.
- Do not communicate wine availability, current steps, or order status by color alone.
- Respect reduced-motion preferences and preserve zoom/reflow without horizontal page overflow.
- Use comfortable touch targets and responsive ordering. At small widths, product cards may use a two-column grid only where text remains legible; collapse to one column when content width requires it.
- Review representative public routes at narrow mobile, tablet, and desktop widths, including empty, validation, and unavailable-stock states.

## Error and empty states

- No catalogue results: explain no matches and provide one clear action to clear filters.
- Missing wine photo: render the local fallback with appropriate alt treatment.
- Invalid photo: retain the previous attachment, show a field-level server validation message, and preserve the other form values.
- Invalid or unavailable cart line: explain the stock issue, offer removal or browsing, recalculate from current server data, and keep checkout blocked until valid.
- Invalid checkout: preserve entered values, announce a summary, and identify the fields to fix.
- Turbo failure or unsupported response: normal HTML form/link behavior remains available; do not leave controls in an indefinite loading state.
- Signed-out checkout continues through the existing authentication redirect and return-to-checkout behavior.

## Acceptance criteria

1. Every customer-facing storefront, cart, checkout, order, and account page uses the `autumn` theme and the shared public shell.
2. Storefront product illustrations are replaced by realistic photo assets for seeded wines, with a usable fallback and accessible image alternatives.
3. The admin wine form can attach/replace a validated photo while admin navigation and other admin pages remain visually unchanged.
4. Catalogue search, filters, sort, availability, result count, and clear-filter behavior remain correct and URL-addressable.
5. Cart add, update, remove, stale-stock handling, header quantity, subtotal, and checkout gating remain consistent across HTML and Turbo Stream requests.
6. Checkout, authentication, account, simulated order, and order lookup business rules remain intact.
7. Layouts reflow at mobile, tablet, and desktop widths with clear reading order, visible focus, accessible controls, and no page-level horizontal overflow.
8. daisyUI components provide interactive and surface styling; custom CSS is limited to cases that cannot be expressed with daisyUI and layout utilities.
9. The implementation receives manual visual and accessibility review against the representative states above. This design does not authorize adding or running automated tests.

## Risks and implementation notes

- Active Storage generated variants require a working image-processing library and the persistent `/rails/storage` volume in deployment. Verify local and production variant behavior before release.
- Image assets must be generated and committed locally so the demo catalogue does not depend on third-party availability.
- Replacing global storefront CSS can expose account pages or controls that currently depend on the old global rules. Migrate every included public view in the same visual system and keep admin assets/layout isolated.
- Turbo Stream cart updates need stable DOM targets shared by the header and cart view; HTML redirects must remain a complete fallback.
- Preserve existing funnel tracking and SEO metadata/structured product data while changing markup.
