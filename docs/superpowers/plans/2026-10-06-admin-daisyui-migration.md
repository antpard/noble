# Migración del back office a daisyUI — Plan de implementación

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Migrar todas las vistas `/admin` al lenguaje de componentes daisyUI 5, manteniendo el comportamiento Rails, la autorización admin-only, la identidad visual Noble y el storefront sin cambios.

**Architecture:** Integrar daisyUI mediante su módulo local `.mjs` en la entrada efectiva de Tailwind, activar el tema integrado `autumn` y reemplazar los componentes administrativos por clases daisyUI en partials y vistas ERB. Los atributos `data-admin-*` y clases estructurales mínimas se conservan solo cuando sirven a tests, layout específico o comportamiento responsive.

**Tech Stack:** Rails 8.1, ERB, Turbo, Stimulus, Tailwind CSS 4 vía `tailwindcss-rails`, Propshaft, daisyUI 5, Minitest, Capybara, RuboCop.

**Spec:** `docs/superpowers/specs/2026-10-06-admin-daisyui-design.md`

## Global Constraints

- El alcance se limita a `/admin`; el storefront público no se migra.
- La integración usa el módulo local `app/assets/tailwind/daisyui.mjs`.
- El back office usa el tema integrado `autumn` de daisyUI mediante `data-theme="autumn"`.
- Los componentes visuales del back office son exclusivamente daisyUI; las utilidades Tailwind se reservan para layout, espaciado y responsive.
- No se añade Node, React, Vue ni una SPA.
- Se mantienen rutas, autorización server-side, textos, parámetros de filtros, formularios Rails, Turbo y atributos `data-admin-*`.
- Los controles deben conservar labels accesibles, focus visible y uso responsive a 390, 768 y 1400 píxeles.
- Cada tarea debe terminar con sus tests enfocados y un commit independiente.

## Review Focus

- Resolución de assets `.mjs` y compilación Tailwind en desarrollo y CI: Task 1 añade un smoke test de build y verifica `bin/dev`/`bin/rails tailwindcss:build`.
- Colisión entre daisyUI y reglas históricas de `application.css`: Task 1 y Task 5 verifican ausencia de reglas administrativas antiguas y `git diff --check`.
- Formularios Rails con clases daisyUI sin perder nombres, valores, errores ni métodos HTTP: Tasks 3–4 mantienen assertions de HTML y añaden assertions de componentes.
- Estados vacíos, feedback y estados semánticos en listas sin registros: Tasks 3–4 cubren `alert`, `badge` y el empty state compartido.
- Responsive, foco y overflow en navegación, filtros y listas: Task 5 amplía el system test a 390, 768 y 1400 píxeles.

---

### Task 1: Integración de daisyUI y tema autumn

**Files:**
- Create: `app/assets/tailwind/daisyui.mjs`
- Modify: `app/assets/tailwind/application.css`
- Modify: `app/assets/stylesheets/application.css`
- Modify: `test/system/admin_visual_system_test.rb`
- Test: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Consumes: Tailwind CSS 4 input actual y la guía oficial de instalación de daisyUI para Rails.
- Produces: clases daisyUI compilables y tema `autumn` disponible para las vistas administrativas.

- [ ] **Step 1: Write the failing asset smoke test**

  Añadir un test que visite `/admin` como administrador y compruebe que el shell tiene `data-theme="autumn"`, existe un elemento con clases daisyUI (`btn`, `card` o `badge`) y que la hoja compilada contiene una regla daisyUI esperada. El test debe fallar porque todavía no existe la integración.

- [ ] **Step 2: Run the focused system test to verify it fails**

  Run: `RAILS_ENV=test bin/rails test test/system/admin_visual_system_test.rb`

  Expected: FAIL porque las vistas actuales no contienen componentes daisyUI compilados.

- [ ] **Step 3: Download and register daisyUI modules**

  Descargar la versión actual de `daisyui.mjs` desde el endpoint oficial indicado por la guía, excluir el módulo del source scan y registrar el plugin en `app/assets/tailwind/application.css` con `themes: autumn --default`. Eliminar la entrada/importación duplicada de Tailwind si no participa en la compilación efectiva.

- [ ] **Step 4: Implement the minimal smoke markup**

  Añadir al partial administrativo compartido `data-theme="autumn"` y únicamente las clases mínimas (`navbar`, `btn` o `badge`) necesarias para que el smoke test compruebe la compilación real; no migrar todavía las pantallas completas en esta tarea.

- [ ] **Step 5: Run the focused test and asset build**

  Run: `RAILS_ENV=test bin/rails test test/system/admin_visual_system_test.rb` y `bin/rails tailwindcss:build`.

  Expected: PASS y CSS generado sin errores de resolución de plugin.

- [ ] **Step 6: Commit**

  ```bash
  git add app/assets/tailwind app/assets/stylesheets/application.css test/system/admin_visual_system_test.rb
  git commit -m "build: add daisyui to admin assets"
  ```

### Task 2: Shell, navegación y componentes administrativos compartidos

