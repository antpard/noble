# Back Office de operaciones: stock y pedidos

## Objetivo

Ampliar el back office de Noble con las operaciones esenciales del día a día: controlar stock y gestionar el ciclo de vida de los pedidos, sin alterar el checkout de invitado ni los datos históricos.

## Alcance

### Stock

- mostrar el stock actual en el catálogo administrativo;
- filtrar vinos publicados u ocultos por `in stock`, `low stock` y `out of stock`;
- actualizar stock mediante una acción dedicada;
- impedir valores negativos en modelo, base de datos y operación administrativa;
- usar un umbral de stock bajo de `3` unidades;
- conservar el descuento transaccional de stock existente durante checkout.

### Pedidos

- listar pedidos administrativos;
- buscar por referencia, email y nombre;
- filtrar por estado;
- consultar el detalle con cliente, dirección, líneas, precios, cantidades y total;
- avanzar estados únicamente por la secuencia `received → preparing → shipped`;
- rechazar retrocesos y saltos de estado;
- no modificar líneas, precios históricos ni eliminar pedidos.

Quedan fuera de esta fase los pagos, envíos reales, devoluciones, reembolsos, notificaciones, edición de líneas, eliminación de pedidos, auditoría completa y dashboard analítico.

## Autorización

Se reutilizará `Admin::BaseController` y `AdminAuthorization`. Todas las rutas de stock y pedidos estarán bajo `/admin` y requerirán un usuario autenticado con rol `admin`. Los clientes autenticados recibirán `403`; los visitantes anónimos seguirán el flujo existente de login.

## Diseño de stock

`Wine` expondrá:

- `LOW_STOCK_THRESHOLD = 3`;
- `low_stock?`, verdadero para stock entre 1 y 3;
- `out_of_stock?`, verdadero para stock igual a 0;
- scopes `in_stock`, `low_stock` y `out_of_stock`.

La acción administrativa `PATCH /admin/wines/:id/stock` aceptará únicamente `stock`. El controlador localizará por ID numérico y delegará en `Wine#adjust_stock!`.

`adjust_stock!` ejecutará una transacción con `lock!`, comprobará que el valor sea entero y no negativo y persistirá el nuevo valor. El check constraint existente `wines_stock_non_negative` seguirá siendo la última barrera.

El formulario general del vino no modificará stock en esta fase; la operación tendrá su propio control y confirmación para que un cambio de contenido no sobrescriba accidentalmente existencias.

## Diseño de pedidos

`Order` mantendrá `STATUSES = %w[received preparing shipped]` y añadirá una transición de dominio:

```ruby
order.advance_to!(target_status)
```

La operación:

- rechazará estados desconocidos;
- aceptará únicamente el siguiente estado de `STATUSES`;
- rechazará el estado actual, retrocesos y saltos;
- usará `update!` solo después de validar la transición;
- devolverá el pedido actualizado.

`Admin::OrdersController` expondrá `index`, `show` y `update_status`. `index` aplicará búsqueda por `reference`, `email` o `name`, y filtros por estados válidos. `show` cargará `items` y el usuario cuando exista. `update_status` aceptará únicamente `status` y redirigirá con un mensaje de éxito o renderizará el detalle con `422` ante una transición inválida.

Los snapshots de `OrderItem` (`name`, `producer`, `unit_price_cents`, `line_total_cents`) seguirán siendo la fuente histórica de la confirmación. Ocultar o reponer un vino no modificará pedidos existentes.

## Rutas

```text
GET   /admin/orders
GET   /admin/orders/:id
PATCH /admin/orders/:id/status
PATCH /admin/wines/:id/stock
```

Las rutas usarán IDs internos explícitos, porque `Wine#to_param` expone slugs para el storefront.

## Interfaz

El layout administrativo ofrecerá navegación entre `Wine catalog` y `Orders`.

El listado de vinos mostrará nombre, productor, visibilidad, stock y estado de stock, con un formulario independiente para actualizar existencias.

El listado de pedidos mostrará referencia, fecha, cliente, email, total y estado. El detalle mostrará datos de entrega, líneas, subtotal y las transiciones permitidas. En viewport de 390×844 las filas se apilarán como tarjetas, sin overflow horizontal.

Todos los formularios tendrán labels, errores con `role="alert"`, métodos HTTP no-GET y protección CSRF estándar.

## Seguridad e invariantes

- Todas las acciones administrativas estarán protegidas en el servidor.
- Strong parameters no aceptará atributos fuera de `stock` o `status` en sus acciones respectivas.
- No se podrán editar precios o líneas de pedidos históricos.
- No se podrán borrar pedidos.
- No se podrá guardar stock negativo.
- El checkout seguirá bloqueando y actualizando filas con `Wine.lock`.
- Un ID inexistente responderá `404`.
- Una transición inválida responderá `422` sin cambiar el pedido.

## Pruebas y aceptación

El cambio se considerará completo cuando:

1. customer y anónimo no puedan acceder a ninguna acción operativa;
2. admins puedan listar, buscar y filtrar pedidos;
3. admins puedan consultar el detalle completo de un pedido;
4. solo se permitan las transiciones consecutivas de estado;
5. los errores de transición conserven el detalle y respondan `422`;
6. admins puedan filtrar stock bajo y agotado;
7. la actualización de stock rechace negativos, decimales y parámetros extra;
8. stock y pedidos existentes mantengan sus invariantes del checkout;
9. las vistas operativas funcionen a 390×844 sin overflow;
10. `bin/ci` pase completamente.

## Archivos previstos

### Crear

- `app/controllers/admin/orders_controller.rb`
- `app/views/admin/orders/index.html.erb`
- `app/views/admin/orders/show.html.erb`
- `app/views/admin/wines/_stock_form.html.erb`
- tests de modelos, controladores y sistema

### Modificar

- `app/models/wine.rb`
- `app/models/order.rb`
- `app/controllers/admin/wines_controller.rb`
- `config/routes.rb`
- vistas y estilos administrativos existentes
- `docs/mvp-status.md`
