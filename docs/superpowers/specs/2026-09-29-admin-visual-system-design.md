# Especificación visual del back office administrativo

## Objetivo

Unificar la experiencia visual de `/admin`, `/admin/wines`, `/admin/orders` y `/admin/audit-events` para que el back office se perciba como una única herramienta operativa. La interfaz debe priorizar lectura rápida, acciones seguras y consistencia responsive, manteniendo el storefront separado visualmente.

## Alcance

Incluye layout, navegación, componentes visuales, estados, formularios, filtros, listados, feedback, responsive y accesibilidad del área administrativa.

No incluye cambios de dominio en vinos, pedidos, stock, auditoría, autenticación ni nuevas capacidades funcionales salvo las necesarias para presentar correctamente los estados existentes.

## Principios de diseño

- **Operativo primero:** métricas y alertas accionables aparecen antes que contenido secundario.
- **Una misma gramática:** las mismas estructuras sirven para dashboard, listados, detalle e historial.
- **Densidad controlada:** suficiente información visible para trabajar rápido, sin convertir las pantallas en tablas comprimidas.
- **Estados explícitos:** stock, visibilidad, pedidos, errores y estados vacíos tienen una presentación consistente.
- **Acciones seguras:** las acciones destructivas, masivas o irreversibles requieren confirmación y jerarquía visual clara.
- **Accesible por defecto:** color, foco, labels, teclado y responsive forman parte del componente, no de una revisión posterior.

## Sistema visual

### Tokens

Crear tokens administrativos derivados de la paleta existente:

- Superficies: fondo administrativo, superficie elevada y superficie destacada.
- Texto: principal, secundario, deshabilitado e invertido.
- Bordes: normal, fuerte y foco.
- Semántica: éxito, advertencia, peligro e información.
- Espaciado, radios, sombras y alturas de controles compartidos.

No introducir una segunda paleta independiente; los tokens deben conservar la identidad cálida existente y aumentar el contraste operativo donde sea necesario.

### Tipografía y jerarquía

- Un título principal por pantalla.
- Eyebrow para contexto (`Back office`, `Orders`, etc.).
- Títulos de sección consistentes.
- Texto auxiliar para descripciones, fechas y metadatos.
- Números de métricas con énfasis, sin competir con el título de página.

## Componentes compartidos

### Admin shell

Todas las pantallas usarán un contenedor común con:

- Cabecera de página.
- Título y descripción opcional.
- Acciones principales alineadas de forma uniforme.
- Navegación entre las áreas principales.
- Mensajes flash con tratamiento común.

### Navegación

El dashboard, catálogo, pedidos y actividad deben poder alcanzarse desde una navegación administrativa consistente. En pantallas pequeñas la navegación debe mantenerse usable sin desbordamiento horizontal.

### Filtros

Un patrón compartido para vinos, pedidos y actividad:

- Barra horizontal en escritorio.
- Reflujo a una o dos columnas en móvil.
- Labels accesibles.
- Botón de aplicar y enlace para limpiar cuando corresponda.
- Contador de resultados.
- Preservación de filtros al paginar o exportar.

### Listados

Cada listado debe definir de forma uniforme:

- Cabecera y contexto.
- Fila o tarjeta de recurso.
- Estado principal.
- Metadatos secundarios.
- Acciones de fila.
- Estado vacío.
- Paginación cuando aplique.

### Estados y badges

Usar componentes con estructura y semántica compartidas para:

- `Active` / `Hidden`.
- `In stock` / `Low stock` / `Out of stock`.
- `Received` / `Preparing` / `Shipped`.
- Éxito, advertencia, error e información.

El texto debe comunicar el estado; el color solo lo refuerza.

### Formularios y acciones

- Panel de formulario común.
- Campos agrupados por contexto.
- Errores cerca del campo y resumen accesible cuando proceda.
- Botón primario único por contexto.
- Botones secundarios y destructivos claramente diferenciados.
- Confirmación para operaciones masivas.

## Aplicación por pantalla

### `/admin`

Orden visual:

1. Métricas operativas.
2. Alertas de stock y pedidos pendientes.
3. Actividad reciente o pedidos recientes.
4. Accesos a las cuatro áreas principales.

Las tarjetas de métricas deben enlazar a un listado ya filtrado cuando exista una acción asociada.

### `/admin/wines`

- Mantener búsqueda y filtros en el patrón común.
- Selección masiva visualmente integrada en cada fila.
- Barra de operaciones masivas claramente separada de los filtros.
- Acciones de fila con el mismo tamaño y jerarquía.
- Stock y visibilidad visibles sin entrar en edición.
- Estado vacío diferenciado entre “sin resultados” y “catálogo vacío”.

### `/admin/orders`

- Filtros de búsqueda, estado y fecha en la misma barra.
- Contador de resultados y exportación como acciones secundarias.
- Filas con referencia, cliente, importe y estado en el mismo orden visual.
- Paginación consistente con el resto del back office.
- Detalle con acción de avance de estado y bloque de historial claramente diferenciados.

### `/admin/audit-events`

- Filtros comunes con vinos y pedidos.
- Eventos como timeline/listado legible, no como JSON crudo.
- Actor, acción, recurso, fecha y cambios visibles con jerarquía estable.
- Estados vacíos y filtros sin resultados explícitos.

### Formularios y detalles

Las pantallas de edición de vinos y detalle de pedidos deben compartir el mismo ancho, panel, espaciado, tratamiento de errores e historial contextual.

## Responsive

- Escritorio: layout de una columna principal con paneles en dos o tres columnas solo cuando la relación sea clara.
- Tablet: reducción progresiva de columnas manteniendo acciones accesibles.
- Móvil: una columna, filtros apilados, acciones a ancho completo y filas convertidas en bloques legibles.
- Objetivos de comprobación: 390 px, 768 px y escritorio.
- No debe haber scroll horizontal causado por filtros, tablas, botones o navegación.

## Accesibilidad

- Un único `h1` por pantalla.
- Labels asociados a todos los controles.
- Focus visible y contraste suficiente.
- Estados expresados mediante texto además de color.
- Acciones masivas y confirmaciones anunciables por tecnologías de asistencia.
- Orden de tabulación lógico.
- Links y botones con nombres descriptivos.

## Criterios de aceptación

- Las cuatro áreas administrativas comparten el mismo shell, tokens, filtros, botones, estados y tratamiento de feedback.
- No existen estilos específicos duplicados cuando el componente compartido cubre el caso.
- Dashboard, listados, detalle, formularios e historial mantienen la misma densidad y jerarquía.
- La experiencia funciona en 390 px, 768 px y escritorio sin overflow horizontal.
- La navegación por teclado y los estados de error son utilizables.
- Los tests estructurales existentes siguen pasando y se añaden regresiones para componentes compartidos y responsive.
- No cambia el comportamiento de negocio ni la autorización de admin.

## Entrega por fases

1. Tokens, shell y navegación.
2. Componentes de filtros, listados, estados y feedback.
3. Aplicación a dashboard y vinos.
4. Aplicación a pedidos y actividad.
5. Formularios, detalle, responsive y accesibilidad.
6. Limpieza de duplicaciones, documentación y verificación completa.