**Files:**
- Modify: `app/views/admin/_shell.html.erb`
- Modify: `app/views/admin/_page_header.html.erb`
- Modify: `app/views/admin/_status_badge.html.erb`
- Modify: `app/views/admin/_empty_state.html.erb`
- Modify: `app/views/layouts/application.html.erb`
- Modify: `app/assets/stylesheets/admin.css`
- Modify: `test/system/admin_visual_system_test.rb`
- Test: `test/controllers/admin/dashboard_controller_test.rb`

**Interfaces:**
- Consumes: tema y plugins producidos por Task 1.
- Produces: shell admin con `navbar/menu`, encabezado, `badge`, `alert` y empty state reutilizables.

- [ ] **Step 1: Write failing shared-component assertions**

  Ampliar los tests para exigir en dashboard: `[data-admin-nav].menu`, `[data-admin-page-header]`, `[data-admin-status-badge].badge`, y feedback administrativo con clase `alert`. Mantener la assertion de un único `h1`.

- [ ] **Step 2: Run the focused tests to verify failure**

  Run: `RAILS_ENV=test bin/rails test test/controllers/admin/dashboard_controller_test.rb test/system/admin_visual_system_test.rb`

  Expected: FAIL porque el shell todavía usa las clases CSS propias anteriores.

- [ ] **Step 3: Rewrite the shared partials with daisyUI markup**

  Convertir navegación, encabezado, badges, empty state y flashes a clases daisyUI, manteniendo los textos, rutas, atributos ARIA, `data-admin-*` y local assigns existentes. Usar wrappers de layout Tailwind solo donde el componente no resuelva el layout.

- [ ] **Step 4: Remove superseded shared CSS**

  Eliminar de `admin.css` las reglas de forma/color que duplican `navbar`, `menu`, `badge`, `alert`, `card` y controles daisyUI; conservar únicamente variables Noble, layout de shell, responsive y reglas de foco necesarias.

- [ ] **Step 5: Run focused tests**

  Run: `RAILS_ENV=test bin/rails test test/controllers/admin/dashboard_controller_test.rb test/system/admin_visual_system_test.rb` y `bin/rubocop`.

  Expected: PASS, sin offenses.

- [ ] **Step 6: Commit**

  ```bash
  git add app/views/admin app/views/layouts/application.html.erb app/assets/stylesheets/admin.css test/controllers/admin/dashboard_controller_test.rb test/system/admin_visual_system_test.rb
  git commit -m "style: add daisyui admin shell components"
  ```

### Task 3: Dashboard y catálogo de vinos

**Files:**
- Modify: `app/views/admin/dashboard/show.html.erb`
- Modify: `app/views/admin/wines/index.html.erb`
- Modify: `app/views/admin/wines/_form.html.erb`
- Modify: `app/views/admin/wines/_stock_form.html.erb`
- Modify: `app/views/admin/wines/new.html.erb`
- Modify: `app/views/admin/wines/edit.html.erb`
- Modify: `app/assets/stylesheets/admin.css`
- Modify: `test/controllers/admin/wines_controller_test.rb`
- Modify: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Consumes: componentes compartidos de Task 2.
- Produces: dashboard y catálogo de vinos con `stats`, `card`, `table`/lista, `input`, `select`, `checkbox`, `btn`, `badge` y `alert` daisyUI.

- [ ] **Step 1: Write failing component assertions**

  Añadir assertions para `stats`, `stat`, `card`, `input`, `select`, `btn`, `badge` y el empty state daisyUI en las vistas correspondientes, conservando assertions de nombres, filtros, stock y acciones.

- [ ] **Step 2: Run focused tests to verify failure**

  Run: `RAILS_ENV=test bin/rails test test/controllers/admin/dashboard_controller_test.rb test/controllers/admin/wines_controller_test.rb test/system/admin_visual_system_test.rb`

  Expected: FAIL por ausencia de las clases de daisyUI.

- [ ] **Step 3: Rewrite dashboard and wine templates**

  Migrar métricas a `stats`, paneles y formularios a `card`, controles Rails a clases daisyUI equivalentes, filas de catálogo a una estructura responsive consistente y estados a badges semánticos. Preservar exactamente los nombres de campo y métodos de envío actuales.

- [ ] **Step 4: Remove wine-specific legacy component rules**

  Eliminar las reglas antiguas de `.admin-wine-row`, `.admin-bulk-actions`, `.admin-dashboard-*`, `.admin-form-grid` y filtros que ya sean sustituidas por clases Tailwind/daisyUI; conservar solo una regla de layout si una interacción responsive la necesita.

- [ ] **Step 5: Run focused tests**

  Run: `RAILS_ENV=test bin/rails test test/controllers/admin/dashboard_controller_test.rb test/controllers/admin/wines_controller_test.rb test/system/admin_visual_system_test.rb` y `bin/rubocop`.

  Expected: PASS sin cambios en autorización, stock o CRUD.

