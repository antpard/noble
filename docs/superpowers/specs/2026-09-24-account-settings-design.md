# Ajustes de cuenta, contraseña y sesiones

## Objetivo

Mejorar la gestión de usuarios autenticados permitiendo editar los datos de contacto, cambiar la contraseña de forma segura y controlar las sesiones activas, sin añadir todavía verificación de email, 2FA ni passkeys.

## Alcance

Incluye:

- Edición de nombre, email y teléfono desde `/account/edit`.
- Normalización y validación de email, manteniendo el índice único existente.
- Cambio de contraseña con contraseña actual, nueva contraseña y confirmación.
- Invalidación de todas las sesiones salvo la sesión actual después de cambiar la contraseña.
- Listado de sesiones activas con navegador, IP y última actividad.
- Revocación individual de sesiones, excepto la sesión actual desde ese botón.
- Revocación de todas las demás sesiones mediante una acción explícita.
- Vistas y formularios coherentes con el diseño visual de Noble y accesibles en móvil.

No incluye:

- Verificación de email o cambios de email mediante enlace.
- 2FA, passkeys, OAuth o autenticación social.
- Eliminación de cuenta, exportación de datos o preferencias de comunicación.
- Cambios en el checkout, carrito o pedidos históricos.

## Diseño técnico

`AccountController` gestionará la vista y actualización de datos de contacto. Se añadirán `edit` y `update` sobre la cuenta existente, con strong parameters limitados a `name`, `email_address` y `phone`. La validación existente de `User` seguirá siendo la autoridad; el formulario renderizará errores sin perder los valores enviados.

`PasswordsController` recibirá una acción autenticada de cambio de contraseña separada del flujo de recuperación pública. La acción exigirá la contraseña actual usando `authenticate`, asignará la nueva contraseña y, si se guarda correctamente, destruirá todas las sesiones del usuario excepto `Current.session`. La sesión actual se conservará para evitar expulsar al usuario de forma inesperada.

La gestión de sesiones se añadirá a `AccountController`: `sessions` mostrará únicamente `Current.user.sessions`, ordenadas por `updated_at` descendente; `destroy_session` solo podrá destruir una sesión cuyo `user_id` coincida con `Current.user.id`; `destroy_other_sessions` conservará `Current.session.id` y eliminará las demás. Ninguna acción aceptará un `user_id` desde parámetros.

Las rutas nuevas serán:

- `GET /account/edit` y `PATCH /account`.
- `GET /account/sessions`.
- `DELETE /account/sessions/:id`.
- `DELETE /account/sessions/others`.
- `GET /account/password/edit` y `PATCH /account/password`.

## Seguridad y errores

- La cuenta seguirá protegida por `require_authentication`.
- Las sesiones pertenecen a un usuario; una sesión ajena responderá como no encontrada y no se destruirá.
- El cambio de contraseña no revelará si la contraseña actual es correcta mediante mensajes diferenciados.
- Un email duplicado no se guardará y mostrará un error de formulario.
- Las acciones destructivas usarán `DELETE` y protección CSRF estándar.
- El cambio de contraseña y la revocación de sesiones conservarán el checkout/cart de la sesión actual.
- Los datos de IP y navegador se mostrarán con etiquetas legibles, sin exponer credenciales ni tokens.

## Pruebas

Se cubrirán antes de implementar:

1. Acceso anónimo redirigido a login.
2. Edición válida, normalización de email y rechazo de duplicados.
3. Cambio de contraseña correcto, incorrecto y con confirmación no coincidente.
4. Conservación de la sesión actual y cierre de las demás tras cambiar la contraseña.
5. Listado de sesiones propias, sin sesiones de otros usuarios.
6. Revocación individual y revocación masiva sin poder revocar por accidente la sesión actual.
7. Formularios y controles sin overflow a 390×844.

## Criterio de aceptación

Un usuario autenticado puede mantener sus datos, cambiar su contraseña y cerrar sesiones antiguas desde una cuenta visualmente coherente; ningún usuario puede modificar o revocar sesiones ajenas; y la suite completa, RuboCop y Brakeman pasan.
