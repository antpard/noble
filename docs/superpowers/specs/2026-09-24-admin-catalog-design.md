# Back Office de catálogo de vinos

## Objetivo

Añadir un back office sencillo para que los usuarios con rol `admin` gestionen el catálogo de vinos de Noble sin afectar el checkout de invitado ni el historial de pedidos.

## Alcance

El back office incluirá:

- listado administrativo de vinos activos y ocultos;
- búsqueda y filtros básicos para localizar vinos;
- creación de vinos;
- edición de todos los campos actuales de `Wine`;
- ocultación y publicación de vinos mediante un estado persistido;
- autorización exclusiva para usuarios autenticados con rol `admin`;
- pruebas de modelo, controlador e integración visual del flujo principal.

Quedan fuera de esta fase:

- gestión de usuarios y asignación de roles desde la interfaz;
- gestión administrativa de pedidos;
- eliminación física de vinos;
- carga de imágenes o archivos;
- importación masiva y exportación;
- auditoría de cambios;
- permisos más granulares que `admin`/`customer`.

## Decisiones de diseño

### Autenticación y autorización

La aplicación reutilizará la autenticación existente basada en `Current.user`, `Current.session`, `require_authentication` y `allow_unauthenticated_access`.

`users.role` será un valor persistido con los estados `customer` y `admin`. `User#admin?` será el punto de entrada del dominio para comprobar el rol y `User` validará que solo se acepten esos valores.

El namespace `Admin` tendrá un concern de autorización específico. Cada controlador administrativo requerirá autenticación y, después, verificará `Current.user.admin?`. Un usuario anónimo seguirá el flujo estándar hacia el login; un usuario autenticado sin permisos recibirá HTTP `403 Forbidden`.

La interfaz pública no permitirá seleccionar ni modificar el rol durante el registro, el perfil o el checkout. La promoción inicial de un usuario a admin se hará mediante seed o tarea operativa explícita, no desde el back office.

### Namespace y rutas

Las funciones administrativas vivirán en `Admin::WinesController` y usarán rutas bajo `/admin`. Las rutas serán:

- `GET /admin/wines` — listado;
- `GET /admin/wines/new` — formulario de alta;
- `POST /admin/wines` — creación;
- `GET /admin/wines/:id/edit` — formulario de edición;
- `PATCH /admin/wines/:id` — actualización;
- `PATCH /admin/wines/:id/toggle_visibility` — alternar visibilidad.

La URL administrativa usará el identificador normal de Rails para localizar el registro en el back office. El storefront continuará usando el slug público.

### Visibilidad del catálogo

`wines.active` será un booleano con valor predeterminado `true` y no nulo.

- `Wine.active` representará vinos publicados.
- `Wine.inactive` representará vinos ocultos.
- El catálogo público y las consultas relacionadas excluirán vinos inactivos.
- El back office mostrará ambos estados y permitirá alternarlos.
- Un vino oculto seguirá existiendo y no se eliminará de la base de datos.
- Los pedidos y sus snapshots conservarán sus datos aunque el vino deje de estar publicado.

La disponibilidad por stock seguirá siendo independiente de la visibilidad: un vino puede estar publicado pero agotado, o estar oculto aunque tenga stock.

### Gestión del formulario

El formulario administrativo gestionará estos campos de `Wine`:

`name`, `producer`, `slug`, `wine_type`, `region`, `country`, `vintage`, `price_cents`, `stock`, `tasting_notes`, `pairing` y `visual_tone`.

Se reutilizarán las validaciones de `Wine` existentes y se añadirán solo las necesarias para mantener la integridad de `active` y la unicidad del slug. Los errores se renderizarán con HTTP `422` conservando los valores introducidos.

Los strong parameters no aceptarán `active` desde un formulario de alta o edición arbitrario; la visibilidad se modificará exclusivamente mediante la acción dedicada `toggle_visibility`.

### Interfaz

El back office tendrá una presentación server-rendered coherente con Noble, pero visualmente identificable como área administrativa. Incluirá:

