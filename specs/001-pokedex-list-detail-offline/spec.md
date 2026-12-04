# Feature Specification: Pokédex con listado paginado, detalle y offline

**Feature Branch**: `001-pokedex-list-detail-offline`

**Created**: 2026-12-03

**Status**: Draft

**Input**: User description: "Pokédex en Flutter (iOS, Android y Web) a partir de challenge/ENUNCIADO.md. Historias priorizadas: P1 listado online paginado con estados loading/error/empty e imagen sin N+1; P2 detalle desde /pokemon/{id}; P3 offline con datos persistidos; P4 responsive (2 layouts), landscape y navegación web con URLs. Fuera de alcance: búsqueda, favoritos, filtros por tipo, animaciones elaboradas."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Explorar la Pokédex con conexión (Priority: P1)

Una persona abre la app y ve la Pokédex: una lista de Pokémon con nombre, número e imagen chica, en orden de número. A medida que baja, aparecen más Pokémon sin que tenga que hacer nada, hasta llegar al final del catálogo. Mientras algo carga, lo ve; si algo falla, entiende qué pasó y puede reintentar.

**Why this priority**: Es la pantalla principal y lo primero que pide el enunciado. Sola ya es un producto que se puede mostrar: sin listado no hay Pokédex.

**Independent Test**: Con conexión, abrir la app, ver la primera página con nombre, número e imagen y bajar hasta que carguen dos páginas más. Repetir con el servicio caído para ver el error y el reintento. No necesita el detalle ni el modo offline.

**Acceptance Scenarios**:

1. **Given** hay conexión y es la primera vez que se abre la app, **When** se abre, **Then** se ve un indicador de carga y después los primeros 20 Pokémon en orden de número, cada uno con nombre, número (`#001`) e imagen.
2. **Given** la primera página está visible, **When** la persona llega cerca del final de la lista, **Then** se cargan los 20 siguientes a continuación, con un indicador al pie mientras llegan, sin repetir ni saltear ningún Pokémon.
3. **Given** ya se cargó el último Pokémon del catálogo, **When** la persona llega al final, **Then** no se piden más páginas y se indica que es el final de la lista.
4. **Given** falla la carga inicial, **When** termina el intento, **Then** se ve un mensaje entendible (por ejemplo, "No hay conexión") y un botón "Reintentar" que vuelve a intentarlo.
5. **Given** hay páginas cargadas y falla la siguiente, **When** termina el intento, **Then** lo ya cargado sigue visible y al pie aparece un aviso con "Reintentar" para esa página.
6. **Given** el servicio responde sin ningún Pokémon, **When** termina la carga, **Then** se ve un estado vacío con un mensaje, no una pantalla en blanco ni un error.
7. **Given** la imagen de un Pokémon todavía no llegó o no se pudo cargar, **When** se ve su ítem, **Then** ocupa el mismo lugar un reemplazo y el resto del ítem y de la lista se ven con normalidad.
8. **Given** un lector de pantalla activo, **When** la persona recorre el listado, **Then** cada ítem se anuncia con nombre y número (por ejemplo, "Pikachu, número 25") y los botones con su acción ("Reintentar").

---

### User Story 2 - Ver el detalle de un Pokémon (Priority: P2)

Desde el listado, la persona toca un Pokémon y ve su ficha: imagen grande, nombre, número, tipos, altura, peso, estadísticas base y habilidades. Después vuelve al listado y sigue donde estaba.

**Why this priority**: Es el segundo requisito del enunciado y le da sentido al listado. Para llegar hace falta el listado (P1), pero se puede probar entrando directo a un Pokémon.

**Independent Test**: Tocar un Pokémon del listado (o abrir directamente el detalle del número 25) y comparar cada dato con el servicio. Forzar un error y comprobar el reintento. Volver y comprobar que el listado quedó igual.

**Acceptance Scenarios**:

