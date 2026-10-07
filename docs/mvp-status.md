# Noble MVP de desarrollo

## Estado actual

Noble es una tienda de vinos para España con catálogo local, cuentas de cliente, pago alojado por Stripe y back office administrativo. La integración está preparada para pruebas en sandbox y esas pruebas se han verificado con la cuenta de test; todavía faltan las decisiones comerciales y operativas necesarias para activar producción.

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

- **Sandbox:** verificado el 2026-10-08 en la cuenta de test (`acct_1UNfy0R3rrkfoP3h`) con `stripe listen` reenviando solo los eventos de checkout requeridos a `localhost:3000/stripe/webhooks` y las claves de prueba solo en el `.env` local ignorado por Git. Escenarios con tarjetas de prueba:
  - Compra aprobada (4242…): `checkout.session.completed` → pedido `pending`→`paid` (preparación `received`), storefront "Payment received", stock 9→8.
  - Pago rechazado (4000…0002): aviso de declinación en la página alojada, pedido `pending` con stock retenido, sesión Stripe `open`.
  - Caducado + reintento: expiración → pedido `expired`/`cancelled`, stock liberado; "Try payment again" abre una sesión nueva y re-expira limpio.
  Evidencia (event IDs, estados y variaciones de stock) en el ledger SDD local; runbook en el [README](../README.md#stripe-sandbox-checkout).
- **Producción:** no activar pagos live hasta cerrar la checklist de producción (Task 5 Step 6) de abajo.

Configuración requerida: `STRIPE_SECRET_KEY`, `STRIPE_WEBHOOK_SECRET`, `NOBLE_BASE_URL`, `NOBLE_STANDARD_DELIVERY_CENTS`, `NOBLE_EXPRESS_DELIVERY_CENTS` y `NOBLE_CHECKOUT_RESERVATION_MINUTES`. Los secretos deben residir fuera de Git; producción exige un dominio HTTPS. Los pasos de sandbox están en el [README](../README.md#stripe-sandbox-checkout).

### Checklist de producción (Task 5 Step 6)

Revisión documentada de prerrequisitos antes de activar pagos live. Todos dependen de decisiones o confirmaciones externas; el código no bloquea ninguna:

- [ ] Aprobación live de Stripe para la venta de vino: confirmarla con Stripe; el sandbox no equivale a capacidad de procesar pagos reales.
- [ ] Importes reales y etiquetas de entrega: fijar `NOBLE_STANDARD_DELIVERY_CENTS` / `NOBLE_EXPRESS_DELIVERY_CENTS` y sus etiquetas públicas (hoy 495/995 de prueba, sin decidir).
- [ ] Tratamiento de IVA y facturas del catálogo y de los portes.
- [ ] Dominio y HTTPS de producción: definir `NOBLE_BASE_URL` (HTTPS), activar el proxy SSL de `config/deploy.yml` y `config.force_ssl`/`assume_ssl` en `production.rb`.
- [ ] Email saliente: proveedor y proceso de notificaciones (fuera de alcance del MVP actual; el mailer apunta a `example.com`).
- [ ] Copias y restauración PostgreSQL: sin backups ni restore auditado configurados (solo acceso a la base); decidir destino y probar la restauración.
- [ ] Monitorización y alertas operativas: sin observabilidad de producción configurada.
- [ ] Contacto operativo y proceso de reembolsos: definir quién responde y cómo; los reembolsos vía webhook `charge.refunded` ya están implementados y verificados en sandbox.

## Fuera de alcance

Estas capacidades no forman parte del MVP actual:

- Gestión de usuarios y asignación de roles desde la interfaz.
- Integración con transportistas, cálculo real de portes o seguimiento externo.
- Envío de emails o notificaciones de pedido.
- Sincronización de inventario con proveedores externos.
- Importación/exportación de catálogo y eliminación física de vinos.
- Activación de pagos live y configuración de producción.

## Backlog priorizado

### Pendiente para producción

- Completado en sandbox (2026-10-08): claves de test y webhook (`stripe listen`), compra aprobada/rechazada/caducada, reintento y eventos duplicados; ver README y evidencia en el ledger SDD local.
- Decidir importes y tratamiento fiscal de la entrega antes de cobrar a clientes.
- Cerrar la checklist de producción del Task 5 Step 6 antes de activar credenciales live.

### Prioridad media

- Añadir más vinos y contenido editorial manteniendo la estructura actual.
- Mejorar el reporte local del funnel con comparación entre periodos.
- Añadir más escenarios de recuperación del carrito y checkout.

### Futuro

- Evaluar pagos y operaciones adicionales solo después de definir requisitos de negocio.
- Diseñar integraciones de inventario, entrega y notificaciones con contratos explícitos.
- Preparar una estrategia de producción únicamente cuando el MVP de desarrollo esté aprobado.
