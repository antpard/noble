# Noble MVP de desarrollo

## Estado actual

Noble es una tienda de vinos para España con catálogo local, cuentas de cliente, pago alojado por Stripe y back office administrativo. La integración está preparada para pruebas en sandbox; todavía faltan la validación operativa del sandbox y las decisiones comerciales necesarias para activar producción.

## Implementado

- Catálogo con búsqueda, filtros por tipo, región, precio y disponibilidad, y ordenación.
- Fichas de vino con productor, región, cosecha, notas de cata, maridaje y ocasión recomendada.
- Carrito en sesión con cantidades limitadas por stock y recuperación de líneas obsoletas.
- Checkout autenticado con validación postal para Península y Baleares, selección de entrega, reserva de stock y totales calculados en servidor.
- Checkout alojado por Stripe en EUR; Noble no recibe ni almacena datos de tarjeta.
- Webhooks Stripe con firma, idempotencia, verificación de importe/moneda/pedido y recuperación de reservas caducadas.
- Confirmación y consulta de pedidos privadas por cuenta; el retorno del navegador no confirma el pago.
- Estados separados de pago (`pending`, `paid`, `failed`, `expired`, `refunded`) y preparación (`received`, `preparing`, `shipped`).
- Historial de pedidos, reintento de pagos fallidos/caducados y controles administrativos que solo permiten preparar pedidos pagados.
- Funnel agregado local y reporte interno disponible solo en desarrollo/test.
- SEO básico: títulos, descripciones, canonical, Open Graph, JSON-LD, robots y sitemap.
- Diseño responsive y cobertura de accesibilidad en los recorridos principales.
- Escenarios demo reproducibles mediante `RAILS_ENV=development bin/rails demo:reset`.
- Back office administrativo para gestionar vinos, stock y estados de pedidos; solo usuarios con rol `admin` pueden acceder.
- Actividad administrativa con eventos inmutables, snapshots antes/después, trazabilidad del usuario y paginación del historial filtrado completo.
- Filtros de actividad por acción, administrador, fecha y sujeto; Activity conserva los snapshots antes/después y el fallback de registros eliminados.
- Dashboard operativo centrado en pedidos que requieren atención y vinos con stock bajo o agotado.
- Operaciones masivas del catálogo para publicar, ocultar o ajustar el stock de varios vinos con auditoría individual.
- Gestión de pedidos con filtros por fecha, paginación y exportación CSV para operaciones administrativas.
- Back office con layout y navegación propios en componentes daisyUI, tema `autumn`, catálogo y pedidos con patrones compartidos, calendarios daisyUI para los filtros de fecha y vistas de vino/pedido enlazadas al último evento de Activity; responsive en móvil, tablet y escritorio.

## Verificación local

```bash
docker compose up -d
bin/rails db:migrate
bin/rails db:seed
bin/ci
RAILS_ENV=development bin/rails demo:reset
```

La revisión manual debe cubrir catálogo, ficha, carrito, checkout, confirmación y lookup en móvil y escritorio. La checklist detallada está en [`docs/development-quality-checklist.md`](development-quality-checklist.md).

## Estado de lanzamiento

- **Sandbox:** integración implementada y CI verificado. La prueba manual real de pago, rechazo y caducidad en la cuenta Stripe todavía está pendiente de configurar las claves y el endpoint webhook del entorno.
- **Producción:** no activar pagos live hasta completar la lista de decisiones y operaciones de abajo.

Configuración requerida: `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, `NOBLE_BASE_URL`, `NOBLE_STANDARD_DELIVERY_CENTS`, `NOBLE_EXPRESS_DELIVERY_CENTS` y `NOBLE_CHECKOUT_RESERVATION_MINUTES`. Los secretos deben residir fuera de Git; producción exige un dominio HTTPS. Los pasos de sandbox están en el [README](../README.md#stripe-sandbox-checkout).

Antes de producción, confirmar: aprobación live de Stripe para vender vino, tratamiento de IVA/facturas, importes reales de entrega, proveedor de email, contacto y proceso de reembolsos, restauración de copias PostgreSQL y alertas operativas.

## Fuera de alcance

Estas capacidades no forman parte del MVP actual:

- Gestión de usuarios y asignación de roles desde la interfaz.
- Integración con transportistas, cálculo real de portes o seguimiento externo.
- Envío de emails o notificaciones de pedido.
- Sincronización de inventario con proveedores externos.
- Importación/exportación de catálogo y eliminación física de vinos.
- Activación de pagos live y configuración de producción.

## Backlog priorizado

### Pendiente para sandbox y producción

- Configurar las claves de test y webhook endpoint en el entorno de sandbox.
- Completar y registrar una compra aprobada, una rechazada y una cancelada/caducada; comprobar eventos duplicados.
- Decidir importes y tratamiento fiscal de la entrega antes de cobrar a clientes.
- Confirmar los requisitos de producción indicados arriba antes de activar credenciales live.

### Prioridad media

- Añadir más vinos y contenido editorial manteniendo la estructura actual.
- Mejorar el reporte local del funnel con comparación entre periodos.
- Añadir más escenarios de recuperación del carrito y checkout.

### Futuro

- Evaluar pagos y operaciones adicionales solo después de definir requisitos de negocio.
- Diseñar integraciones de inventario, entrega y notificaciones con contratos explícitos.
- Preparar una estrategia de producción únicamente cuando el MVP de desarrollo esté aprobado.