1. **Given** el listado está visible, **When** la persona toca un Pokémon, **Then** se abre su detalle con imagen grande, nombre, número, tipos, altura en metros, peso en kilogramos, las seis estadísticas base con su valor y una barra proporcional, y sus habilidades (indicando cuál es oculta).
2. **Given** se llegó al detalle desde el listado, **When** el detalle todavía está cargando, **Then** se ven de inmediato el nombre, el número y la imagen que ya se conocían, y un indicador de carga para el resto.
3. **Given** falla la carga del detalle, **When** termina el intento, **Then** se ve un mensaje entendible con "Reintentar" y la opción de volver al listado.
4. **Given** la persona está en un detalle al que llegó desde el listado, **When** vuelve, **Then** el listado aparece en la misma posición, con lo que ya estaba cargado y sin volver a pedirlo.

---

### User Story 3 - Usar la Pokédex sin conexión (Priority: P3)

Lo que la persona ya vio queda guardado en el dispositivo. Si después abre la app sin conexión (modo avión, sin señal, red caída), sigue viendo el listado y los detalles que había abierto, con un aviso claro de que está sin conexión y de cuándo son esos datos. Lo que nunca vio no está disponible, y la app se lo explica. Con conexión, la app no vuelve a descargar lo que ya tiene y sigue vigente.

**Why this priority**: Es el tercer requisito del enunciado y el que más muestra robustez. Se apoya en P1 y P2, porque guarda lo que esas pantallas muestran.

**Independent Test**: Con conexión, ver tres páginas y abrir dos detalles. Cerrar la app, cortar la red y volver a abrirla: tienen que verse esas páginas y esos detalles, con el aviso. Abrir un detalle no visto tiene que dar un error con reintentar.

**Acceptance Scenarios**:

1. **Given** con conexión se vieron 3 páginas y 2 detalles, **When** la app se cierra, se corta la conexión y se vuelve a abrir, **Then** se ven esas 3 páginas y se pueden abrir esos 2 detalles, con un aviso "Sin conexión" que dice de cuándo son los datos.
2. **Given** no hay conexión y se muestran páginas guardadas, **When** la persona llega al final de lo guardado, **Then** se indica que no se pueden cargar más sin conexión, con "Reintentar", y lo guardado sigue visible.
3. **Given** no hay conexión, **When** se abre un detalle que nunca se vio, **Then** se ve un mensaje que explica que hace falta conexión, con "Reintentar" y la opción de volver.
4. **Given** no hay conexión y no hay nada guardado (primer uso), **When** se abre la app, **Then** se ve un error de pantalla completa con "Reintentar".
5. **Given** se muestran datos guardados por falta de conexión, **When** vuelve la conexión y la persona reintenta, **Then** los datos se reemplazan por los del servicio y el aviso desaparece.
6. **Given** hay datos guardados ya vencidos y hay conexión, **When** se abre la pantalla, **Then** se ven los guardados al instante (sin pantalla de carga) y se actualizan solos si el servicio trae algo distinto.
7. **Given** hay datos guardados todavía vigentes, **When** se abre la pantalla, **Then** se muestran sin hacer ninguna consulta al servicio.

---

### User Story 4 - Pantallas grandes, landscape y web (Priority: P4)

La app se adapta al espacio. En un teléfono es una lista de una columna y el detalle se abre aparte. En una tablet, en el escritorio o con el teléfono en horizontal aprovecha el ancho con una grilla y, en pantallas anchas, muestra lista y detalle lado a lado. En el navegador se comporta como una web: cada pantalla tiene su dirección, el botón atrás funciona, se puede compartir el link de un Pokémon y se usa cómodamente con mouse y teclado.

**Why this priority**: Cubre el último requisito del enunciado (web, responsive y landscape). Mejora cómo se ven y se usan P1 a P3, pero no agrega datos nuevos; por eso va último.

**Independent Test**: Abrir la app en el navegador, cambiar el ancho de la ventana por los tres rangos y ver los tres layouts. Pegar la dirección de un Pokémon en una pestaña nueva. Usar atrás y adelante. Rotar un teléfono en el listado y en el detalle.

