# Pokédex · Flutter Mobile + Web

Pokédex en Flutter para iOS, Android y Web, con datos de la [PokéAPI](https://pokeapi.co/): listado paginado, detalle, soporte offline y estado con Cubit (flutter_bloc).

> 🚧 En construcción. Las secciones de abajo se completan al cerrar el challenge.

## Cómo correrlo

Requisitos: [FVM](https://fvm.app/) con Flutter 3.35.7 (fijado en `.fvmrc`).

```bash
fvm install
fvm flutter pub get
fvm flutter run -d chrome          # Web
fvm flutter run -d <simulador-ios> # iOS
fvm flutter run -d <emulador>      # Android
fvm flutter test --coverage        # Tests
```

## Decisiones (respuestas del challenge)

### Arquitectura y escalabilidad
_¿Qué arquitectura/patrón usaste y por qué es adecuado para escalar a un producto real (incluyendo Web)?_

### Trade-offs por el timebox de 1 día

### Gestión de estado y side-effects
_Flujo "UI → estado → datos" y cómo se evita el acoplamiento entre capas._

### Offline y caché
_Qué se guarda, cómo se versiona e invalida, y cómo se resuelven conflictos entre dato cacheado y remoto._

### Flutter Web
_Decisiones de responsive, navegación, performance e interacción tipo desktop. Limitaciones y cómo mitigarlas._

### Calidad: 3 decisiones de código limpio
1.
2.
3.

### Testing
_Qué se testeó y por qué. Qué tests se agregarían primero._

### Git
_Granularidad, mensajes y convención de los commits._

### Pendientes (top 3-5, priorizados)
1.

## Uso de IA

Ver [`docs/AI_USAGE.md`](docs/AI_USAGE.md).
