# `hive_ce` para la caché local

Las páginas del listado y los detalles se guardan en `hive_ce` como mapas JSON con `schemaVersion`, `fetchedAt` y `etag`, sin adaptadores generados. Es la opción más simple que funciona igual en iOS, Android y web (en web usa IndexedDB). Además, el formato versionado queda en nuestras manos: si cambia, la caché se descarta y se vuelve a pedir.

## Considered Options

- **`sembast`:** base documental con consultas que no necesitamos.
- **`drift`:** SQL; en web exige wasm y un worker, demasiado armado para el timebox.
- **`shared_preferences`:** pensado para preferencias, no para datos estructurados.