**Acceptance Scenarios**:

1. **Given** el ancho es menor a 600 px, **When** se ve el listado, **Then** es una sola columna y tocar un Pokémon abre el detalle en otra pantalla.
2. **Given** el ancho está entre 600 y 1024 px, **When** se ve el listado, **Then** es una grilla de al menos 2 columnas (más columnas cuanto más ancho) y el detalle se abre en otra pantalla.
3. **Given** el ancho es de 1024 px o más, **When** la persona elige un Pokémon, **Then** el listado queda a la izquierda, el detalle se muestra a la derecha y, en web, la dirección cambia a la de ese Pokémon.
4. **Given** un teléfono en el listado o en el detalle, **When** se rota a horizontal, **Then** el listado usa más columnas, el detalle pone la imagen al costado de los datos, nada queda cortado y no se pierde la posición ni se vuelve a cargar lo ya cargado.
5. **Given** la app web, **When** se abre directamente la dirección de un Pokémon (por ejemplo `/pokemon/25`), **Then** se ve el detalle de Pikachu y el botón atrás del navegador lleva al listado.
6. **Given** la app web, **When** la persona va del listado a un detalle y usa atrás y adelante del navegador, **Then** cada paso muestra la pantalla correcta y el listado conserva su posición.
7. **Given** la app web o de escritorio con mouse, **When** la persona pasa el mouse sobre un Pokémon, **Then** el ítem se resalta y el cursor es de mano; además, la rueda hace scroll y el contenido no se estira más allá de 1200 px aunque la ventana sea más ancha.
8. **Given** la app web, **When** se abre una dirección con un identificador inválido (por ejemplo `/pokemon/abc` o `/pokemon/0`) o con un número que no existe, **Then** se ve una pantalla "Pokémon no encontrado" con un acceso al listado; los identificadores inválidos ni siquiera se consultan al servicio.
9. **Given** la app web o de escritorio con teclado, **When** la persona recorre el listado con Tab, **Then** el ítem con foco se distingue a simple vista y Enter abre su detalle.

---

### Edge Cases

- **Scroll rápido o eventos repetidos:** si se pide la siguiente página mientras otra está en camino, se hace un solo pedido; nunca aparecen ítems repetidos.
- **Pantalla que no se llena:** en pantallas grandes, si la primera página no alcanza para hacer scroll, se siguen cargando páginas hasta llenar la pantalla (o se ofrece "Cargar más").
- **Conexión lenta:** una consulta sin respuesta en 15 segundos se trata como falta de conexión (se muestra lo guardado si lo hay; si no, un error con reintentar).
- **Conexión que va y viene:** si falla una página en el medio, se reintenta solo esa página; lo ya cargado no se pierde.
- **Datos guardados dañados o de una versión anterior de la app:** se descartan sin mostrar errores y se vuelven a pedir; la app nunca se cierra por eso.
- **Datos guardados borrados** (el navegador limpió el sitio, ventana privada, se borraron los datos de la app): la app se comporta como en el primer uso.
- **Imágenes sin conexión:** se muestran las que el dispositivo o el navegador conservó; las demás muestran el reemplazo. No se descargan imágenes por adelantado.
- **Pokémon sin imagen** en el repositorio de imágenes (pasa con algunas formas alternativas): se muestra el reemplazo.
- **Formas alternativas** (números desde 10001, que el servicio incluye al final del catálogo): se muestran como cualquier otro Pokémon, con su número tal cual.
- **Nombres compuestos** (`mr-mime`, `nidoran-f`): se muestran legibles ("Mr Mime", "Nidoran F"), sin reglas especiales por nombre.
- **Pantalla ancha sin selección:** el panel de detalle invita a elegir un Pokémon.
- **Link directo en pantalla ancha:** abrir `/pokemon/25` con 1024 px o más muestra el listado y, al lado, el detalle de ese Pokémon.
- **Cambio de tamaño o rotación con algo cargando:** no se pierde el estado ni se repiten pedidos.
- **Link directo sin conexión:** si ese detalle estaba guardado, se muestra con el aviso; si no, error con reintentar y acceso al listado.
- **Web sin conexión desde el arranque:** la app web necesita conexión para cargarse la primera vez; el modo offline en web cubre los datos con la app ya cargada (ver Assumptions).

