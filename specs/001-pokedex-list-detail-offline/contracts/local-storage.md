# Contrato · Almacenamiento local (`hive_ce`, D11)

## Cajas

| Caja | Clave | Contenido |
|---|---|---|
| `pokedex_pages_v1` | `offset:{n}` (por ejemplo `offset:30`) | `CacheEntry` con una página recortada. |
| `pokedex_details_v1` | `id:{n}` (por ejemplo `id:25`) | `CacheEntry` con un detalle recortado. |

El sufijo `_v1` acompaña a `schemaVersion`. Si cambia el formato, se abren cajas nuevas y las viejas se borran al iniciar.

## Formato de una entrada (JSON)

```json
{
  "schemaVersion": 1,
  "fetchedAt": "2026-12-04T13:05:00Z",
  "maxAgeSeconds": 86400,
  "etag": "W/\"1a2b3c\"",
  "payload": {
    "id": 25,
    "name": "pikachu",
    "height": 4,
    "weight": 60,
    "types": [{ "slot": 1, "name": "electric" }],
    "stats": [{ "name": "hp", "value": 35 }],
    "abilities": [{ "slot": 1, "name": "static", "hidden": false }]
  }
}
```

`stats` está recortado en el ejemplo; en la caché van las 6. El payload de una página es `{ "offset": 0, "items": [{ "id": 1, "name": "bulbasaur" }] }`.

## Reglas

- **Lectura:** si falla cualquier validación (ver [data-model.md](../data-model.md#validaciones)), la entrada se borra y se trata como ausente. Nunca rompe la app.
- **Escritura:** solo después de una respuesta 200 válida. Un 304 actualiza únicamente `fetchedAt` y `maxAgeSeconds`.
- **Tamaño:** del orden de 0,25 KB por detalle y 1 KB por página, así que no hay límite ni limpieza.
- **Sin datos personales:** solo se guarda contenido público de la API.
