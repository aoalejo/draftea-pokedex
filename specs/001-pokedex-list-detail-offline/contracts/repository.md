# Contrato · `PokemonRepository` (D22: opción A)

Interfaz en `domain`, implementada en `data` por `PokemonRepositoryImpl`. Los Cubits solo conocen esta interfaz (constitución II).

## Opción A (elegida, D22): streams que emiten lo guardado y después lo remoto

```dart
abstract interface class PokemonRepository {
  /// Emite según la política de caché (plan.md, "Motor de caché") y se cierra.
  Stream<Resource<PokemonPage>> watchPage(int offset, {bool forceRefresh = false});
  Stream<Resource<PokemonDetail>> watchDetail(int id, {bool forceRefresh = false});
}
```

| Escenario | Emisiones |
|---|---|
| Hay algo guardado y vigente, sin `forceRefresh` | `Data(cache)` y cierra, sin consultar. |
| Hay algo guardado y vencido, o `forceRefresh` | `Data(cache)` y después `Data(network)` (si respondió 200 o 304) o `Failure(network, cached)`. |
| No hay nada guardado | `Data(network)`, o un `Failure` del tipo que corresponda. |
| El id o el JSON no son válidos | `Failure(notFound)` o `Failure(unexpected)`. |

**Propiedades:** si ya hay un pedido en curso para la misma clave, se reutiliza su resultado. El stream siempre termina.

## Opción B (descartada): futures separados, con la orquestación en el Cubit

```dart
abstract interface class PokemonRepository {
  Future<Cached<PokemonPage>?> cachedPage(int offset);
  Future<Result<PokemonPage>> fetchPage(int offset);
  Future<Cached<PokemonDetail>?> cachedDetail(int id);
  Future<Result<PokemonDetail>> fetchDetail(int id);
}
```

Es más simple de leer, pero el Cubit decide cuándo consultar según la vigencia, así que la política de caché queda en `presentation`, y cada Cubit la repite.
