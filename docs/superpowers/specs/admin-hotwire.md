# Hotwire en el back office `/admin`

## Objetivo

Usar Turbo y Stimulus en todas las interacciones del back office donde mejoren la respuesta y la continuidad del trabajo, manteniendo Rails, ERB, la autorización actual y el comportamiento funcional existente.

## Estado actual

- `turbo-rails` y `stimulus-rails` ya están instalados; `application.js` carga Turbo y Stimulus.
- Turbo Drive ya acelera enlaces y formularios HTML del admin.
- Stimulus ya gestiona la selección múltiple del catálogo y el selector de fechas.
- Los filtros, la paginación y varias mutaciones aceptan HTML y reemplazan la página completa; no hay respuestas Turbo Stream del admin.

## Diseño

### Navegación y filtros

- Mantener Turbo Drive para navegación entre pantallas, formularios y redirecciones existentes.
- Envolver resultados de listas y controles asociados en Turbo Frames: catálogo de vinos, pedidos, actividad y paginación.
- Hacer que los filtros GET actualicen su frame, preservando parámetros en los enlaces de paginación y dejando los filtros serializados en la URL para compartir, recargar y usar Atrás/Adelante.
- Mantener el export CSV como descarga nativa (`data-turbo="false"`), nunca como petición al frame/stream; su enlace debe reflejar los filtros vigentes.
- No añadir autoenvío de filtros ni búsqueda mientras se escribe en esta etapa; los formularios siguen explícitos y accesibles.

### Acciones y formularios

- Responder con Turbo Streams a operaciones que cambian contenido visible: publicar/ocultar vino, actualizar stock, acción masiva, cambio de estado del pedido y cambios válidos de formularios de vino.
- Actualizar los fragmentos afectados y los mensajes de estado mediante streams, sin recargar toda la pantalla. Si una mutación cambia la pertenencia de un registro al filtro actual, retirar su fila del resultado; si cambia el contenido visible, volver a renderizarla.
- Enviar errores de validación de formularios con estado `422` y reemplazar el formulario por su render con errores, manteniendo valores ingresados y foco/lectura accesible del mensaje.
- Conservar las confirmaciones Turbo existentes para las acciones masivas y las redirecciones HTML como fallback.
- Mantener autorización, auditoría, transacciones y reglas de negocio del servidor como fuente de verdad; Turbo no altera estas garantías.

### Stimulus

- Mantener Stimulus para la selección múltiple y el selector de fecha.
- Usarlo solo para comportamiento local de interfaz que no corresponde al servidor: habilitar controles, manejar menús/diálogos o mejorar envío de filtros, si una necesidad concreta lo requiere.
- No duplicar en JavaScript estado, validación o reglas que pertenecen al servidor.

### Cobertura por pantalla

| Pantalla | Mejora Hotwire |
| --- | --- |
| Dashboard | Turbo Drive para navegación; sus tarjetas de resumen permanecen como contenido HTML server-rendered. |
| Vinos | Frame para filtros/resultados; Streams para visibilidad, stock y acciones masivas; respuestas Turbo para crear/editar y sus errores. |
| Pedidos | Frame para filtros, resultados y paginación; Streams al actualizar estado en el detalle. La descarga CSV permanece normal. |
| Actividad | Frame para filtros, resultados y paginación; navegación a registros relacionados continúa usando Turbo Drive. |

## Requisitos

- Cada pantalla debe seguir funcionando como HTML cuando la petición no solicita Turbo Frame/Stream y cuando JavaScript está deshabilitado, con la funcionalidad equivalente disponible mediante recarga normal.
- Los IDs de frames/targets deben ser estables y específicos por área para evitar actualizar la lista o el formulario equivocado.
- Una respuesta Turbo Frame debe incluir el frame solicitado; una respuesta Stream debe actualizar solo los fragmentos afectados.
- Los filtros deben preservar parámetros, estado actual de paginación y URL navegable.
- La descarga CSV, las autorizaciones, los mensajes de validación y el registro de auditoría deben conservar su semántica actual.
- No se agregan dependencias de frontend ni se separan el back office y la tienda en una SPA.

## Fuera de alcance

- Actualización en tiempo real por WebSocket o polling.
- Búsqueda automática al teclear, autosave, edición inline, paginación infinita o rediseño visual.
- Cambios al storefront, pagos, autenticación, roles o reglas de negocio.

## Criterios de aceptación

1. Navegar, filtrar y paginar listas del admin reemplaza sus frames y mantiene URL, historial y parámetros.
2. Las mutaciones exitosas actualizan los datos afectados y el feedback sin recarga completa.
3. Los errores de validación actualizan el formulario con estado HTTP correcto y conservan las entradas.
4. La selección masiva y el selector de fecha siguen funcionando tras reemplazos Turbo.
5. Export CSV conserva su descarga y filtros aplicados.
6. Las respuestas HTML completas y la autorización de admin siguen funcionando.
7. El sistema de auditoría registra los mismos cambios que antes.
