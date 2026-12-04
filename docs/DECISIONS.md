# Decisiones

Formato: **contexto → decisión → alternativa descartada (y por qué)**. Una entrada por decisión relevante; alimenta el README. Las decisiones difíciles de revertir tienen además un ADR en `docs/adr/`, enlazado desde su entrada. Todas las toma Alejo; el agente propone.

## D1 · Pulido visual y master-detail: opcionales y al final

- **Contexto:** `docs/PLAN.md` había elegido master-detail en desktop, loader propio con una Pokébola, Hero y estadísticas animadas. El enunciado pide solo dos layouts y valora más un alcance chico bien resuelto.
- **Decisión:** son opcionales y van después de P1 a P4, solo si queda tiempo. Antes de empezarlos se define su alcance en una ronda de grill propia. El master-detail también entra acá: sin él, desde 840 px la grilla tiene más columnas y el detalle se abre en su propia pantalla.
- **Descartado:** una historia P5 con criterios fijados desde ahora (compromete tiempo antes de saber cuánto queda) y subirlos a requisitos de P1 y P2.
- **Origen:** grill de la spec, rondas 1 y 2 (4/12).

## D2 · Caché con vigencia y aviso de conexión aparte

- **Contexto:** `CLAUDE.md` pedía revalidar siempre al abrir; `PLAN.md` y la spec, no consultar mientras el dato está vigente. Con lo segundo, sin red y con datos vigentes, la app no se enteraba de que estaba offline y no avisaba.
- **Decisión:** se respeta la vigencia que declara el servicio (24 h), y el aviso "Sin conexión, datos descargados hace XX horas" se muestra según el estado de red del dispositivo, aunque no haga falta consultar. Si un dato se pudo traer o no lo sigue diciendo el resultado de la consulta.
- **Descartado:** avisar solo cuando falla una consulta (con datos vigentes, el modo offline no se nota) y revalidar siempre (una consulta por pantalla, contra la idea de ahorrar datos).
- **Abierto:** cómo se detecta el estado de red se decide en la ronda de arquitectura.
- **Origen:** grill de la spec, ronda 1 (4/12).

## D3 · Offline en web incluye recargar la página

- **Contexto:** `flutter build web` (3.35.7) genera por defecto un service worker *offline-first* que cachea la app. `flutter run -d chrome` no lo usa, y CanvasKit se baja de un CDN que ese service worker no cachea.
- **Decisión:** es requisito que, en la build release, recargar sin red muestre la app y los datos guardados. El README explica cómo probarlo.
- **Descartado:** offline en web solo con la app ya abierta, porque "DevTools en Offline y recargar" es lo primero que prueba un evaluador.
- **Origen:** grill de la spec, ronda 1 (4/12).

## D4 · Los criterios de éxito se miden en dispositivos reales

- **Contexto:** la spec promete tiempos, consumo de datos y fluidez; un número que no se midió es un riesgo en la entrevista.
- **Decisión:** se mantienen todos y se miden. La fluidez (SC-009) se mide en un Xiaomi Redmi Note 13 Pro+ (y en un iPhone 11), al final del trabajo.
- **Descartado:** bajar SC-009 a "sin trabas visibles" o quitar los criterios de tiempo.
- **Origen:** grill de la spec, ronda 1 (4/12).

## D5 · Ajustes de alcance: entra deslizar para refrescar y la CSP

- **Contexto:** el agente propuso una lista de pendientes para no preguntar lo que no es crítico.
- **Decisión:**
  - Deslizar para refrescar pasa a ser requisito. Es la forma de forzar datos frescos cuando lo guardado sigue vigente (D2). Va en el listado y en el detalle; en el listado trae de nuevo la primera página y arma la lista desde ahí. Sin red, los datos quedan y se ve el aviso, sin error. En web y escritorio, donde el gesto no existe con mouse, es un botón "Refrescar" en la barra superior (ronda 2, Q7, y ronda 3).
  - La web declara una política de seguridad de contenido (CSP). El mecanismo se define en la ronda de arquitectura.
  - Quedan fuera: traducir los nombres de habilidades y el deploy público de la web.
  - Siguen como pendientes: precargar la página siguiente y el modo ahorro, la navegación con flechas y el refresco automático al volver la red.
- **Origen:** grill de la spec, ronda 1 (4/12).

## D6 · Valores por defecto, respaldados por guías

