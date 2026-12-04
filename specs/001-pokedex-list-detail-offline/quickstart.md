# Quickstart · Correr y validar la Pokédex

Guía para probar de punta a punta que la feature cumple la spec. Los detalles de comportamiento están en [contracts/](contracts/); acá van los pasos y lo que se espera ver.

## Requisitos

- FVM, con Flutter 3.35.7 (`.fvmrc`).
- Chrome, para la web.
- Un dispositivo o emulador Android y/o un simulador o dispositivo iOS. Para medir: Redmi Note 13 Pro+ y iPhone 11.
- Para el E2E (D19): Node 22 y Python 3, que sirve la build web.
- Opcional, recomendado: `gitleaks`, para el hook de pre-commit.

## Preparación

```bash
fvm flutter pub get
git config core.hooksPath .githooks   # activa el escaneo de secretos (D18)
```

## Correr

```bash
fvm flutter run -d chrome          # web en modo desarrollo (sin service worker: no sirve para probar D3)
fvm flutter run -d <android-id>    # Android
fvm flutter run -d <ios-sim-id>    # iOS
```

Build web final, la que permite recargar sin red (D3):

```bash
fvm flutter build web --release --no-web-resources-cdn
python3 -m http.server 8080 -d build/web   # abrir http://localhost:8080
```

## Escenarios de validación

| # | Historia | Pasos | Resultado esperado |
|---|---|---|---|
| V1 | US1 | Abrir la app con red | Esqueleto, después 30 Pokémon con nombre, `#001` e imagen |
| V2 | US1 | Bajar hasta el ítem 20 | Indicador sutil al pie, y llegan los siguientes 30 sin repetidos |
| V3 | US1 | Recorrer hasta el final | El listado termina en el #1025 con el mensaje de fin (SC-005) |
| V4 | US1 | En DevTools, bloquear `pokeapi.co` y abrir en limpio | Error en lenguaje llano y "Reintentar" que funciona |
| V5 | US2 | Tocar Pikachu | Detalle con tipos, "0,4 m", "6,0 kg", 6 barras y habilidades; al volver, el listado está en la misma posición |
| V6 | US2 | Abrir `/#/pokemon/abc` y `/#/pokemon/99999` | "No encontrado"; el primero ni siquiera consulta (revisar la pestaña Network) |
| V7 | US3 | Ver 3 páginas y 2 detalles, cerrar, modo avión (o DevTools en Offline), abrir | Se ven esas páginas y detalles, con la franja "Sin conexión, datos descargados hace …" |
| V8 | US3 | Sin red, abrir un detalle no visto | Mensaje de que hace falta conexión, con "Reintentar" |
| V9 | US3 | Volver la red | La franja pasa a "Conexión restablecida · Actualizar"; al tocarla, se actualiza y desaparece |
| V10 | US3 | Con red, reabrir algo ya visto (en menos de 24 h) | Ninguna consulta a `pokeapi.co` en la pestaña Network (SC-003) |
| V11 | US3 | Deslizar para refrescar (en web, el botón "Refrescar") | Se consulta aunque esté vigente; sin red, la franja y ningún error |
| V12 | US3 | Build final: abrir con red, pasar a Offline y recargar `/#/pokemon/25` | La app abre y muestra el detalle guardado con la franja (D3) |
| V13 | US4 | Ventana de 400, 700, 1000 y 1600 px | Una columna, luego grilla, grilla más ancha y contenido centrado a 1200 px |
| V14 | US4 | Rotar el teléfono en el listado y en el detalle | Más columnas, imagen al costado, sin cortes, misma posición |
| V15 | US4 | Teclado (Tab y Enter) y mouse (hover, rueda) | Foco visible y cursor de mano; Enter abre el detalle |
| V16 | Seguridad | Consola de Chrome en la build final | Sin bloqueos de la CSP, y sin pedidos a `fonts.gstatic.com` al iniciar (D15, D18) |

## Tests

```bash
fvm flutter analyze
fvm flutter test
fvm flutter test --coverage        # meta: al menos 80 % en domain y data (D24)
fvm flutter test --update-goldens  # regenera los golden tests, solo si el cambio visual es intencional (D24)
```

## E2E (D19)

```bash
fvm flutter build web --release --no-web-resources-cdn --dart-define=E2E=true
cd e2e && npm ci
npm run level2          # Playwright determinista: casos CU-001 a CU-010
npm run agent           # nivel 3: requiere e2e/.env con LLM_BASE_URL, LLM_API_KEY y LLM_MODEL
```

Sin `e2e/.env`, `npm run agent` avisa y corre solo el nivel 2. Los videos y `e2e/out/report.html` quedan en `e2e/out/`, que está ignorado.
