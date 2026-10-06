# daisyUI para el back office — Especificación de diseño

## Objetivo

Migrar la interfaz completa del back office `/admin` al sistema de componentes daisyUI, conservando el comportamiento actual, la autorización exclusiva para administradores y la identidad visual cálida de Noble.

El storefront público queda fuera de alcance en esta iteración.

## Contexto y restricciones

- Aplicación Rails 8.1 con `tailwindcss-rails` 4 y Propshaft.
- No existe un `package.json` en el proyecto actual.
- La integración seguirá la guía oficial de daisyUI para Rails usando los módulos locales descargados de daisyUI 5.
- El back office debe seguir funcionando con ERB, Rails forms, Turbo y Stimulus sin introducir React ni una SPA.
- La autorización seguirá siendo server-side mediante `AdminAuthorization`; ocultar enlaces no es una medida de seguridad.
- Deben conservarse las rutas, textos, filtros, operaciones de catálogo, operaciones de pedidos, auditoría y mensajes existentes.
- Los atributos `data-admin-*` usados por tests y automatización se mantienen.

## Enfoque visual

Se usará daisyUI como lenguaje de componentes y Tailwind como sistema de layout. Noble mantendrá un tema claro y cálido propio:

- `base-100`: cream/paper de Noble.
- `base-content`: ink de Noble.
- `primary`: burgundy para acciones principales y navegación activa.
- `secondary`: terracotta para énfasis secundarios.
- `neutral`: ink para acciones oscuras.
- `success`, `warning`, `error`: estados de stock, pedidos y feedback.
- Bordes suaves y radios coherentes con el actual lenguaje Noble; las clases de componente serán la fuente principal de forma, espaciado y estados.

No se aplicará un tema genérico de daisyUI que sustituya la paleta de Noble.

## Integración de assets

Se añadirán los archivos locales `app/assets/tailwind/daisyui.mjs` y `app/assets/tailwind/daisyui-theme.mjs`, siguiendo la variante oficial sin Node:

```css
@import "tailwindcss";
@source not "./daisyui{,*}.mjs";
@plugin "./daisyui.mjs";
@plugin "./daisyui-theme.mjs" { }
```

La configuración debe quedar en la entrada Tailwind efectiva del proyecto. Se eliminarán las importaciones duplicadas de Tailwind y se comprobará que `bin/dev` y `bin/ci` generan los estilos sin errores.

## Mapeo de componentes

### Shell y navegación

- `admin/shell` usará `navbar`, `menu`, `breadcrumbs` o equivalentes semánticos de daisyUI según el espacio disponible.
- La navegación conservará los enlaces Dashboard, Wines, Orders y Activity.
- La navegación móvil debe seguir siendo usable con teclado y no producir overflow horizontal.
- El encabezado de página usará `hero`/layout de encabezado solo si no fuerza una escala tipográfica desproporcionada; el título seguirá siendo un único `h1`.

### Dashboard

- Métricas: `stats`/`stat`.
- Paneles operativos: `card`.
- Enlaces de acceso rápido: `card` con `btn`.
- Estados de stock y pedidos: `badge`.

### Catálogo de vinos

- Filtros: `fieldset`/`label`, `input`, `select`, `btn` y `join` cuando mejore la agrupación sin romper responsive.
- Acciones masivas: `card` o `fieldset` con `select`, `input` y `btn`.
- Resultados: `card`/`table` responsive o lista de cards, manteniendo edición, visibilidad y stock.
- Estado activo/oculto y stock: `badge` semántico.
- Sin resultados: `alert` o `card` de estado vacío.
- Formularios de alta/edición y stock: `card`, `input`, `select`, `textarea`, `checkbox`, `btn` y `alert` de errores.

### Pedidos

- Filtros en una sola fila en escritorio y apilados en móvil: `input`, `select`, `btn`.
- Acciones superiores: `join` o grupo flex de `btn`.
- Lista de pedidos: `table` responsive o `card` consistente con vinos.
- Estado del pedido: `badge` con tones existentes.
- Paginación: `join`/`btn`.
- Detalle: `card`, `badge`, `table` de líneas y `alert`/`card` para historial.

### Actividad

- Filtros con los mismos controles y dimensiones que pedidos.
- Eventos: `table` responsive o `card` con la misma estructura visual de pedidos.
- Fecha y acción: `badge`/texto secundario sin perder legibilidad.
- Estado vacío: mismo componente que vinos y pedidos.

## Compatibilidad y accesibilidad

- Labels existentes no se eliminarán; cuando se visualmente oculten, permanecerán accesibles.
- Los controles conservarán nombres, valores, errores y asociación con formularios Rails.
- Los botones seguirán usando `button_to`/`form_with` donde corresponda.
- Se conservará el foco visible y el orden de tabulación.
- Los componentes responsive se probarán a 390, 768 y 1400 píxeles.
- No se añadirán iconos dependientes de una librería externa.

## Criterios de aceptación

1. daisyUI se compila desde assets locales y `bin/dev` arranca sin errores.
2. Todas las vistas `/admin` usan clases de componentes daisyUI para sus elementos interactivos y contenedores principales.
3. No quedan reglas CSS administrativas antiguas que compitan con los componentes migrados.
4. `/admin`, `/admin/wines`, `/admin/orders` y `/admin/audit_events` mantienen sus datos, filtros, enlaces y acciones actuales.
5. Los usuarios no administradores siguen sin poder acceder a las rutas administrativas.
6. Los tests estructurales y system tests cubren componentes compartidos, estados vacíos, feedback, responsive y foco.
7. `bin/ci` pasa completo.

## Fuera de alcance

- Migración visual del storefront público.
- Cambio de modelo de datos, rutas o autorización.
- Introducción de Node, React, Vue o una SPA.
- Nuevas operaciones de negocio en vinos o pedidos.
