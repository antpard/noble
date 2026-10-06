# Rediseño UX del back office con daisyUI

## Objetivo

Reorganizar `/admin` para que catálogo, pedidos, dashboard y actividad formen una sola experiencia administrativa. Toda la presentación de esas páginas debe usar exclusivamente componentes visuales de daisyUI; las utilidades Tailwind quedan reservadas a distribución, espaciado y adaptación responsive.

El rediseño reduce la repetición de encabezados, resúmenes, metadatos, enlaces y registros de actividad, manteniendo las operaciones existentes y la autorización exclusiva para administradores.

## Alcance

Incluye:

- Dashboard `/admin`.
- Listado, alta y edición de vinos, incluida la edición de stock.
- Listado y detalle de pedidos.
- Actividad administrativa e historial de cambios.
- Layout, navegación y feedback compartidos de las rutas administrativas.

No incluye cambios de negocio, de esquema, de rutas públicas, autenticación o autorización. El storefront mantiene su presentación actual.

## Principios de experiencia

1. Una navegación persistente y un mismo patrón de encabezado en todas las páginas.
2. Cada página debe responder a una tarea principal y mostrar solo la información necesaria para completarla.
3. Un dato puede aparecer como resumen y como detalle cuando cada aparición tenga un propósito distinto; no se duplican el mismo valor, botón o evento en bloques vecinos.
4. Las acciones contextuales viven junto al recurso que modifican; los enlaces de navegación no se repiten como botones dentro del contenido.
5. Los filtros mantienen una disposición horizontal en escritorio y se apilan en pantallas pequeñas, con etiquetas accesibles y controles consistentes.
6. Los estados vacíos, errores, confirmaciones y estados de negocio usan los mismos patrones en todas las secciones.

## Arquitectura visual

### Layout administrativo

Crear un layout Rails específico para las rutas `/admin`. Este layout:

- Aplica `data-theme="autumn"` en el documento completo.
- Incluye una única navegación daisyUI con Noble Admin y Dashboard, Wines, Orders y Activity.
- Omite la cabecera y el pie de la tienda pública.
- Carga los estilos compilados de Tailwind/daisyUI necesarios para el admin sin aplicar las reglas visuales del storefront.
- Presenta los mensajes flash dentro del mismo patrón visual y ancho de contenido.

El shell deja de reconstruir la navegación y el marco en cada página. Los hooks `data-admin-*` que usan pruebas o comportamiento se conservan como atributos sin estilo.

### Componentes permitidos

Los elementos de interfaz usan componentes daisyUI, por ejemplo `navbar`, `menu`, `breadcrumbs`, `card`, `stats`, `stat`, `fieldset`, `input`, `select`, `textarea`, `checkbox`, `btn`, `badge`, `alert`, `table`, `list`, `join`, `collapse` y `divider`.

Las utilidades Tailwind se limitan a clases de layout y presentación espacial como `grid`, `flex`, `gap-*`, `p-*`, `w-full`, `max-w-*`, `items-*`, `justify-*`, `overflow-*` y variantes responsive. No se crean clases CSS visuales específicas del admin. Las clases `data-admin-*` solo sirven como selectores estables para pruebas o comportamiento.

El layout administrativo no debe cargar los estilos propios del storefront que afecten genéricamente a `body`, encabezados, campos, botones, badges o enlaces. Los tokens y estados visuales dentro de `/admin` proceden del tema y componentes de daisyUI.

## Estructura por página

### Dashboard

Convertir el dashboard en una bandeja operativa con dos listas: pedidos que requieren revisión y vinos que requieren reposición. Cada fila contiene los datos mínimos para decidir y un enlace al recurso correspondiente. Cada bloque ofrece un enlace “Ver todos”.

Eliminar las tarjetas genéricas de acceso a Wines, Orders y Activity, porque duplican la navegación persistente. Eliminar también los resúmenes paralelos de pipeline, pedidos recientes y alertas cuando vuelvan a presentar los mismos elementos o estados. No mostrar estadísticas que no conduzcan a una acción distinta de las listas.

### Catálogo de vinos

- Un único panel de filtros con búsqueda, visibilidad, estado de stock, aplicar y limpiar filtros cuando estén activos.
- Un área de acciones masivas asociada a la selección. La selección y la disponibilidad de acciones deben resultar claras, sin competir visualmente con los filtros.
- Una fila por vino con nombre, productor/región/vintage si está disponible, precio, stock y visibilidad. El stock aparece una sola vez; el badge puede comunicar el estado de disponibilidad junto con la cantidad cuando sea necesario.
- Acciones Edit y Publish/Hide junto al vino. No se repiten acciones generales del catálogo en cada fila.
- Resultados vacíos mediante el mismo componente compartido.