- **Contexto:** no hay Figma, y la spec había tomado valores por su cuenta. Dos agentes investigaron buenas prácticas con fuentes (Material 3, Flutter, NN/g, MDN, la propia API) y el agente principal verificó los datos de la API.
- **Decisión:**
  - **Layout:** cortes de Material 3 en 600, 840 y 1200 px. La grilla se arma por ancho de tarjeta (unos 200 px), sin una cantidad fija de columnas. Ancho máximo de 1200 px, y el texto del detalle a unos 70 caracteres por línea.
  - **Listado:** páginas de 30. La siguiente se pide al llegar al ítem 20 de cada 30 (a 10 del final de lo cargado), con un indicador sutil al pie.
  - **Carga del detalle:** lo ya conocido más un esqueleto de las secciones que faltan, con una animación sutil que se vuelve estática si el sistema pide reducir movimiento.
  - **Aviso sin conexión:** franja fija debajo de la barra superior. La antigüedad se escribe "recién", "hace N minutos", "hace N horas", "ayer", "hace N días", o una fecha si pasan más de 7 días. En el listado se usa la de la página más vieja que está cargada (ronda 2, Q8).
  - **Red:** 10 s para conectar y 15 s sin recibir datos; pasado eso, cuenta como sin conexión.
  - **Unidades:** m y kg, con un decimal y coma ("0,4 m", "6,0 kg").
  - **Idioma:** la interfaz en español. Tipos y estadísticas salen de una tabla fija armada con los nombres en español que publica la API; las habilidades se muestran tal como las entrega la API (D5).
  - **Catálogo:** el listado termina en el #1025, la última de las 1025 especies. La API lista después 326 variaciones (#10001 a #10326) que repiten especies con números que no son de Pokédex; mostrarlas es opcional (D9).
- **Descartado:** los cortes en 600 y 1024 px (el 1024 no aparece en ninguna guía), las páginas de 20 (no llenan una grilla de escritorio) y un esqueleto sin animación (Alejo prefiere que la carga se note).
- **Origen:** grill de la spec, ronda 3 y cierre (4/12).

## D7 · Fuentes incluidas en la app

- **Contexto:** por defecto, Flutter web descarga sus fuentes de Google al iniciar. Eso rompe la recarga sin red (D3) y obliga a abrir la CSP (D5) a un dominio más.
- **Decisión:** se usa una selección chica de fuentes incluidas en la app; nada se descarga al iniciar. La familia y los pesos se eligen en la ronda de arquitectura.
- **Descartado:** el paquete `google_fonts` y las fuentes que descarga el motor web, porque dependen de internet cada vez que la app arranca.
- **Origen:** Alejo, en la respuesta a la ronda 2 (4/12).

## D8 · Escuchar los cambios de red y avisar al reconectar

- **Contexto:** D2 ya necesita conocer el estado de red para mostrar el aviso sin conexión.
- **Decisión:** la app escucha los cambios de red. Al volver la conexión, la misma franja del aviso pasa a decir "Conexión restablecida" con un botón "Actualizar", y desaparece cuando la persona actualiza o refresca. Nada se reemplaza sin que la persona lo pida.
- **Descartado:** que el aviso solo desaparezca al reintentar o navegar (la reconexión no se nota) y un snackbar aparte (dos lugares para el mismo estado).
- **Origen:** Alejo, en la respuesta a la ronda 3 (fila 10) y en el cierre del grill (4/12).

## D9 · "Mostrar variaciones", de baja prioridad

- **Contexto:** el listado de la API trae, después del #1025, 326 variaciones (megaevoluciones, formas regionales, Gigamax, disfraces) con números desde el #10001. Mezcladas con las especies confunden: saltos de numeración y la misma especie repetida (Pikachu, 16 veces más).
- **Decisión:** por defecto el listado termina en el #1025. Una opción "Mostrar variaciones" que pida solo lo que viene después del #1025 queda como baja prioridad, si queda tiempo.
- **Descartado:** listar las 1351 entradas tal como vienen, y cambiar al endpoint de especies (el enunciado exige `/pokemon` para el listado).
- **Origen:** Alejo, cierre del grill de la spec (4/12).

## D10 · Preparada para traducirse, entregada en español

- **Contexto:** la API publica nombres en 12 idiomas, pero la interfaz hay que traducirla a mano, y traer los nombres de Pokémon traducidos cuesta una consulta por Pokémon.
- **Decisión:** es requisito que la app esté preparada para traducirse desde el primer día: los textos separados del código y los números y fechas formateados según el idioma. Se entrega solo en español. Activar inglés con un selector de idioma queda como baja prioridad, si queda tiempo.
- **Descartado:** un selector con todos los idiomas de la API (cobertura despareja, interfaz a medio traducir y consultas extra por Pokémon) y escribir los textos directo en el código (traducir después obligaría a tocar cada pantalla).
- **Origen:** Alejo, cierre del grill de la spec (4/12).