## Requirements *(mandatory)*

### Functional Requirements

**Listado**

- **FR-001**: El sistema DEBE mostrar un listado de Pokémon obtenido del servicio de datos, en el orden en que lo entrega el servicio (por número).
- **FR-002**: Cada ítem DEBE mostrar el nombre legible, el número con al menos tres dígitos (`#001`, `#025`, `#1025`) y una imagen chica.
- **FR-003**: El listado DEBE cargarse en páginas de 20 y pedir la siguiente automáticamente cuando la persona se acerca al final. Si lo mostrado no alcanza para llenar la pantalla, DEBE seguir cargando páginas.
- **FR-004**: El sistema DEBE dejar de pedir páginas cuando el servicio indica que no hay más, y mostrar que se llegó al final.
- **FR-005**: El sistema NO DEBE tener más de un pedido en curso para la misma página ni mostrar ítems repetidos.
- **FR-006**: El sistema NO DEBE hacer consultas adicionales por cada ítem del listado: el nombre, el número y la imagen salen de una sola consulta por página (la imagen se obtiene a partir del número).
- **FR-007**: El listado DEBE distinguir estos estados: cargando por primera vez, con datos, cargando más, vacío, error inicial con reintentar, y error al cargar más con reintentar sin perder lo ya cargado.
- **FR-008**: Cada imagen DEBE mostrar un reemplazo del mismo tamaño mientras carga y otro si falla, sin mover ni romper el resto del diseño.

**Detalle**

- **FR-009**: Al elegir un Pokémon, el sistema DEBE mostrar su detalle, obtenido de la consulta de detalle individual del servicio (por número).
- **FR-010**: El detalle DEBE mostrar imagen grande, nombre, número, tipos, altura en metros, peso en kilogramos, las seis estadísticas base (valor y barra proporcional al máximo posible) y las habilidades, indicando cuál es oculta.
- **FR-011**: El detalle DEBE distinguir los estados cargando, con datos, error con reintentar y "no encontrado".
- **FR-012**: Volver del detalle al listado DEBE conservar la posición y lo ya cargado, sin volver a pedirlo.

**Offline y uso de datos**

- **FR-013**: El sistema DEBE guardar en el dispositivo las páginas del listado y los detalles que la persona vio, de modo que sigan disponibles después de cerrar la app. Solo se guarda lo que muestran las pantallas, no la respuesta completa del servicio.
- **FR-014**: Cuando hay datos guardados, el sistema DEBE mostrarlos de inmediato y, si hace falta actualizarlos, reemplazarlos por los del servicio cuando lleguen. Ante cualquier diferencia, gana lo que entrega el servicio.
- **FR-015**: Sin conexión y con datos guardados, el sistema DEBE mostrarlos con un aviso visible de "Sin conexión" que indique su antigüedad (por ejemplo, "datos de hace 3 h") y ofrezca reintentar.
- **FR-016**: Sin conexión y sin datos guardados, el sistema DEBE mostrar un error que explique que hace falta conexión, con reintentar.
- **FR-017**: El sistema NO DEBE volver a consultar datos guardados mientras sigan vigentes según la vigencia que declara el servicio (hoy, 24 horas). Los vencidos se muestran igual y se revalidan, sin volver a transferir el contenido completo cuando no cambió.
- **FR-018**: Cada dato guardado DEBE registrar su versión de formato y el momento en que se obtuvo. Si la versión no coincide con la actual o el dato está dañado, se descarta y se vuelve a pedir, sin errores visibles ni cierres de la app.
- **FR-019**: El guardado y la lectura sin conexión DEBEN funcionar igual en iOS, Android y web.

