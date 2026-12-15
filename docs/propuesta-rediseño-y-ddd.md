# Propuesta para Noble: storefront editorial y colorido + evolución DDD

## Objetivo

Dar a Noble una identidad de tienda editorial, expresiva y fácil de recorrer, y organizar las reglas de negocio en torno a sus áreas reales. Se conservarán Rails, ERB, Turbo, Stimulus y el checkout actual mientras el rediseño y la refactorización avanzan en cambios pequeños.

## Dirección visual

### Idea

Una revista de vino contemporánea: titulares grandes con carácter, composiciones asimétricas, fotografía protagonista, pies de foto y pequeños textos curatoriales. El color debe ayudar a distinguir secciones y tipos de vino, con una base cálida que mantenga legibles los controles y precios.

### Paleta propuesta

| Uso | Color | Aplicación |
| --- | --- | --- |
| Fondo de papel | Marfil cálido | Fondo general y áreas de lectura |
| Tinta | Grafito cálido | Texto principal y navegación |
| Acento principal | Granate | Acciones primarias y llamadas editoriales |
| Acento secundario | Borgoña profundo | Enlaces, filtros activos y detalles gráficos |
| Acento de apoyo | Rosa arcilla | Etiquetas y bloques breves |
| Estados positivos | Granate oscuro | Disponibilidad positiva, siempre con etiqueta textual |

Los tonos granates aparecerán en superficies y detalles acotados, sin convertir cada componente en un color distinto. Contraste y significado seguirán siendo comprensibles sin depender solo del color.

### Tipografía y composición

- Titulares editoriales con serif de alto contraste; interfaz, navegación y datos con sans legible.
- Títulos de portada y sección alineados a la izquierda, con tamaños y saltos de línea intencionales.
- Retícula flexible: alternar mosaicos de producto, fotografía y texto en vez de repetir una cuadrícula uniforme en cada sección.
- Etiquetas pequeñas en mayúsculas para región, variedad y notas curatoriales; nunca como sustituto del nombre o la descripción.
- Bordes finos, sombras mínimas y esquinas menos redondeadas que el aspecto actual de tarjetas.
- Mantener daisyUI para controles y estados; aplicar la personalidad en tokens de tema, composición y vistas ERB.

### Cambios por pantalla

1. **Portada:** cabecera editorial con un titular breve, imagen amplia y acción clara; banda de selección curada con numeración o notas; bloque de productores/origen con colores propios.
2. **Catálogo:** encabezado de sección con contexto editorial; filtros visibles como chips y panel compacto; fichas con fotografía consistente, tipo de vino y precio de lectura rápida. Evitar que los filtros queden escondidos en un menú ambiguo.
3. **Ficha de vino:** imagen con presencia, información comercial en una columna clara y datos de origen/cata como notas editoriales. Precio y añadir al carrito permanecen juntos y fáciles de encontrar.
4. **Carrito y checkout:** reducir decoración y priorizar legibilidad, resumen y progreso. Conservar los estados de error, stock y pago como mensajes explícitos.
5. **Cuenta y pedidos:** compartir tipografía, colores y navegación pública, con una presentación más informativa que promocional.

### Alcance inicial de interfaz

Primera entrega visual: portada, catálogo, tarjeta de vino y ficha de vino. Segunda entrega: carrito, checkout y confirmación. Tercera entrega: cuenta y pantallas secundarias. Administración conserva su sistema daisyUI separado hasta una revisión propia.

## Plan de DDD incremental

El objetivo es que cada regla tenga un lugar claro, no adoptar capas ceremoniales. Se mantendrán modelos Active Record como persistencia y se introducirán objetos de aplicación cuando coordinen varias entidades, transacciones o servicios externos.

### Contextos iniciales

- **Catálogo:** `Wine`, publicación, búsqueda, disponibilidad y ajustes de existencias.
- **Compra y pedidos:** carrito, creación de pedido, líneas históricas, reserva y liberación de stock, estados de preparación.
- **Pagos:** sesiones de Stripe, intentos, webhooks, idempotencia y estado del pago. Integración externa detrás de un adaptador/puerto pequeño.
- **Clientes:** `User`, sesiones, perfil e historial propio.
- **Operaciones:** acciones administrativas y auditoría; depende de los contextos operativos, pero no es dueño de sus reglas.

### Lenguaje y ciclo de vida de pedidos

Estos términos describen el comportamiento que ya implementa la aplicación; sirven como contrato para la refactorización incremental.

| Término | Significado en Noble |
| --- | --- |
| Carrito | Intención de compra guardada en la sesión del navegador. No es un pedido persistido ni reserva stock. |
| Pedido | Registro persistente de la compra. Conserva datos de entrega, importes y líneas como snapshots; `Order` es su raíz de agregado. |
| Reserva | Descuento temporal del stock disponible al crear el pedido pendiente. El pedido conserva la responsabilidad de liberar esa reserva una sola vez si el pago falla o expira. |
| Estado de pago | Resultado financiero local: `pending`, `paid`, `failed`, `expired` o `refunded`. Stripe es la fuente externa; Noble solo lo cambia tras validar el evento firmado. |
| Estado operativo | Progreso interno: `awaiting_payment`, `received`, `preparing`, `shipped` o `cancelled`. No sustituye al estado financiero. |
| Evento de pago | Notificación Stripe identificada por un ID único. Procesarla repetidamente no repite sus efectos en Noble. |

