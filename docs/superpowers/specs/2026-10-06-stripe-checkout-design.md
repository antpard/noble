# Noble Stripe Checkout

## Objetivo

Permitir que clientes autenticados paguen pedidos reales de vino mediante Stripe Checkout, inicialmente en modo de prueba, con entrega limitada a Península y Baleares. El sistema debe mantener precios y stock bajo control de Rails y considerar pagado un pedido solo después de verificar el resultado con Stripe.

## Estado y alcance

Esta especificación recoge el diseño aprobado en conversación. La revisión técnica precisó dos detalles compatibles con ese diseño: la sesión del navegador solo puede limpiar el carrito desde una petición autenticada, y la primera fase refleja reembolsos completos iniciados en Stripe.

Incluye:

- Checkout alojado por Stripe para pagos únicos en EUR.
- Creación de un pedido pendiente desde el carrito y reserva de stock atómica.
- Confirmación del pago desde webhooks firmados, con procesamiento idempotente.
- Liberación de stock ante pago fallido, sesión expirada o error al crear la sesión de Stripe.
- Pantallas de retorno para pago confirmado, pendiente, cancelado o fallido, sin confiar en el redirect del navegador como prueba de pago.
- Protección de los datos de pedido y confirmación mediante la sesión de cuenta existente y referencias impredecibles.
- Configuración de sandbox y producción mediante credenciales separadas en variables de entorno/secretos.

Fuera de esta fase:

- Ventas fuera de España, Canarias, Ceuta y Melilla.
- Suscripciones, pagos aplazados, cupones y marketplace.
- Automatización de devoluciones desde Noble; los reembolsos se gestionarán inicialmente desde Stripe y se reflejarán en Noble mediante eventos.
- Facturación fiscal, contabilidad y asesoramiento legal/fiscal.
- Cambios de diseño global del storefront o del back office.

## Contexto actual

- Rails 8.1, ERB, Turbo y PostgreSQL; checkout exige autenticación.
- El checkout actual persiste inmediatamente un pedido simulado, descuenta el stock dentro de una transacción y limpia el carrito.
- `Order` guarda subtotal, dirección, método de entrega y snapshots de las líneas.
- Las opciones actuales de entrega son estándar y exprés, pero no tienen importes configurados.
- Las páginas de confirmación y consulta por referencia son públicas actualmente y muestran datos del pedido; este acceso no es adecuado para pedidos reales.
- La cuenta Stripe está creada y el usuario dispone de sandbox.

## Flujo propuesto

1. El cliente envía el checkout Rails autenticado con datos de contacto, dirección y entrega.
2. Rails valida el carrito contra el estado actual, el territorio admitido y la disponibilidad de stock. Calcula precios y portes desde datos/configuración del servidor, nunca desde importes del navegador.
3. En una transacción, Rails bloquea las filas de vino, crea el pedido con estado de pago pendiente y snapshots, y reserva las unidades descontándolas del stock disponible. El pedido conserva una referencia privada de alta entropía y se vincula al usuario.
4. Fuera de esa transacción, Rails crea una Stripe Checkout Session en modo `payment`, usando importes dinámicos calculados desde el pedido, EUR, datos de cliente necesarios, `client_reference_id`/metadata con un identificador interno no sensible, URL de éxito y URL de cancelación. Rails redirige a la URL alojada de Stripe.
5. Stripe devuelve al cliente a Noble. La pantalla consulta el pedido del usuario y presenta el estado actual; el redirect no marca el pago como aprobado.
6. Stripe envía eventos firmados. Rails verifica la firma con el cuerpo original, registra el ID del evento con índice único y procesa la actualización idempotentemente. Un evento que confirme pago solo marca el pedido pagado si corresponde a la sesión Stripe y al importe/moneda esperados.
7. Al confirmarse el pago, Rails cambia el estado de pago a `paid` e inicia el flujo operativo del pedido. La sesión de navegador solo puede cambiar desde una petición del cliente: cuando ese cliente vuelve y Noble ya ha persistido el pago confirmado, una acción autenticada vacía el carrito únicamente si sus vinos/cantidades aún coinciden con las líneas del pedido. Si el webhook llega después del retorno, la página de estado vuelve a consultar y aplica la misma regla; los cambios nuevos del cliente se conservan.
8. En caso de expiración o fallo definitivo, Rails marca el pago como expirado/fallido y libera las unidades reservadas una sola vez. Los eventos tardíos o duplicados no deben duplicar reservas, pedidos ni transiciones.

Se atenderán al menos `checkout.session.completed`, `checkout.session.async_payment_succeeded`, `checkout.session.async_payment_failed`, `checkout.session.expired` y `charge.refunded`, verificando `payment_status` donde corresponda. Se limitarán inicialmente los métodos de pago a los que permitan concluir el comportamiento de reserva y entrega acordado. Los reembolsos completos iniciados en Stripe se reflejarán en Noble; los parciales requieren revisión manual en esta fase.

## Estados e invariantes

El diseño mantendrá separados el estado de pago y el de preparación/envío:

- Pago: `pending`, `paid`, `failed`, `expired`, `refunded`.
- Operación: `awaiting_payment` antes de cobrar; `received → preparing → shipped` después del pago; `cancelled` ante fallo definitivo o expiración. Un pedido no puede pasar a preparación ni envío hasta estar pagado.
- Reserva de stock: una orden pendiente retiene unidades reservadas; solo el proceso de cierre por fallo/expiración las devuelve. Toda confirmación o liberación es idempotente.
- Importe: el total comprobado al crear la Checkout Session debe coincidir con el total persistido en el pedido, incluyendo entrega e impuestos aplicables.
- Integridad de webhook: firma válida, sesión asociada al pedido correcto y evento no procesado previamente.
- Carrito: solo se limpia después de que el pago confirmado esté persistido; la limpieza se ejecuta en la petición autenticada del navegador, porque el webhook no tiene acceso a su cookie de sesión. Solo se elimina si su contenido todavía coincide con el pedido pagado. Ante cancelación o error recuperable se conserva para permitir reintento; cualquier cambio posterior al inicio de pago se conserva.
- Privacidad: confirmación y lookup no exponen nombre, dirección, teléfono ni líneas a quien solo conozca una referencia. El usuario consulta sus propios pedidos autenticado.

## Datos e interfaces

Se prevé ampliar el modelo de pedido con:

- identificador Stripe Checkout Session, único cuando está presente;
- identificador Stripe PaymentIntent para asociar reembolsos posteriores;
- `payment_status` con valores validados en aplicación y base de datos;
- desglose persistido de subtotal, envío e impuestos y total cobrado;
- timestamps de pago y cierre/liberación de reserva cuando sean necesarios para auditar el ciclo.

Se prevé un registro persistente de eventos de Stripe con ID de evento único, tipo, pedido relacionado y fecha de procesamiento. No se guardarán datos de tarjeta. Las claves secretas y el secreto de firma del webhook se guardarán como secretos de entorno; no se incluirán en el repositorio.

La integración usará Checkout alojado por Stripe para que Noble no reciba ni almacene datos de tarjeta. El endpoint webhook será público por necesidad de integración, pero validará criptográficamente la firma antes de actuar.

## Errores y recuperación

- Si Stripe no crea la sesión, el pedido no debe quedar con stock retenido indefinidamente: se marca fallido y se libera la reserva de forma transaccional.
- Si llega una notificación duplicada, se responde de forma segura sin repetir efectos.
- Si se pierde un webhook o Stripe reintenta, la recepción persistida y el estado local permiten reanudar el procesamiento; la idempotencia se basa tanto en ID de evento como en estado del pedido.
- Una discrepancia de importe, moneda, asociación o firma se registra para revisión y no marca el pedido pagado.
- Una tarea de reconciliación debe detectar reservas pendientes caducadas y sesiones cuyo estado deba consultarse a Stripe, como protección ante fallos de entrega de eventos.
- El comprador puede volver a intentar pagar desde su cuenta cuando la sesión anterior haya expirado, sujeto a disponibilidad actual.

## Portes y decisiones comerciales pendientes

El checkout actual presenta entrega estándar y exprés, sin importes. Antes de implementar se deben definir:

- precio final de cada opción, impuestos incluidos o desglosados;
- umbral, si lo hubiera, para envío gratuito;
- cobertura postal exacta de Península y Baleares y tratamiento de códigos no válidos;
- cuándo expira la reserva de stock y cuánto tiempo tiene el cliente para pagar.

La cobertura se validará en servidor. La interfaz mostrará claramente los territorios disponibles y permitirá recuperar el carrito cuando una dirección quede fuera.

## Seguridad y privacidad

- No se confiará en precio, stock, estado de pago, importe ni moneda enviados por el cliente.
- La aplicación usará HTTPS en producción; secretos de Stripe separados por ambiente.
- Se verificará el webhook usando el cuerpo HTTP sin modificar y el secreto de endpoint correspondiente al ambiente.
- Se reducirán los datos personales transmitidos a Stripe a los requeridos para cobrar y emitir/mostrar el recibo.
- Los pedidos se consultarán bajo autorización de `Current.user`; referencias públicas actuales no servirán como credencial de acceso.
- Se conservarán protección CSRF en formularios web, autorización admin server-side y registros de auditoría de cambios operativos.

## Pruebas y aceptación

La implementación futura debe cubrir:

1. Rechazo de direcciones fuera de Península y Baleares en servidor.
2. Cálculo íntegro del total a partir de precio y stock actuales más portes.
3. Reserva concurrente de stock sin sobreventa y liberación exactamente una vez.
4. Creación fallida de Checkout Session y recuperación del stock.
5. Redirección a Stripe Checkout con importe, moneda, metadata y URLs esperados.
6. Firma inválida de webhook rechazada; eventos duplicados inocuos.
7. Pago confirmado solo por evento auténtico con asociación e importe correctos.
8. Pago fallido, expirado, asíncrono, tardío y reintentado.
9. Confirmación antes/después de webhook sin mostrar datos a otro usuario.
10. Carrito conservado ante cancelación y vaciado solo cuando el pedido se paga.
11. Bloqueo de transiciones administrativas mientras el pedido no está pagado.
12. Ejecución en Stripe sandbox de una compra de extremo a extremo y `bin/ci` antes de declarar la integración lista.

## Criterio de salida

La fase se podrá considerar lista para una decisión de lanzamiento cuando el flujo del sandbox sea idempotente y conciliable, ninguna ruta pública exponga información del pedido, los importes y las reglas de envío estén confirmados, y la configuración de producción (dominio, HTTPS, PostgreSQL, credenciales, correo y copias restaurables) tenga una revisión separada.
