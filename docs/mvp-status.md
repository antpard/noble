# Noble MVP de desarrollo

## Estado actual

Noble es una tienda de vinos de desarrollo con compra como invitado y datos de catálogo locales. El recorrido principal está implementado y verificado:

- Catálogo con búsqueda, filtros por tipo, región, precio y disponibilidad, y ordenación.
- Fichas de vino con productor, región, cosecha, notas de cata, maridaje y ocasión recomendada.
- Carrito en sesión con cantidades limitadas por stock y recuperación de líneas obsoletas.
- Checkout de invitado con validación, selección de entrega y protección ante cambios de stock.
- Pedido simulado con estados `received`, `preparing` y `shipped`.
- Confirmación con referencia, resumen, timeline de estado y consulta posterior.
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

## Fuera de alcance

Estas capacidades no forman parte del MVP actual:

- Pagos reales o integración con un proveedor de pagos.
- Gestión de usuarios y asignación de roles desde la interfaz.
- Integración con transportistas, cálculo real de portes o seguimiento externo.
- Envío de emails o notificaciones.
- Sincronización de inventario con proveedores externos.
- Importación/exportación de catálogo y eliminación física de vinos.
- Deploy o configuración de producción.

## Backlog priorizado

### Prioridad alta

- Revisar la dirección de producto y validar el contenido comercial con ejemplos reales.
- Confirmar reglas de stock, entrega y precios antes de conectar servicios externos.
- Mantener la suite `bin/ci` verde al ampliar el catálogo o el flujo de compra.

### Prioridad media

- Añadir más vinos y contenido editorial manteniendo la estructura actual.
- Mejorar el reporte local del funnel con comparación entre periodos.
- Añadir más escenarios de recuperación del carrito y checkout.

### Futuro

- Evaluar pagos y operaciones adicionales solo después de definir requisitos de negocio.
- Diseñar integraciones de inventario, entrega y notificaciones con contratos explícitos.
- Preparar una estrategia de producción únicamente cuando el MVP de desarrollo esté aprobado.

## Criterio para la siguiente iteración

No se debe iniciar una integración externa por inercia. La siguiente iteración debe comenzar con una decisión de producto concreta, criterios de aceptación y una revisión del impacto en el checkout de invitado.