| Hecho de negocio | Estado operativo | Estado de pago | Stock |
| --- | --- | --- | --- |
| Se confirma el checkout y se crea el pedido | `awaiting_payment` | `pending` | Se reserva en la misma transacción |
| Webhook firmado confirma el pago y concuerda con pedido, importe y moneda | `received` | `paid` | La cantidad descontada queda consumida |
| Stripe informa fallo definitivo | `cancelled` | `failed` | Se libera una sola vez |
| Stripe informa expiración | `cancelled` | `expired` | Se libera una sola vez |
| El cliente reintenta un pedido fallido o expirado con stock suficiente | `awaiting_payment` | `pending` | Se reserva otra vez de forma atómica |
| Stripe confirma un reembolso completo | Se conserva el estado operativo actual | `refunded` | No se repone automáticamente |
| Operaciones avanza preparación o envío | Siguiente paso: `received` → `preparing` → `shipped` | Debe ser `paid` | No cambia |

El límite de consistencia del pedido cubre sus líneas históricas y sus importes (`total = subtotal + envío`). `OrderCheckout` coordina ese agregado con el bloqueo y la reserva de stock del catálogo; el cambio mantiene una transacción para evitar ventas por encima del inventario. Los webhooks pasan por `Payments::ProcessWebhookEvent`, que traduce eventos externos a transiciones del pedido y persiste la idempotencia.

El límite de pagos queda implementado con `Payments::Gateway` como puerto y `Payments::StripeGateway` como adaptador. El adaptador convierte sesiones y webhooks firmados de Stripe en `Payments::CheckoutSession` y `Payments::Event`; el procesador de aplicación recibe tipos neutrales como `checkout_completed`, `checkout_expired` y `refund_updated`. Los controladores y el job de reconciliación dependen del puerto y manejan sus errores comunes, no excepciones del SDK.

### Secuencia

1. **Acordar lenguaje y transiciones.** Documentar términos, reglas y tabla de estados para pedido y pago; identificar invariantes de stock y permisos. No cambiar comportamiento.
2. **Extraer operaciones de administración.** Crear casos de uso para publicar/ocultar vinos, ajustar stock, ejecutar operaciones masivas y avanzar pedidos. Cada operación coordina transacción y auditoría en un solo lugar.
3. **Fortalecer compra/pedidos.** Dividir `OrderCheckout` en creación/reserva y reintento si mejora la claridad; mover la liberación de reservas a una operación de aplicación. Mantener bloqueos, transacciones y restricciones de base de datos.
4. **Aislar pagos.** Encapsular la traducción de eventos Stripe y la creación de checkout tras un contrato pequeño; el caso de uso de aplicación aplica el resultado al pedido. Mantener idempotencia por ID de evento y validación de importe/moneda.
5. **Organizar por contexto.** Cuando las responsabilidades estén claras y cubiertas, agrupar clases y casos de uso en `app/domains/` o convenciones Rails equivalentes. Evitar mover archivos antes de estabilizar dependencias.
6. **Revisar consultas y reportes.** Separar consultas de lectura del dominio cuando crezcan; por ahora, no crear repositorios genéricos para consultas Active Record sencillas.

### Límites e invariantes que deben preservarse

- Solo pedidos pagados pueden avanzar en preparación.
- Un pago confirmado no depende del retorno del navegador; lo confirma un webhook firmado.
- Un evento Stripe repetido no duplica efectos.
- Una reserva se restaura como máximo una vez cuando el pago se cierra sin éxito.
- Precio, total y líneas se fijan en el pedido y no cambian con el catálogo.
- Las acciones administrativas autorizadas generan auditoría en la misma transacción.

## Orden de trabajo y revisión

1. Aprobar dirección visual mediante una primera implementación en portada y catálogo.
2. Revisar la interfaz en 390, 768 y 1400 px, junto con teclado y estados vacíos/errores.
3. Conservar contratos de rutas y comportamiento durante cada paso; ejecutar las pruebas existentes correspondientes al flujo tocado.
4. Iniciar DDD con documentación de transiciones y un caso de uso administrativo pequeño; revisar el diseño antes de propagar el patrón.
5. Avanzar al checkout/pagos solo cuando las invariantes estén cubiertas por las pruebas actuales.

## Decisiones pendientes

- Confirmar si la paleta propuesta (coral, cobalto, azafrán y verde botella sobre marfil) refleja el nivel de color deseado.
- Elegir si el primer prototipo visual debe centrarse en la portada o en el catálogo.
- Confirmar si los contextos descritos coinciden con el lenguaje del negocio antes de reorganizar archivos.