- navegación de vuelta al storefront;
- enlace al listado de vinos;
- tabla o lista responsive con nombre, tipo, región, precio, stock y estado;
- filtros o búsqueda con parámetros GET;
- acciones claramente etiquetadas para editar y ocultar/publicar;
- formularios accesibles con labels, errores asociados y controles utilizables en 390 px.

No se introducirá React, una SPA ni una gema administrativa externa.

## Seguridad y comportamiento de errores

- Las rutas administrativas estarán protegidas en controlador, no solo en la navegación.
- Las acciones de cambio usarán métodos HTTP no-GET y protección CSRF estándar de Rails.
- Los registros se cargarán por `Admin::WinesController`; no se aceptarán atributos de autorización desde parámetros.
- Un ID inexistente responderá `404 Not Found` mediante la resolución normal de Active Record.
- Un usuario sin rol suficiente no verá ni podrá ejecutar operaciones administrativas.
- La acción de visibilidad será idempotente respecto al estado persistido: cada petición alternará exactamente una vez el estado del registro localizado.

## Modelo de datos y migración

Se añadirá una migración para:

- incorporar `users.role` con valor `customer`, no nulo y compatible con usuarios existentes;
- incorporar `wines.active` con valor `true`, no nulo y compatible con vinos existentes.

La migración deberá ser reversible. Los índices adicionales solo se crearán si el patrón de consulta de listado los justifica; la primera versión no añadirá índices especulativos.

Los seeds de desarrollo podrán marcar explícitamente un usuario demo como admin sin modificar usuarios reales fuera del entorno de desarrollo.

## Pruebas y criterios de aceptación

El cambio se considerará completo cuando:

1. un visitante anónimo que solicita `/admin/wines` sea enviado al login;
2. un usuario autenticado con rol `customer` reciba `403` en el listado y en todas las acciones mutadoras;
3. un usuario `admin` pueda listar, crear, editar, ocultar y volver a publicar vinos;
4. los errores del formulario respondan `422` y conserven los campos introducidos;
5. los parámetros no permitidos no puedan cambiar el rol ni la visibilidad desde el formulario normal;
6. los vinos inactivos no aparezcan en el catálogo público ni en recomendaciones públicas;
7. los pedidos existentes no pierdan sus datos al ocultar un vino;
8. la UI administrativa sea usable con teclado y no desborde el viewport móvil de 390×844;
9. `bin/ci` pase completamente cuando PostgreSQL esté disponible;
10. la documentación del MVP indique el nuevo alcance y sus exclusiones.

## Archivos previstos

### Crear

- `app/controllers/admin/base_controller.rb`
- `app/controllers/admin/wines_controller.rb`
- `app/controllers/concerns/admin_authorization.rb`
- `app/views/admin/wines/index.html.erb`
- `app/views/admin/wines/new.html.erb`
- `app/views/admin/wines/edit.html.erb`
- `app/views/admin/wines/_form.html.erb`
- una o más migraciones timestamped
- tests específicos de modelo, autorización, controlador y sistema

### Modificar

- `app/models/user.rb`
- `app/models/wine.rb`
- `config/routes.rb`
- `db/seeds.rb` o una tarea de promoción de admin, si se confirma necesaria para desarrollo
- consultas del storefront y recomendaciones públicas
- estilos compartidos y navegación únicamente donde sea necesario
- `docs/mvp-status.md` y/o README para reflejar el alcance actualizado

## Riesgos y mitigaciones

- **Riesgo:** confundir autenticación con autorización. **Mitigación:** tests separados para anónimo, customer y admin, incluyendo rutas mutadoras.
- **Riesgo:** ocultar un vino rompe carritos o pedidos. **Mitigación:** mantener el registro, excluirlo solo de consultas públicas y probar pedidos históricos.
- **Riesgo:** aceptar `active` o `role` desde parámetros. **Mitigación:** strong parameters separados y acción dedicada de visibilidad.
- **Riesgo:** el back office hereda accidentalmente el layout o filtros del storefront. **Mitigación:** namespace y vistas propias, con componentes compartidos solo para elementos puramente visuales.
- **Riesgo:** crear un admin demo peligroso en producción. **Mitigación:** seeds condicionados al entorno de desarrollo y documentación de promoción operativa.
