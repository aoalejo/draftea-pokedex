# Contrato · Consumo de la PokéAPI

Base: `https://pokeapi.co/api/v2/`. Solo lectura y sin autenticación. Lo consume `PokeApiRemoteDataSource` a través de `dio` (D12).

## Endpoints

| Uso | Pedido | Notas |
|---|---|---|
| Página del listado | `GET pokemon?offset={30·n}&limit={min(30, 1025 − offset)}` | Endpoint exigido por el enunciado. Nunca pide más allá del #1025 (D9). |
| Detalle | `GET pokemon/{id}/` | Solo cuando se abre el detalle, o cuando la persona refresca o actualiza. |
| Sprite chico | `GET https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/{id}.png` | 96 px, ~0,6 KB. Lo carga el widget de imagen, no `dio`. |
| Artwork | `GET https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/other/official-artwork/{id}.png` | ~118 KB. Solo en el detalle. |

## Headers

- **Pedido:** en mobile, `If-None-Match: <etag>` si hay una entrada guardada vencida o la persona refrescó. En web no se manda, porque el ETag no es legible. Todo refresco forzado manda `Cache-Control: no-cache` (web y mobile), para saltear la caché HTTP del navegador (D46).
- **Respuesta:** se lee `Cache-Control: max-age` para la vigencia (24 h por defecto si falta). En mobile se lee también `ETag`.

## Timeouts (D6)

`connectTimeout` de 10 s y `receiveTimeout` de 15 s. Si se vencen, es un `NetworkFailure`.

## Respuestas

| Respuesta | Resultado |
|---|---|
| 200 con JSON válido | Se recorta, se guarda y se entrega. |
| 200 con JSON que no cumple el contrato | `UnexpectedFailure` (no se guarda). |
| 304 | Se actualiza `fetchedAt` de la entrada guardada y se entrega lo guardado. |
| 404 | `NotFoundFailure`. |
| Otro 4xx o 5xx | `UnexpectedFailure`. |
| Sin red, timeout o conexión cortada | `NetworkFailure`. El interceptor lo informa al `ConnectionMonitor`. |

## Campos consumidos

Ver [data-model.md](../data-model.md#campos-que-se-consumen-de-la-api-y-se-guardan-recortados). Cualquier otro campo se ignora.