**Layouts, landscape y web**

- **FR-020**: La app DEBE tener al menos dos layouts según el ancho: una columna por debajo de 600 px y una grilla de varias columnas desde 600 px.
- **FR-021**: Desde 1024 px de ancho, la app DEBE mostrar el listado y el detalle lado a lado.
- **FR-022**: La app DEBE soportar la orientación horizontal en teléfonos y tablets sin contenido cortado ni desbordado; rotar NO DEBE hacer perder la posición ni repetir cargas.
- **FR-023**: En web, el listado y cada detalle DEBEN tener una dirección propia (el detalle, por número) que se pueda abrir directamente, compartir y recorrer con atrás y adelante del navegador.
- **FR-024**: Una dirección de detalle cuyo identificador no sea un número entero positivo DEBE llevar a "Pokémon no encontrado" sin consultar al servicio; un número que el servicio no conoce DEBE llevar a la misma pantalla.
- **FR-025**: En web y escritorio, los elementos que se pueden tocar DEBEN resaltarse al pasar el mouse y mostrar el cursor de mano; el scroll DEBE funcionar con rueda y trackpad; el contenido DEBE tener un ancho máximo de 1200 px; y la app DEBE poder recorrerse con teclado (foco visible y Enter para abrir).

**Errores, accesibilidad y privacidad**

- **FR-026**: Los mensajes de error DEBEN estar en lenguaje llano, sin códigos técnicos, y distinguir "sin conexión", "no encontrado" y "algo salió mal".
- **FR-027**: Una consulta al servicio que no responde en 15 segundos DEBE tratarse como falta de conexión.
- **FR-028**: Los ítems, las imágenes y los botones DEBEN tener etiquetas accesibles descriptivas (por ejemplo, "Pikachu, número 25"), útiles para lectores de pantalla y para las pruebas automáticas.
- **FR-029**: La app NO DEBE pedir, guardar ni enviar datos personales, ni incluir credenciales; solo DEBE comunicarse con el servicio de datos y con el de imágenes, siempre por conexiones cifradas.

### Key Entities *(include if feature involves data)*

- **Pokémon (resumen)**: lo que muestra el listado. Número, nombre e imagen chica (se deriva del número).
- **Página del listado**: un tramo del catálogo. Los Pokémon del tramo, desde qué posición empieza, si hay más después y el total del catálogo.
- **Detalle de Pokémon**: la ficha. Número, nombre, imagen grande, tipos (uno o dos, en orden), altura, peso, estadísticas base (nombre y valor) y habilidades (nombre y si es oculta).
- **Dato guardado**: una página o un detalle persistido, con su versión de formato, el momento en que se obtuvo y la vigencia que declaró el servicio.
- **Origen de lo mostrado**: si lo que se ve viene del servicio o de lo guardado, y desde cuándo. Define si aparece el aviso "Sin conexión".

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Con una conexión de banda ancha y la app ya iniciada, la primera página del listado se ve completa (nombres, números e imágenes) en menos de 2 segundos.
- **SC-002**: Recorrer una página del listado consume menos de 50 KB de datos en total, imágenes incluidas, con una sola consulta de datos.
- **SC-003**: Volver a abrir un listado o un detalle ya visto dentro de su vigencia no hace ninguna consulta al servicio.
- **SC-004**: Con datos ya vistos y sin conexión, el listado y cualquier detalle visto aparecen en menos de 1 segundo, en iOS o Android y en web (con la app ya cargada).
- **SC-005**: Al recorrer el catálogo completo, la cantidad de Pokémon mostrados es igual al total que informa el servicio, sin repetidos ni faltantes.
- **SC-006**: En anchos de 320 a 1920 px y en ambas orientaciones, ninguna pantalla muestra contenido cortado o desbordado.
- **SC-007**: En web, el 100 % de las direcciones de detalle válidas pegadas en una pestaña nueva abren el Pokémon correcto, y el botón atrás siempre lleva a la pantalla anterior esperada.
- **SC-008**: Ante cada fallo probado (sin red, servicio caído, Pokémon inexistente, datos guardados dañados), la persona ve un mensaje entendible y una forma de seguir (reintentar o volver); nunca una pantalla en blanco ni un cierre inesperado.
- **SC-009**: El scroll del listado sostiene 60 cuadros por segundo en un teléfono de gama media mientras se cargan páginas e imágenes, medido con un perfil de rendimiento.

