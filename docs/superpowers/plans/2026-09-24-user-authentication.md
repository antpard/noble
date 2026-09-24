# User Authentication Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Añadir registro público, autenticación basada en sesiones Rails, recuperación de contraseña y una cuenta privada sin eliminar el checkout de invitado.

**Architecture:** Usar el generador oficial de autenticación de Rails 8.1 para `User`, `Session`, sesiones persistidas, login, logout y recuperación de contraseña. Añadir el registro y la cuenta de Noble siguiendo Rails MVC; asociar opcionalmente cada pedido a `Current.user`, manteniendo `NULL` para pedidos invitados.

**Tech Stack:** Rails 8.1.3.1, Ruby, PostgreSQL, Active Record, bcrypt, ERB, Turbo/Stimulus, Tailwind, Minitest, RuboCop y Brakeman.

**Spec:** `docs/superpowers/specs/2026-09-24-user-authentication-design.md`

## Global Constraints

- El catálogo y el carrito de invitado seguirán disponibles; `/checkout` exigirá autenticación.
- No introducir Devise, OAuth, autenticación social, 2FA ni verificación obligatoria de email.
- Las contraseñas se gestionarán con `has_secure_password` y bcrypt; nunca se almacenarán en claro.
- Los pedidos tendrán asociación nullable con usuarios y los pedidos existentes seguirán siendo válidos.
- Las cuentas privadas solo consultarán datos mediante `Current.user`; no se aceptará `user_id` desde parámetros.
- Mantener ERB, Turbo/Stimulus y Tailwind; no introducir una SPA.

## Review Focus

- Email con mayúsculas o espacios: se normaliza antes de validar y autenticar; lo cubre Task 2.
- Email duplicado con variación de mayúsculas: se rechaza por validación y restricción única; lo cubre Task 2.
- Password demasiado corta, confirmación distinta o demasiado larga: el formulario conserva errores sin crear usuario; lo cubre Task 2.
- Usuario autenticado intentando acceder al pedido de otro: la cuenta solo devuelve los pedidos propios; lo cubre Task 4.
- Visitante anónimo en `/checkout`: vuelve a login y conserva el destino para regresar tras autenticarse; lo cubre Task 5.

---

### Task 1: Rails authentication foundation

**Files:**
- Create/modify: archivos generados por `bin/rails generate authentication` (`app/models/user.rb`, `app/models/session.rb`, `app/models/current.rb`, `app/controllers/concerns/authentication.rb`, controladores, vistas, mailer, migraciones y `config/routes.rb`)
- Modify: `Gemfile`, `Gemfile.lock`, `app/controllers/application_controller.rb`
- Test: `test/controllers/sessions_controller_test.rb`, `test/controllers/passwords_controller_test.rb`, `test/models/user_test.rb`

**Interfaces:**
- Consumes: convenciones oficiales de Rails 8.1 para `User.authenticate_by`, `Current.user`, `authenticated?` y `require_authentication`.
- Produces: `User`, `Session`, `Current.user`, login/logout y recuperación de contraseña utilizables por las tareas siguientes.

- [ ] **Step 1: Escribir pruebas de comportamiento que inicialmente no tienen las rutas ni modelos**

  Añadir pruebas que expresen: `GET new_session_path` responde 200 y muestra email/password; credenciales válidas crean una sesión y redirigen; `DELETE session_path` cierra sesión; `GET new_password_path` responde 200. Crear el test de modelo que espera que un usuario válido pueda autenticar su contraseña.

- [ ] **Step 2: Ejecutar las pruebas para confirmar RED**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/sessions_controller_test.rb test/controllers/passwords_controller_test.rb test/models/user_test.rb`

  Expected: FAIL porque aún no existen las rutas/modelos del sistema de autenticación.

- [ ] **Step 3: Generar el sistema oficial de autenticación y resolver dependencias**

  Run: `bin/rails generate authentication`

  Revisar el diff generado y conservar el diseño de Rails: `email_address`, `password_digest`, `sessions`, metadatos de sesión, concern de autenticación y mailer de reset. Ejecutar `bundle install` solo si el generador añadió `bcrypt` al `Gemfile` y el lockfile lo requiere. No sustituir el generador por Devise.

- [ ] **Step 4: Migrar y conectar el concern al controlador base**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails db:migrate`

  Confirmar que `ApplicationController` incluye el concern generado y que no se sobrescriben las opciones existentes de navegador/importmap.

