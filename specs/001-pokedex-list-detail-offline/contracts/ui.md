# Contrato · Rutas y UI

Lo visual (tema, tipografía, colores, distribución fina) se define en el grill visual con mockups HTML, antes de `/speckit-tasks` (D26). El tema base es Material 3 con semilla roja, claro y oscuro según el sistema. Acá va el contrato de comportamiento.

## Rutas (`go_router`, URLs con `#`; D13)

| URL | Pantalla | Notas |
|---|---|---|
| `/#/` | Listado | Pantalla inicial. |
| `/#/pokemon/{id}` | Detalle | Si `id` no cumple `^[1-9]\d{0,4}$`, muestra "no encontrado" sin consultar. Si la API responde 404, la misma pantalla. |
| Cualquier otra | "No encontrado" | Con un acceso al listado. |

Atrás y adelante del navegador recorren estas rutas, y al volver, el listado conserva su posición (FR-012).

## Layouts por ancho (D6; FR-020 a FR-022)

| Ancho | Listado | Detalle |
|---|---|---|
| Menos de 600 px | Una columna | Pantalla aparte, imagen arriba |
| De 600 a 839 px | Grilla con tarjetas de hasta unos 200 px | Pantalla aparte, imagen arriba |
| 840 px o más (y teléfonos en horizontal) | Grilla con más columnas | Pantalla aparte, centrada, imagen al costado, texto de unos 70 caracteres por línea |
| Más de 1200 px | El contenido se centra con un ancho máximo de 1200 px | Igual que el anterior |

## Estados visibles

| Pantalla | Estado | Qué se ve |
|---|---|---|
| Listado | Cargando | Esqueleto con animación sutil, estática si el sistema pide reducir movimiento (FR-032) |
| Listado | Con datos | Ítems con nombre, `#025` e imagen; indicador sutil al pie mientras llega la página siguiente |
| Listado | Final | "Llegaste al final de la Pokédex" (texto exacto en el ARB) |
| Listado | Vacío | Mensaje de estado vacío |
| Listado | Error sin datos | Mensaje en lenguaje llano y botón "Reintentar" |
| Listado | Falla al cargar más | Lo cargado sigue visible; al pie, un aviso con "Reintentar" |
| Detalle | Cargando | Nombre, número e imagen del listado (si se llegó desde ahí), y esqueleto en estadísticas y habilidades |
| Detalle | Con datos | Imagen grande, tipos, altura ("0,4 m"), peso ("6,0 kg"), 6 estadísticas con barra y habilidades (marca la oculta) |
| Detalle | Error / no encontrado | Mensaje, "Reintentar" (solo en error) y volver al listado |
| Global | Sin red | Franja fija bajo la barra superior: "Sin conexión, datos descargados hace …" |
| Global | Red restablecida | La misma franja: "Conexión restablecida" con el botón "Actualizar" |

## Refrescar (FR-030)

- **Pantallas táctiles:** se desliza hacia abajo desde el principio.
- **Web y escritorio:** botón "Refrescar" en la barra superior.
- **Listado:** trae de nuevo la primera página y arma la lista desde ahí.
- **Sin red:** el gesto termina, los datos quedan y se ve la franja.

## Interacción en escritorio y accesibilidad (FR-025, FR-028)

- **Mouse:** hover con resaltado, cursor de mano y rueda.
- **Teclado:** Tab con foco visible y Enter para abrir.
- **Etiquetas:** cada ítem se anuncia como "{Nombre}, número {n}", la imagen tiene una etiqueta descriptiva y los botones dicen su acción. El harness E2E usa estas mismas etiquetas (D19).
