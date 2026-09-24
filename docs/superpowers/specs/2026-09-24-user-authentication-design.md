# Sistema de usuarios y autenticación

## Objetivo

Añadir cuentas de usuario a Noble siguiendo el sistema de autenticación integrado de Rails 8.1, con registro público, inicio y cierre de sesión, recuperación de contraseña y una zona privada mínima para consultar los pedidos propios. El catálogo y el carrito de invitado seguirán disponibles, pero el checkout exigirá autenticación.

## Alcance

Incluye:

- `User` con email normalizado, nombre y contraseña almacenada mediante `has_secure_password`.
- `Session` persistida con metadatos de dirección IP y agente de usuario.
- Login, logout y recuperación de contraseña usando `bin/rails generate authentication`.
- Registro público con validación de email, nombre, contraseña y confirmación.
- Asociación nullable entre `Order` y `User`, compatible con pedidos invitados existentes.
- Página privada de cuenta con pedidos del usuario autenticado.
- Enlaces de autenticación en la cabecera, respetando el diseño contemporáneo cálido.
- Protección contra acceso anónimo a la cuenta y contra lectura cruzada de pedidos.

No incluye:

- Devise, OAuth, autenticación social, 2FA o verificación obligatoria de email.
- Eliminación o edición de cuentas.
- Hacer obligatorio iniciar sesión para comprar.
- Migración retroactiva de pedidos invitados a cuentas.
- Panel de administración.

## Diseño técnico

Se ejecutará el generador oficial de Rails 8.1 para obtener los modelos, concern, controladores, vistas, mailer y migraciones base. `ApplicationController` incluirá el concern de autenticación generado, de forma que `Current.user`, `authenticated?`, `require_authentication` y la redirección posterior al login sigan el patrón documentado por Rails.

El registro se implementará aparte porque el generador de Rails proporciona login y recuperación, pero no crea el flujo de alta. `UsersController#create` validará los datos, creará el usuario y abrirá una sesión; ante errores volverá a mostrar el formulario sin revelar información sensible.

Los pedidos tendrán `user_id` nullable. En `CheckoutController#create`, cuando exista usuario autenticado, el nuevo pedido se asociará a `Current.user`; para invitados permanecerá `NULL`. La página de cuenta consultará únicamente `Current.user.orders`, sin aceptar un identificador de usuario desde parámetros.

Las rutas públicas existentes (`/wines`, `/cart` y consulta pública por referencia) no cambiarán de requisito. `/checkout` y la nueva ruta `/account` exigirán autenticación. Las rutas de sesión y recuperación seguirán las convenciones generadas por Rails.

## Seguridad y errores

- Contraseñas únicamente mediante `has_secure_password` y bcrypt; nunca se almacenarán en claro.
- Email normalizado y con índice único para evitar cuentas duplicadas por mayúsculas o espacios.
- Mensajes de login genéricos para no revelar si un email existe.
- Logout mediante `DELETE` y protección CSRF estándar de Rails.
- Tokens de recuperación con expiración y flujo generado por Rails.
- No se expondrán pedidos de otros usuarios aunque se manipule la URL.
- La asociación de pedidos será compatible con el esquema actual y no invalidará datos históricos.

## Pruebas

Se añadirán pruebas antes de la implementación para:

1. Validación y normalización del modelo `User`.
2. Registro público válido, duplicado e inválido.
3. Login correcto e incorrecto, logout y persistencia de sesión.
4. Recuperación de contraseña y expiración según el comportamiento generado por Rails.
5. Redirección de anónimos a login y acceso a `/account` autenticado.
6. Aislamiento de pedidos entre usuarios.
7. Asociación de pedidos autenticados y conservación del checkout invitado.
8. Suite completa, RuboCop y Brakeman antes de declarar el cambio terminado.

## Criterio de aceptación

Un visitante puede crear una cuenta, iniciar sesión, cerrar sesión y recuperar su contraseña; un usuario autenticado ve únicamente sus pedidos; un visitante puede seguir comprando como invitado; y los tests de autenticación, checkout y seguridad pasan sobre PostgreSQL de test.