- [ ] **Step 5: Ejecutar las pruebas base en GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/sessions_controller_test.rb test/controllers/passwords_controller_test.rb test/models/user_test.rb`

  Expected: PASS para login, logout, modelo y página inicial de recuperación.

### Task 2: Public registration

**Files:**
- Create: `app/controllers/users_controller.rb`, `app/views/users/new.html.erb`
- Create: `db/migrate/<timestamp>_add_name_to_users.rb`
- Modify: `app/models/user.rb`, `config/routes.rb`
- Test: `test/controllers/users_controller_test.rb`, `test/models/user_test.rb`

**Interfaces:**
- Consumes: `User` y helpers de sesión producidos por Task 1.
- Produces: `new_user_path`, `users_path` POST y un usuario autenticado tras un registro válido.

- [ ] **Step 1: Escribir pruebas RED para validación y registro**

  Cubrir `GET new_user_path`; registro válido con `email_address`, `name`, `password` y `password_confirmation` crea un usuario y redirige a `account_path`; email con espacios/mayúsculas queda normalizado; email duplicado, nombre vacío, password corta y confirmación distinta responden 422, muestran errores y no crean otra cuenta.

- [ ] **Step 2: Ejecutar solo el test de registro**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/users_controller_test.rb`

  Expected: FAIL porque no existe la ruta/controlador de registro ni `name` en el esquema.

- [ ] **Step 3: Implementar el modelo y migración mínima**

  Añadir `name` no nulo a `users`, normalizar `email_address` con `normalizes`, validar presencia de nombre, formato razonable de email, unicidad sensible a mayúsculas y password de al menos 8 caracteres. Añadir un índice único compatible con el email normalizado. Mantener las validaciones automáticas de `has_secure_password`, incluyendo el límite de 72 bytes.

- [ ] **Step 4: Implementar UsersController y rutas**

  Definir `new` y `create`; permitir únicamente `name`, `email_address`, `password` y `password_confirmation`; crear sesión con el helper generado cuando `save` sea correcto; renderizar `new` con `:unprocessable_entity` cuando falle. La pantalla debe enlazar a `new_session_path` y conservar el estilo visual existente.

- [ ] **Step 5: Ejecutar pruebas de registro en GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails db:migrate test test/models/user_test.rb test/controllers/users_controller_test.rb`

  Expected: PASS, incluida la normalización y la ausencia de creación ante entradas inválidas.

### Task 3: Account page and navigation

**Files:**
- Create: `app/controllers/account_controller.rb`, `app/views/account/show.html.erb`
- Modify: `config/routes.rb`, `app/views/shared/_site_header.html.erb`, `app/models/user.rb`
- Test: `test/controllers/account_controller_test.rb`, `test/controllers/sessions_controller_test.rb`

**Interfaces:**
- Consumes: `Current.user`, `require_authentication`, `authenticated?` y `User#orders`.
- Produces: `account_path` autenticado, enlaces de acceso/registro y botón de logout.

- [ ] **Step 1: Escribir pruebas RED de acceso y navegación**

  Verificar que un anónimo al pedir `/account` es redirigido a `new_session_path` y que un usuario autenticado recibe 200, su nombre y únicamente su lista de pedidos. Verificar que la cabecera muestra “Sign in”/“Create account” para anónimos y cuenta/logout para autenticados.

- [ ] **Step 2: Ejecutar las pruebas para confirmar RED**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/account_controller_test.rb`

  Expected: FAIL porque `/account` y la asociación `User#orders` aún no existen.

- [ ] **Step 3: Implementar cuenta y asociación**

  Añadir `has_many :orders` en `User` y `belongs_to :user, optional: true` en `Order`. Crear `AccountController#show` con `before_action :require_authentication` y cargar `Current.user.orders.includes(:items).order(created_at: :desc)`. Añadir la ruta `GET /account`.

- [ ] **Step 4: Actualizar la cabecera sin romper el carrito**

  Mostrar enlaces condicionales con `authenticated?`; conservar el contador de carrito basado en sesión para ambos estados; usar `button_to session_path, method: :delete` para logout y no un enlace GET.

- [ ] **Step 5: Ejecutar pruebas de cuenta en GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/account_controller_test.rb test/controllers/sessions_controller_test.rb`

  Expected: PASS y ninguna regresión de sesión.

### Task 4: Associate authenticated orders

**Files:**
- Create: `db/migrate/<timestamp>_add_user_to_orders.rb`
- Modify: `app/models/order.rb`, `app/controllers/checkout_controller.rb`, `db/schema.rb`
- Test: `test/controllers/checkout_controller_test.rb`, `test/controllers/account_controller_test.rb`, `test/models/order_test.rb`

**Interfaces:**
- Consumes: `Current.user` y `Order#user` de Task 3.
- Produces: pedidos autenticados asociados al usuario actual y pedidos invitados con `user_id: nil`.

- [ ] **Step 1: Escribir pruebas RED de asociación y aislamiento**

  Añadir un test que inicia sesión, crea checkout y afirma `order.user == user`; añadir otro que crea un pedido invitado y afirma `user_id.nil?`; añadir un test de cuenta con dos usuarios y pedidos cruzados que afirma que cada respuesta contiene solo los pedidos del usuario actual.

