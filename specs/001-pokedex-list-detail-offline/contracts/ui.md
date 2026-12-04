# Contrato · Rutas y UI

Lo visual se cerró en el grill visual (D27, D28 y D30), con mockups en `docs/mockups/`. Ver [Identidad visual](#identidad-visual) al final. Acá va el contrato de comportamiento.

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
| Menos de 600 px | Una columna de tarjetas | Pantalla aparte, imagen arriba |
| De 600 a 839 px | Grilla con tarjetas de hasta unos 200 px | Pantalla aparte, imagen arriba |
| 840 px o más (y teléfonos en horizontal) | Grilla con más columnas | Pantalla aparte, centrada, imagen al costado, texto de unos 70 caracteres por línea |
| Más de 1200 px | El contenido se centra con un ancho máximo de 1200 px | Igual que el anterior |

## Estados visibles

| Pantalla | Estado | Qué se ve |
|---|---|---|
| Listado | Cargando | Esqueleto con animación sutil, estática si el sistema pide reducir movimiento (FR-032) |
| Listado | Con datos | Tarjetas teñidas con el color de cada Pokémon (ver Identidad visual). Mientras llega la página siguiente, una barra lineal fina pegada al borde inferior de la pantalla |
| Listado | Final | "Llegaste al final de la Pokédex" (texto exacto en el ARB) |
| Listado | Vacío | Mensaje de estado vacío |
| Listado | Error sin datos | Mensaje en lenguaje llano y botón "Reintentar" |
| Listado | Falla al cargar más | Lo cargado sigue visible; al pie, un aviso con "Reintentar" |
| Detalle | Cargando | Nombre, número e imagen del listado (si se llegó desde ahí), y esqueleto en estadísticas y habilidades |
| Detalle | Con datos | Cabecera del color del Pokémon con la imagen grande, el número, el nombre y los tipos en píldoras. Abajo: altura ("0,4 m"), peso ("6,0 kg"), las 6 estadísticas con barras del color de la cabecera y las habilidades (marca la oculta) |
| Detalle | Error / no encontrado | Mensaje, "Reintentar" (solo en error) y volver al listado |
| Global | Sin red | Franja fija bajo la barra superior, en gris neutro: "Sin conexión, datos descargados hace …" |
| Global | Red restablecida | La misma franja, en un tono suave: "Conexión restablecida" con el botón "Actualizar" |

## Refrescar (FR-030)

- **Pantallas táctiles:** se desliza hacia abajo desde el principio.
- **Web y escritorio:** botón "Refrescar" en la barra superior.
- **Listado:** trae de nuevo la primera página y arma la lista desde ahí.
- **Sin red:** el gesto termina, los datos quedan y se ve la franja.

## Interacción en escritorio y accesibilidad (FR-025, FR-028)

- **Mouse:** hover con resaltado, cursor de mano y rueda.
- **Teclado:** Tab con foco visible y Enter para abrir.
- **Etiquetas:** cada ítem se anuncia como "{Nombre}, número {n}", la imagen tiene una etiqueta descriptiva y los botones dicen su acción. El harness E2E usa estas mismas etiquetas (D19).

## Identidad visual

Decidida en D27, D28 y D30. Los mockups de referencia están en `docs/mockups/` (V1 a V8).

- **Esquema:** Material 3 `fidelity` con semilla #E21C25. La barra superior va en rojo con texto blanco. Las superficies son neutras: casi blanco en modo claro y grafito en modo oscuro.
- **Tarjeta del listado (FR-037):**
  - Fondo del color del Pokémon al 10 %.
  - Sprite en un círculo blanco con borde rojo.
  - El número va de fondo, en grande y en blanco semitransparente.
  - Sin color, la tarjeta es neutra.
- **Cabecera del detalle (FR-038):** del color del Pokémon. Si no hay, del tipo principal. El texto va blanco u oscuro según el contraste.
- **Tipos (FR-039):** píldoras con el color del tipo. El texto va blanco u oscuro según el contraste AA.

  | Tipo | Color | Tipo | Color | Tipo | Color |
  |---|---|---|---|---|---|
  | Acero | #60A1B8 | Fantasma | #704170 | Planta | #3FA129 |
  | Agua | #2980EF | Fuego | #E62829 | Psíquico | #EF4179 |
  | Bicho | #91A119 | Hada | #EF70EF | Roca | #AFA981 |
  | Dragón | #5060E1 | Hielo | #3FD8FF | Siniestro | #50413F |
  | Eléctrico | #FAC000 | Lucha | #FF8000 | Tierra | #915121 |
  | Normal | #9FA19F | Veneno | #9141CB | Volador | #81B9EF |

- **Estadísticas:** barras de un solo color, el de la cabecera, con el valor al lado.
- **Carga:** un esqueleto con una animación sutil; mientras llega la página siguiente, una barra lineal fina al pie. Con "reducir movimiento", los dos quedan estáticos.
- **Marca:** sin la Poké Ball, el logo ni la tipografía de marca. El README aclara que es un proyecto de fans, sin afiliación.