### Alta y edición de vinos

- Un `card` de formulario con secciones por datos comerciales, descripción y stock, usando `fieldset` y controles daisyUI.
- El formulario principal incluye el stock para que se pueda editar en el mismo flujo.
- El historial detallado de cambios se centraliza en Activity. La edición puede mostrar solo un dato contextual breve sobre el último cambio, con enlace a la actividad correspondiente; no duplica snapshots completos.
- La página de alta no presenta historial ni acciones de navegación repetidas.

### Pedidos

- Un panel de filtros común con búsqueda, estado y rango de fechas.
- Los filtros de fecha usan el calendario Cally con estilos de daisyUI, selector directo de mes/año y mantienen los parámetros ISO `from`/`to`.
- El botón CSV se coloca en la cabecera del panel de resultados, no como acción de navegación global.
- Una tabla/lista daisyUI con referencia, cliente, fecha, total y estado, con acceso al detalle desde la referencia.
- Se elimina el enlace a Wines del encabezado de pedidos: la navegación persistente ya lo ofrece.
- Paginación daisyUI consistente y conteo de resultados mostrado una sola vez, si aporta contexto a los filtros.

### Detalle del pedido

- Un `card` para cliente y entrega, otro bloque de daisyUI para líneas y total, y un único badge para el estado actual.
- La acción para avanzar el estado aparece junto al estado y solo cuando la transición está permitida.
- El historial completo con actor, fecha y cambios anteriores/nuevos se conserva en Activity. El detalle muestra como máximo un resumen breve del último cambio, enlazado a Activity; no vuelve a desplegar toda la auditoría.
- No repite un botón “All orders” cuando el breadcrumb o la navegación ya resuelven el regreso.

### Activity

- Filtros para acción, administrador y fechas con los mismos controles y patrón de distribución que las demás listas.
- Cada evento presenta acción, recurso, actor, fecha y, cuando exista, los cambios antes/después como detalle del mismo evento.
- Activity es el lugar canónico para consultar snapshots de auditoría; los historiales incrustados en otras páginas se reducen a un resumen contextual.
- La paginación de Activity recorre todos los eventos filtrados sin truncar el historial, conserva filtros al cambiar de página y muestra el total encontrado.
- Estado vacío y feedback usan los componentes compartidos.

## Navegación y jerarquía

- Navegación global persistente para las cuatro áreas.
- En páginas de detalle o edición, `breadcrumbs` solo para expresar la jerarquía del recurso. No se añade un botón de regreso que repita el mismo destino.
- Un único `h1` por vista, seguido de una descripción solo si aporta información operativa.
- Las acciones principales se presentan en el encabezado o junto al objeto afectado, pero no en ambos lugares.

## Accesibilidad y responsive

- Formularios con labels visibles donde el espacio lo permita y labels accesibles en todos los casos.
- Foco visible, orden de tabulación lógico y nombres claros para botones y enlaces.
- Tablas con encabezados semánticos; en móvil, contenedor con overflow horizontal localizado o filas adaptadas usando composición daisyUI.
- Menú utilizable con teclado y sin desbordamiento horizontal a 390, 768 y 1400 px.
- Los colores de estados conservan significado textual y no dependen solo del color.

## Criterios de aceptación

1. Todas las rutas administrativas usan el layout dedicado y la navegación compartida, con tema `autumn`.
2. El admin no hereda los estilos visuales del storefront y no contiene reglas CSS visuales propias.
3. Todos los elementos visuales de `/admin` usan componentes de daisyUI; Tailwind se usa solo para layout, espacio y responsive.
4. El dashboard no duplica en estadísticas y bloques separados los mismos pedidos, vinos o acciones.
5. Cada listado y detalle muestra los datos de cada recurso una sola vez por contexto, sin enlaces que repitan la navegación principal.
6. Los eventos y snapshots de auditoría siguen siendo accesibles desde Activity después de simplificar los historiales contextuales.
7. Se conservan los filtros, operaciones, rutas, estados, permisos server-side y mensajes existentes.
8. El flujo sigue siendo usable y sin overflow a 390, 768 y 1400 px, con estados vacíos y feedback consistentes.

## Riesgos y decisiones

- Separar el layout del admin requiere confirmar cómo Propshaft publica el CSS compilado de Tailwind/daisyUI para no introducir una segunda compilación ni dejar el storefront sin estilos.
- La auditoría contiene información antes/después que hoy se presenta en páginas de detalle. La implementación debe trasladar esa información a la vista Activity antes de retirar el historial completo de esas páginas.
- El rediseño no debe eliminar ninguna operación masiva ni acción de cambio de estado; los cambios son de presentación, jerarquía y ubicación.
