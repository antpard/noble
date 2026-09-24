# Account Settings Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or **superpowers:executing-plans** to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Permitir que usuarios autenticados editen sus datos, cambien su contraseña y gestionen sus sesiones activas de forma segura.

**Architecture:** Extender `AccountController` para perfil y sesiones, y `PasswordsController` para el cambio autenticado de contraseña. Todas las acciones usan `Current.user` y `Current.session`; las consultas y mutaciones se restringen por `user_id` implícito, manteniendo el concern de autenticación de Rails.

**Tech Stack:** Rails 8.1.3.1, Active Record, bcrypt, ERB, Turbo/Stimulus, Tailwind, Minitest, Capybara, RuboCop y Brakeman.

**Spec:** `docs/superpowers/specs/2026-09-24-account-settings-design.md`

## Global Constraints

- No añadir verificación de email, 2FA, passkeys, OAuth ni autenticación social.
- La cuenta seguirá protegida por `require_authentication`.
- Ninguna acción aceptará un `user_id` desde parámetros.
- Una sesión ajena no podrá mostrarse, modificarse ni revocarse.
- El cambio de contraseña conservará la sesión actual y revocará las demás.
- Las vistas mantendrán el diseño visual unificado de Noble y funcionarán a 390×844.

## Review Focus

- Email con mayúsculas, espacios o duplicado: se normaliza y se rechaza de forma visible sin perder el formulario; Task 1.
- Contraseña actual incorrecta: no se cambia la contraseña ni se destruyen sesiones; Task 2.
- Sesión ajena en una URL manipulada: no se destruye ni se revela; Task 3.
- Revocación masiva: conserva exactamente la sesión actual y elimina solo las demás; Task 3.
- Formulario de cuenta largo en móvil: sigue cabiendo sin overflow y conserva controles accesibles; Task 4.

---

### Task 1: Account profile editing

**Files:**
- Create: `app/views/account/edit.html.erb`
- Modify: `app/controllers/account_controller.rb`, `config/routes.rb`
- Test: `test/controllers/account_controller_test.rb`, `test/models/user_test.rb`

**Interfaces:**
- Consumes: `Current.user`, `User#name`, `User#email_address` y `User#phone`.
- Produces: `edit_account_path`, `PATCH account_path` y una cuenta que conserva datos válidos actualizados.

- [x] **Step 1: Write the failing tests**

  Añadir tests que comprueben: anónimo en `edit_account_path` redirige a login; usuario autenticado ve inputs con sus valores; actualización válida normaliza el email y redirige a `account_path`; email duplicado responde 422 y mantiene nombre/teléfono introducidos; parámetros ajenos como `user_id` no alteran otra cuenta.

- [x] **Step 2: Run the tests to verify RED**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/account_controller_test.rb test/models/user_test.rb`

  Expected: FAIL because `edit_account_path`, `AccountController#edit/update` and the edit view do not exist.

- [x] **Step 3: Implement the profile endpoints**

  Añadir `edit` y `update` en `AccountController`, usando `Current.user.update(account_params)` y `params.expect(user: %i[name email_address phone])`; renderizar `edit` con `:unprocessable_entity` si falla. Añadir `get "account/edit"` y `patch "account"`.

- [x] **Step 4: Build the unified profile form**

  Crear una vista `auth-card`/`auth-form` con campos etiquetados para nombre, email y teléfono, errores `form-errors`, enlace de vuelta a cuenta y botón `Save changes`. No añadir campos de contraseña al mismo formulario.

- [x] **Step 5: Run the focused tests to verify GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/account_controller_test.rb test/models/user_test.rb`

  Expected: PASS, incluyendo normalización, duplicados y protección contra parámetros de otra cuenta.

### Task 2: Authenticated password change

**Files:**
- Modify: `app/controllers/passwords_controller.rb`, `config/routes.rb`, `app/views/account/show.html.erb`
- Create: `app/views/passwords/edit_authenticated.html.erb`
- Test: `test/controllers/passwords_controller_test.rb`, `test/controllers/account_controller_test.rb`

**Interfaces:**
- Consumes: `Current.user`, `Current.session`, `User#authenticate` y las sesiones persistidas.
- Produces: `edit_account_password_path`, `PATCH account_password_path` y cambio de contraseña con invalidación selectiva de sesiones.

- [x] **Step 1: Write the failing tests**

  Añadir tests para: acceso anónimo redirigido; formulario autenticado; contraseña actual correcta y nueva confirmada actualizan `password_digest`; la sesión actual sigue funcionando; sesiones anteriores se eliminan; contraseña actual incorrecta y confirmación distinta responden 422 sin cambiar digest ni sesiones.