## Assumptions

- **Usuarios:** cualquier persona, sin cuentas ni inicio de sesión.
- **Fuente de datos:** la PokéAPI pública (solo lectura, sin autenticación), que hoy declara una vigencia de 24 h para sus respuestas. Las imágenes salen del repositorio público de sprites del mismo proyecto: la chica (96 px) para el listado y el artwork oficial para el detalle.
- **Catálogo:** se muestra todo lo que devuelve el listado del servicio, en su orden, incluidas las formas alternativas del final.
- **Idioma:** la interfaz está en español. Los nombres de Pokémon y de habilidades se muestran como los entrega el servicio, capitalizados y con espacios en lugar de guiones; los tipos y las estadísticas usan etiquetas fijas en español (traducirlos desde el servicio exigiría consultas extra).
- **Unidades:** el servicio entrega la altura en decímetros y el peso en hectogramos; se muestran en metros y kilogramos.
- **Puntos de corte:** 600 px y 1024 px de ancho lógico, la convención habitual para teléfono, tablet y escritorio.
- **Conexión:** lo que define si hay conexión es el resultado de cada consulta. Al volver la red, los datos se actualizan al reintentar o al volver a entrar a una pantalla, y el aviso "Sin conexión" desaparece con la primera respuesta correcta del servicio.
- **Offline en web:** la app web tiene que haberse cargado con conexión al menos una vez; el soporte offline cubre los datos con la app abierta. Recargar la página sin conexión depende de lo que conserve el navegador y no se garantiza.
- **Almacenamiento:** lo guardado es chico (resúmenes y fichas recortadas, del orden de 1 KB por Pokémon), así que no se fija un límite ni se borra lo viejo.
- **Pulido opcional:** las transiciones sutiles (la imagen que "viaja" del listado al detalle, barras de estadísticas que se llenan, un indicador de carga temático) son deseables pero no son requisito. Se hacen solo con el alcance obligatorio terminado y probado, y respetan la preferencia del sistema de reducir movimiento.
- **Recorte si falta tiempo:** lo primero que se recorta es el listado y detalle lado a lado (FR-021); la grilla con el detalle en otra pantalla ya cumple los dos layouts del enunciado. Lo recortado se anota en "Pendientes" del README.
- **Restricciones técnicas del enunciado** (herramienta de manejo de estado obligatoria y plataformas iOS, Android y web en Chrome): quedan fijadas en la constitución y se resuelven en el plan.
- **Pruebas con agentes:** la verificación automática de casos de uso con agentes es una herramienta de QA, no una funcionalidad de la app; se define en el plan y depende de las etiquetas accesibles de FR-028.

## Out of Scope

- Búsqueda por nombre o número.
- Favoritos, equipos o listas propias.
- Filtros u orden por tipo, generación u otro criterio.
- Animaciones elaboradas (más allá del pulido opcional descrito en Assumptions).
- Datos que requieren otros recursos del servicio: evoluciones, movimientos, descripciones de especie, variantes (shiny, formas) y sonidos.
- Cuentas, inicio de sesión y sincronización entre dispositivos.
- Descargar el catálogo completo por adelantado para usarlo offline sin haberlo visto.
- Instalar la app web para que arranque sin conexión.
- Un panel en la interfaz con métricas de red o de caché (los números de ahorro van al README, medidos con pruebas).