- [ ] **Step 2: Ejecutar los tests para confirmar RED**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/checkout_controller_test.rb test/controllers/account_controller_test.rb test/models/order_test.rb`

  Expected: FAIL por la ausencia de `orders.user_id` y por no asignar el usuario en checkout.

- [ ] **Step 3: Añadir la asociación nullable con foreign key**

  Crear migración para `orders.user_id` nullable con índice y foreign key a `users`; ejecutar la migración sobre PostgreSQL de test. No tocar ni reescribir los pedidos existentes.

- [ ] **Step 4: Asociar el pedido únicamente desde Current.user**

  En `CheckoutController#create`, añadir `user: Current.user` al nuevo pedido solo cuando exista una sesión válida; no tomar ningún `user_id` de `params`. Mantener intacta la rama de checkout invitado.

- [ ] **Step 5: Ejecutar pruebas en GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails db:migrate test test/controllers/checkout_controller_test.rb test/controllers/account_controller_test.rb test/models/order_test.rb`

  Expected: PASS con asociación autenticada, pedidos invitados y aislamiento.

### Task 5: UI copy, reset flow and full regression coverage

**Files:**
- Modify: `app/views/sessions/new.html.erb`, `app/views/passwords/new.html.erb`, `app/views/passwords/edit.html.erb`, `app/views/shared/_site_header.html.erb`, `config/locales/en.yml`
- Test: `test/controllers/passwords_controller_test.rb`, `test/system/wine_purchase_test.rb`, `test/controllers/cart_controller_test.rb`

**Interfaces:**
- Consumes: rutas y controladores generados por Tasks 1–4.
- Produces: flujo navegable de autenticación, recuperación y compra invitada con copy coherente.

- [ ] **Step 1: Escribir pruebas RED de reset y regresión invitada**

  Cubrir que el formulario de recuperación se muestra, que solicitarlo para un email existente no revela la existencia de la cuenta, que el checkout sin sesión redirige a login conservando el destino y que el carrito/catálogo siguen funcionando tras visitar páginas de autenticación.

- [ ] **Step 2: Ejecutar las pruebas dirigidas**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/passwords_controller_test.rb test/controllers/cart_controller_test.rb test/controllers/checkout_controller_test.rb`

  Expected: cualquier fallo debe corresponder a copy/rutas/integración aún no ajustada, no a una modificación de las expectativas de seguridad.

- [ ] **Step 3: Adaptar las vistas generadas al lenguaje visual existente**

  Mantener los campos y nombres esperados por los controladores Rails, añadir enlaces entre login y registro, mostrar errores accesibles con `aria-describedby`, y usar clases existentes de panel/formulario sin cambiar la semántica de los formularios.

- [ ] **Step 4: Verificar el reset y el checkout invitado en GREEN**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test test/controllers/passwords_controller_test.rb test/controllers/cart_controller_test.rb test/controllers/checkout_controller_test.rb test/system/wine_purchase_test.rb`

  Expected: PASS; el reset conserva el comportamiento de tokens de Rails y el catálogo/carrito invitados permanecen operativos.

### Task 6: Full verification and security review

**Files:**
- Modify: únicamente los archivos necesarios si las verificaciones encuentran un fallo cubierto por las tareas anteriores.
- Test: suite completa del repositorio.

**Interfaces:**
- Consumes: todo el sistema implementado por Tasks 1–5.
- Produces: evidencia reproducible de tests, lint, auditoría de dependencias y análisis estático.

- [ ] **Step 1: Ejecutar la suite completa**

  Run: `RAILS_ENV=test DATABASE_URL=postgres://noble:noble@127.0.0.1:5433/noble_test bin/rails test`

  Expected: exit 0 y cero fallos.

- [ ] **Step 2: Ejecutar formato y análisis Ruby**

  Run: `bin/rubocop`

  Expected: exit 0 y cero offenses.

- [ ] **Step 3: Ejecutar análisis de seguridad**

  Run: `bin/brakeman --no-pager`

  Expected: sin warnings nuevos de alta confianza relativos a autenticación, sesiones, parámetros o autorización.

- [ ] **Step 4: Revisar el diff y el esquema**

  Run: `git diff --check && git status --short && git diff --stat`

  Confirmar que solo aparecen archivos de autenticación/cuenta, migraciones, vistas, tests, documentación y dependencias necesarias; revisar que no haya secretos, contraseñas de prueba persistentes ni rutas públicas accidentalmente protegidas.

- [ ] **Step 5: Ejecutar un smoke test de rutas**

  Run: `bin/rails routes | rg 'session|password|user|account|order'`

  Confirmar que existen login, logout, registro, reset y `/account`, y que el logout usa `DELETE`.