- [ ] **Step 6: Commit**

  ```bash
  git add app/views/admin/dashboard app/views/admin/wines app/assets/stylesheets/admin.css test/controllers/admin/wines_controller_test.rb test/system/admin_visual_system_test.rb
  git commit -m "style: migrate admin dashboard and wines to daisyui"
  ```

### Task 4: Pedidos, actividad y detalle de pedido

**Files:**
- Modify: `app/views/admin/orders/index.html.erb`
- Modify: `app/views/admin/orders/show.html.erb`
- Modify: `app/views/admin/audit_events/index.html.erb`
- Modify: `app/views/admin/_audit_history.html.erb`
- Modify: `app/assets/stylesheets/admin.css`
- Modify: `test/controllers/admin/orders_controller_test.rb`
- Modify: `test/controllers/admin/audit_events_controller_test.rb`
- Modify: `test/system/admin_visual_system_test.rb`

**Interfaces:**
- Consumes: shell y componentes de Task 2, patrones de catálogo de Task 3.
- Produces: pedidos y actividad con filtros, listas, detalle, historial y paginación en componentes daisyUI equivalentes.

- [ ] **Step 1: Write failing component assertions**

  Añadir assertions para `table`/`card`, `input`, `select`, `btn`, `badge`, `join`/paginación y `alert`/empty state en pedidos y actividad.

- [ ] **Step 2: Run focused tests to verify failure**

  Run: `RAILS_ENV=test bin/rails test test/controllers/admin/orders_controller_test.rb test/controllers/admin/audit_events_controller_test.rb test/system/admin_visual_system_test.rb`

  Expected: FAIL por markup anterior.

- [ ] **Step 3: Rewrite order and activity templates**

  Migrar filtros a controles daisyUI homogéneos, resultados a una tabla o lista responsive única, estados a badges, exportación y navegación a botones, detalle e historial a cards/tables. Mantener export CSV, actualización de estado, filtros, paginación y auditoría sin cambiar controladores.

- [ ] **Step 4: Remove remaining legacy order/activity rules**

  Retirar reglas de `.admin-list-actions`, `.admin-pagination`, `.admin-history` y filtros/orders/audit que queden duplicadas, manteniendo solo layout responsive imprescindible.

- [ ] **Step 5: Run focused tests**

  Run: `RAILS_ENV=test bin/rails test test/controllers/admin/orders_controller_test.rb test/controllers/admin/audit_events_controller_test.rb test/system/admin_visual_system_test.rb` y `bin/rubocop`.

  Expected: PASS con 0 fallos y sin offenses.

- [ ] **Step 6: Commit**

  ```bash
  git add app/views/admin/orders app/views/admin/audit_events app/views/admin/_audit_history.html.erb app/assets/stylesheets/admin.css test/controllers/admin/orders_controller_test.rb test/controllers/admin/audit_events_controller_test.rb test/system/admin_visual_system_test.rb
  git commit -m "style: migrate admin orders and activity to daisyui"
  ```

### Task 5: Limpieza, responsive y verificación completa

**Files:**
- Modify: `app/assets/stylesheets/application.css`
- Modify: `app/assets/stylesheets/admin.css`
- Modify: `test/system/admin_visual_system_test.rb`
- Modify: `docs/mvp-status.md`

**Interfaces:**
- Consumes: todas las vistas migradas de Tasks 1–4.
- Produces: hoja administrativa sin duplicados, cobertura responsive final y documentación actualizada.

- [ ] **Step 1: Write failing cleanup/responsive assertions**

  Añadir cobertura para que las cuatro rutas administrativas expongan componentes daisyUI, no tengan overflow a 390/768/1400 píxeles, mantengan foco visible y no dependan de las clases administrativas antiguas para controles principales.

- [ ] **Step 2: Run the final system tests to verify any missing coverage**

  Run: `RAILS_ENV=test bin/rails test test/system/admin_visual_system_test.rb`

  Expected: FAIL en cualquier vista que conserve markup o layout anterior.

- [ ] **Step 3: Remove duplicate admin CSS and finalize responsive rules**

  Eliminar por completo las reglas CSS administrativas propias y retirar la importación de `admin.css`; verificar que el storefront conserva sus estilos y que el admin funciona solo con daisyUI y utilidades Tailwind en el HTML.

- [ ] **Step 4: Update documentation**

  Actualizar `docs/mvp-status.md` para documentar daisyUI, el tema Noble y el alcance exclusivo del back office.

- [ ] **Step 5: Run complete verification**

  Run: `git diff --check`, `bin/ci`.

  Expected: RuboCop, audits, Brakeman, 157+ Rails tests, system tests, seeds y compilación de assets pasan sin errores.

- [ ] **Step 6: Commit**

  ```bash
  git add app/assets/stylesheets/application.css app/assets/stylesheets/admin.css test/system/admin_visual_system_test.rb docs/mvp-status.md
  git commit -m "style: finish daisyui admin migration"
  ```

## Final review

After Task 5, inspect the complete branch diff against the worktree base, verify that no storefront templates or controllers changed, run `git status --short`, and perform a final self-review or fresh reviewer review before claiming completion.
