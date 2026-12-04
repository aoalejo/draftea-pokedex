# Cobertura de tests

Meta de D24: al menos 80 % de líneas en `domain` y `data`. Medido con `fvm flutter test --coverage` y el resumen por carpeta de `tool/coverage_summary.py`.

## Corrida final (4/12, antes de entregar)

Con 439 tests en verde, después de la baja prioridad (inglés, animaciones, Rubik) y la tarjeta horizontal:

| Carpeta | Líneas cubiertas | Cobertura |
|---|---:|---:|
| `domain` | 36 / 36 | 100.0 % |
| `data` | 266 / 266 | 100.0 % |
| `core` | 173 / 179 | 96.6 % |
| `app` | 170 / 180 | 94.4 % |
| `presentation` | 940 / 961 | 97.8 % |
| **total** | 1585 / 1622 | 97.7 % |

## Resultado de T059

Líneas de `lib/` (excluidos los generados: `app_localizations*.dart`, `*.g.dart`, `*.freezed.dart`, `*.mocks.dart`).

| Carpeta | Antes: líneas cubiertas | Antes: cobertura | Después: líneas cubiertas | Después: cobertura |
|---|---:|---:|---:|---:|
| `domain` | 36 / 36 | 100.0 % | 36 / 36 | 100.0 % |
| `data` | 260 / 266 | 97.7 % | 266 / 266 | 100.0 % |
| `core` | 174 / 180 | 96.7 % | 174 / 180 | 96.7 % |
| `app` | 127 / 131 | 96.9 % | 127 / 131 | 96.9 % |
| `presentation` | 789 / 822 | 96.0 % | 789 / 822 | 96.0 % |
| **total** | 1386 / 1435 | 96.6 % | 1392 / 1435 | 97.0 % |

"Antes" es la corrida sobre la rama de la feature antes de T059 (362 tests en verde). "Después" es con 368 tests en verde.

`domain` y `data` ya superaban el 80 % antes de este PR. T059 agrega los tests que cierran los casos borde que quedaban sin ejecutar en `data`:

- `PokemonDetailDto`: una estadística que no es un objeto, y un `is_hidden` que no es booleano, lanzan `FormatException`.
- `CachedResourceLoader`: un 304 sin nada guardado devuelve `UnexpectedFailure` y no escribe nada; un error inesperado con caché sigue mostrando lo guardado.
- `PokemonRepositoryImpl` con Hive real: una página o un detalle con schema válido pero payload malformado se borran y se vuelven a pedir a la red sin ETag.

## Cómo reproducir

Desde la raíz del repo:

```bash
fvm flutter test --coverage
python3 tool/coverage_summary.py
```

El script lee `coverage/lcov.info` (ignorado por git) y no tiene dependencias. Con `lcov` instalado también se puede consultar el total con `lcov --summary coverage/lcov.info`. Ese total da 95.9 % (1457 de 1519 líneas) porque incluye los archivos generados de l10n, que el script excluye.

## Sin cubrir y por qué

- **`core` (6 líneas):** ramas de error de `dominant_color.dart`, `connection_monitor.dart` y `network_log_interceptor.dart`. Son caminos defensivos de plataforma y de logging.
- **`app` (4 líneas):** `app.dart` línea 29 y el bloque de `pokemon_color_cache.dart` (líneas 69 a 71), que depende del ciclo de vida de Hive en el arranque real.
- **`presentation` (33 líneas):** sobre todo el bloque de layout de `widgets/detail_header.dart` (líneas 20 a 34), ramas de error de los Cubits de listado y detalle, y algunos widgets menores (`pokemon_card.dart`, `type_pill.dart`, `pokemon_image.dart`). La cobertura de la UI se respalda con widget tests y goldens (D24), no con líneas por cubrir.
- **Código que depende del entorno real** (Hive en disco, plataforma, red del sistema): los caminos que dependen de Hive abierto en el arranque y de la plataforma se verifican a mano en Chrome y en dispositivo, no con tests unitarios.

`domain` y `data` no tienen líneas sin cubrir.
