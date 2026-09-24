# Auditoría del back office

## Objetivo

Registrar de forma inmutable quién, cuándo y qué cambió en las operaciones administrativas críticas de Noble, manteniendo la trazabilidad de vinos y pedidos sin almacenar secretos ni datos de pago.

## Alcance

Se auditarán estas acciones:

- `wine.created`;
- `wine.updated`;
- `wine.stock_changed`;
- `wine.visibility_changed`;
- `order.status_changed`.

Cada evento conservará actor, acción, recurso, valores relevantes anteriores y nuevos, y timestamp.

Fuera de alcance:

- auditoría de lecturas o simples búsquedas;
- contraseñas, tokens, cookies o credenciales;
- datos completos de pago;
- edición o borrado de eventos;
- notificaciones externas;
- retención automática o archivado en esta fase.

## Modelo de datos

Crear `AdminAuditEvent` con:

- `user_id`, obligatorio, con foreign key a `users`;
- `action`, obligatorio;
- `auditable_type`, obligatorio;
- `auditable_id`, obligatorio;
- `before_data`, JSONB no nulo con `{}` por defecto;
- `after_data`, JSONB no nulo con `{}` por defecto;
- `created_at`, obligatorio.

Índices:

- `(auditable_type, auditable_id, created_at)`;
- `(action, created_at)`;
- `(user_id, created_at)`.

Los eventos serán inmutables a nivel de aplicación: no habrá rutas `update` ni `destroy`, y el modelo no expondrá métodos para modificar un evento existente.

## Servicio de auditoría

Crear `AdminAuditEvent.record!` con una interfaz explícita:

```ruby
AdminAuditEvent.record!(
  actor: Current.user,
  action: "wine.stock_changed",
  record: wine,
  before: { "stock" => 3 },
  after: { "stock" => 8 }
)
```

El servicio/modelo validará:

- actor presente y con rol `admin`;
- acción perteneciente al conjunto permitido;
- recurso persistido;
- hashes serializables y previamente filtrados.

No se serializará el objeto Active Record completo. Cada operación proporcionará explícitamente solo los campos relevantes.

## Atomicidad

Las operaciones administrativas mutadoras envolverán cambio y auditoría en la misma transacción:

- si cambia el vino, se registra el evento;
- si cambia el pedido, se registra el evento;
- si falla la auditoría, se revierte el cambio de negocio;
- un retry no debe crear un cambio de negocio sin su evento correspondiente.

Las acciones de solo lectura no crearán eventos.

## Integración de operaciones

`Admin::WinesController` registrará:

- creación con snapshot de campos editoriales y stock inicial;
- edición con diferencias de campos modificados;
- stock con valor anterior/nuevo;
- visibilidad con `active` anterior/nuevo.

`Admin::OrdersController` registrará el estado anterior y nuevo en cada transición válida.

La auditoría se ejecutará después de validaciones y dentro de la transacción que persiste el cambio.

## Interfaz administrativa

Añadir:

- actividad reciente en `/admin/audit-events`;
- filtros por acción, admin y rango de fechas;
- historial del recurso en el detalle del pedido y, si existe, en la vista de edición/detalle del vino;
- acción, recurso, actor, fecha y resumen legible de valores modificados.

Los datos JSON no se mostrarán como volcado crudo sin formato. Se presentarán pares `campo: antes → después`, omitiendo campos ausentes y valores sensibles.

## Seguridad

- Solo `Admin::BaseController` podrá consultar eventos.
- Se ignorarán parámetros de usuario para seleccionar `user_id`, actor o timestamps.
- El actor siempre será `Current.user` de la sesión autenticada.
- No se incluirán secretos en snapshots ni en logs.
- Los eventos no serán editables ni eliminables desde la aplicación.

## Pruebas y aceptación

El cambio se considerará completo cuando:

1. una operación admin válida crea exactamente un evento correspondiente;
2. el actor del evento siempre es `Current.user`;
3. una operación fallida no crea evento ni deja cambio parcial;
4. los snapshots contienen solo los campos permitidos;
5. un customer o anónimo no puede consultar auditoría;
6. eventos existentes no pueden modificarse ni borrarse por HTTP;
7. el listado filtra por acción, actor y fecha;
8. los detalles de vino/pedido muestran historial legible;
9. no aparecen credenciales ni datos sensibles;
10. `bin/ci` pasa completamente.
