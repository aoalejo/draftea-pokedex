# Research · Pokédex con listado paginado, detalle y offline

Fase 0 del plan. Cada decisión remite a su entrada en [`docs/DECISIONS.md`](../../docs/DECISIONS.md), donde están el contexto completo y quién la tomó. Acá quedan el resumen y **los datos que se verificaron** para tomarla. No quedan `NEEDS CLARIFICATION`, y las propuestas P-A a P-E del [plan](plan.md) se resolvieron en su grill (D22 a D26).

## Datos verificados (4/12)

| Dato | Cómo se verificó | Impacto |
|---|---|---|
| `/pokemon` lista 1351 entradas: las 1025 especies y después 326 variaciones (#10001 a #10326); `/pokemon-species` tiene 1025 | Consultas a la API | D9: el listado termina en el #1025 y la última página pide `limit = 5` |
| La API responde con `Cache-Control: public, max-age=86400` y `ETag`; un pedido con `If-None-Match` devuelve 304 sin cuerpo | `docs/PLAN.md` §2 (medido el 3/12) | D2, D12 |
| En web, `Cache-Control` es un header de respuesta habilitado por CORS (legible); `ETag` no está expuesto | Especificación CORS y `PLAN.md` §2 | D12: la vigencia sale del header en todas las plataformas; el ETag solo se usa en mobile |
| Las imágenes de `raw.githubusercontent.com` declaran `max-age=300` | `PLAN.md` §2 | D16: en web, pasados 5 minutos sin red, puede verse el reemplazo |
| `flutter build web` genera un service worker *offline-first*; `flutter run` no lo usa | Código de `flutter_tools` 3.35.7 | D3 |
| Ese service worker sirve `index.html` sin red solo para `/` y para URLs con `#`; cualquier otra ruta pasa al navegador | `flutter_service_worker.js` del SDK | D13: URLs con `#` |
| CanvasKit se baja de un CDN salvo con `--no-web-resources-cdn` | Flags de `flutter build web` | D3: la web se compila con ese flag |
| El motor web (CanvasKit) descarga Roboto de `fonts.gstatic.com` si el `FontManifest` no trae una familia llamada `Roboto` | `flutter_web_sdk/lib/_engine/engine/canvaskit/fonts.dart` (build de prueba) | D15 validada: incluir Roboto evita la descarga al iniciar. Las fuentes de respaldo para glifos que faltan también salen de `fontFallbackBaseUrl`, pero solo se piden si falta un glifo, y el español no las necesita. |
| Roboto Regular, Medium y Bold vienen con el SDK, en `bin/cache/artifacts/material_fonts/` (Apache 2.0) | Listado del SDK | D15: se copian a `assets/fonts/` sin descargar nada |
| Con Dart 3.9.2, `pub` resuelve: `flutter_bloc` 9.1.2, `equatable` 3.0.0, `dio` 5.11.1, `hive_ce` 2.24.0, `hive_ce_flutter` 2.3.4, `go_router` 17.2.3, `connectivity_plus` 7.3.2, `cached_network_image` 3.4.1, `intl` 0.20.2, `bloc_test` 10.0.1 y `mocktail` 1.0.5 | `flutter pub add` en un proyecto descartable | D20 |
| La API publica en español los nombres de tipos ("Fuego") y estadísticas ("PS", "Ataque Especial") | Consultas a `/type` y `/stat` | D6: con eso se arma la tabla fija |

## Decisiones

### Almacenamiento local (D11, [ADR 0001](../../docs/adr/0001-hive-ce-para-la-cache-local.md))
- **Decisión:** `hive_ce` con mapas JSON versionados y sin adaptadores generados.
- **Por qué:** funciona igual en mobile y web (IndexedDB), no hace falta generar código y el formato versionado queda en nuestras manos.
- **Alternativas:** `sembast`, `drift` y `shared_preferences`.

### Cliente HTTP y política de caché (D12)
- **Decisión:** `dio` con `connectTimeout` de 10 s y `receiveTimeout` de 15 s, y `validateStatus` que acepta 304. Dos interceptores: uno informa el estado de red al `ConnectionMonitor` y el otro registra bytes y 304 (solo en debug).
- **Política propia:** vigencia = `max-age`, con 24 h de respaldo; ETag e `If-None-Match` en mobile; en web, la caché HTTP del navegador.
- **Alternativa:** `http`, con un solo timeout total y sin interceptores.

### Rutas (D13, [ADR 0002](../../docs/adr/0002-urls-con-hash-en-web.md))
- **Decisión:** `go_router` con la estrategia por defecto de Flutter web, que ya es con hash, sin llamar a `usePathUrlStrategy()`.
- **Alternativas:** rutas limpias con un service worker propio y un servidor con redirección.

### Estado de red (D14)
- **Decisión:** `connectivity_plus` (en web usa `navigator.onLine` y los eventos `online`/`offline`, que responden al "Offline" de DevTools) más las fallas que reporta el interceptor de `dio`.
- **Alternativas:** `internet_connection_checker_plus` y usar solo las fallas.

### Imágenes (D16)
- **Decisión:** `cached_network_image` en mobile e `Image.network` en web, detrás de un widget propio.
- **Alternativa:** un service worker propio que cachee imágenes.

### Localización (D17)
- **Decisión:** `gen-l10n` con ARB e `intl`. La antigüedad relativa se arma a mano, porque `intl` de Dart no trae `RelativeTimeFormat`.
- **Alternativas:** `slang` y `easy_localization`.

### Seguridad (D18): borrador de la CSP

Se declara con `<meta http-equiv="Content-Security-Policy">` en `web/index.html` y se ajusta con la consola abierta:

```text
default-src 'self';
script-src 'self' 'wasm-unsafe-eval';
style-src 'self' 'unsafe-inline';
img-src 'self' data: blob: https://raw.githubusercontent.com;
connect-src 'self' https://pokeapi.co https://raw.githubusercontent.com;
font-src 'self';
worker-src 'self';
manifest-src 'self';
base-uri 'self';
object-src 'none';
```

- `'wasm-unsafe-eval'` es para CanvasKit.
- `'unsafe-inline'` en estilos es probable, porque Flutter web inserta estilos en el DOM. Si hace falta, queda documentado por qué.
- Las imágenes de CanvasKit se piden con `fetch`, por eso `raw.githubusercontent.com` también está en `connect-src`.
- `frame-ancestors` no se puede declarar con `<meta>`; queda como recomendación para un deploy real.

### Harness E2E (D19)
- **Decisión:** Node 22 con TypeScript y Playwright. La build E2E lleva `--dart-define=E2E=true`, que llama a `SemanticsBinding.instance.ensureSemantics()`. Se sirve con `python3 -m http.server`: con URLs `#` alcanza cualquier servidor estático, y `localhost` cuenta como contexto seguro para el service worker.
- **Alternativas:** Python con Playwright, e `integration_test` en Android (pendiente).

### Versiones (D20)
- **Decisión:** Flutter 3.35.7, con las versiones de la tabla de arriba.
- **Alternativa:** subir de Flutter el día de la entrega.

## Resuelto en el grill del plan

- **P-A → D22:** el repositorio expone streams.
- **P-B → D23:** estados sellados.
- **P-C → D25:** `RepositoryProvider` y `BlocProvider`, sin `get_it`. Se mantiene la constitución.
- **P-D → D24:** tests con meta de cobertura, más golden tests básicos sin la fuente real.
- **P-E → D26:** Material 3 con semilla roja, claro y oscuro, y grill visual antes de `/speckit-tasks`.

Ver la tabla del [plan](plan.md#decisiones-del-grill-del-plan-todas-resueltas).