- [x] **Step 2: Run the tests to verify RED**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/passwords_controller_test.rb test/controllers/account_controller_test.rb`

  Expected: FAIL because the authenticated password routes/actions and view do not exist.

- [x] **Step 3: Implement authenticated password actions**

  Añadir `edit_authenticated` y `update_authenticated` con `before_action :require_authentication` explícito si la acción sigue dentro de `PasswordsController`. Comprobar `Current.user.authenticate(params[:current_password])`; asignar solo `password` y `password_confirmation`; en éxito guardar y ejecutar `Current.user.sessions.where.not(id: Current.session.id).destroy_all`; en error renderizar el formulario con `:unprocessable_entity` y un mensaje genérico.

- [x] **Step 4: Add routes and account link**

  Añadir `get "account/password/edit"` y `patch "account/password"`; incorporar en la página de cuenta un enlace `Change password` que no exponga tokens ni la contraseña actual.

- [x] **Step 5: Run the focused tests to verify GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/passwords_controller_test.rb test/controllers/account_controller_test.rb`

  Expected: PASS con sesión actual conservada y sesiones antiguas revocadas.

### Task 3: Active session management

**Files:**
- Modify: `app/controllers/account_controller.rb`, `config/routes.rb`, `app/views/account/show.html.erb`
- Create: `app/views/account/sessions.html.erb`
- Test: `test/controllers/account_controller_test.rb`, `test/models/session_test.rb`

**Interfaces:**
- Consumes: `Current.user.sessions`, `Current.session.id`, `Session#user_agent`, `Session#ip_address` y `updated_at`.
- Produces: `account_sessions_path`, `DELETE account_session_path(id)` y `DELETE account_other_sessions_path`.

- [x] **Step 1: Write the failing tests**

  Crear varias sesiones para dos usuarios y probar que la página muestra solo las del usuario actual, etiqueta la sesión actual y presenta navegador/IP/última actividad. Probar que destruir una sesión propia elimina solo esa sesión; una sesión ajena responde 404 y permanece; destruir otras elimina todas salvo `Current.session`.

- [x] **Step 2: Run the tests to verify RED**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/account_controller_test.rb test/models/session_test.rb`

  Expected: FAIL because session management routes, actions, view and model tests do not exist.

- [x] **Step 3: Implement scoped session actions**

  Añadir `sessions`, `destroy_session` y `destroy_other_sessions` en `AccountController`. Cargar sesiones con `Current.user.sessions.order(updated_at: :desc)`. Para una sesión individual usar `Current.user.sessions.find(params[:id])`; si no existe responder `head :not_found`. Para la acción masiva usar `where.not(id: Current.session.id).delete_all` y redirigir con notice.

- [x] **Step 4: Build the sessions UI**

  Crear una lista responsive con una tarjeta por sesión, etiquetas legibles y fecha formateada; marcar la sesión actual; mostrar botones `Revoke` solo en sesiones distintas; añadir `Sign out other sessions` como `DELETE`; mantener enlaces a cuenta y diseño Noble.

- [x] **Step 5: Run the focused tests to verify GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/account_controller_test.rb test/models/session_test.rb`

  Expected: PASS con aislamiento completo entre usuarios y sesión actual conservada.

### Task 4: Responsive UI and full verification

**Files:**
- Modify: `app/assets/stylesheets/application.css`, `app/views/account/show.html.erb`
- Create/modify: `test/system/account_settings_test.rb`
- Test: suite completa, system tests móviles, RuboCop y Brakeman.

**Interfaces:**
- Consumes: todos los endpoints y vistas de Tasks 1–3.
- Produces: evidencia final de comportamiento, seguridad y layout móvil.

- [x] **Step 1: Write mobile system tests**

  A 390×844 visitar edición de cuenta, cambio de contraseña, sesiones activas y cuenta; comprobar ausencia de overflow horizontal, formulario visible y botones accionables.

- [x] **Step 2: Run mobile tests to verify RED or expose layout gaps**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/system/account_settings_test.rb`

  Expected: FAIL until the responsive views and styles are present.

- [x] **Step 3: Implement responsive styling**

  Reutilizar `.auth-card`, `.auth-form`, `.form-panel`, `.input`, `.button` y `.form-errors`; añadir solo reglas específicas para listas de sesiones y acciones compactas. A 390px las columnas pasan a una sola y ningún control excede el viewport.

- [x] **Step 4: Run mobile tests in GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/system/account_settings_test.rb`

  Expected: PASS sin overflow.

- [x] **Step 5: Run the complete verification suite**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test && bin/rubocop && bin/brakeman --no-pager && git diff --check`

  Expected: 0 test failures, 0 RuboCop offenses, 0 Brakeman warnings and clean diff formatting.
