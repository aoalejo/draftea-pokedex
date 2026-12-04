# Glosario · Pokédex

Lenguaje del dominio de la app. Solo conceptos propios de este producto; sin detalles de implementación.

## Catálogo

**Catálogo**:
Las 1025 especies de la Pokédex nacional, del #001 al #1025. Es lo que recorre el listado.

**Número**:
El número de un Pokémon en la Pokédex nacional, con al menos tres dígitos (#025).
_Evitar_: id. Las variaciones también tienen un número del servicio (desde el #10001), pero no es de Pokédex.

**Variación**:
Una versión de una especie que el servicio lista aparte, después del catálogo: megaevolución, forma regional, Gigamax o disfraz.
_Evitar_: forma alternativa, forma, variante.

**Pokémon**:
Una entrada del catálogo que entrega el servicio de datos, con su nombre, su número y su imagen.
_Evitar_: ítem, registro.

**Página**:
Un tramo de 30 Pokémon del catálogo, en orden de número. El listado se arma página por página.
_Evitar_: lote, bloque.

**Detalle**:
La pantalla con toda la información de un Pokémon: imagen grande, tipos, altura, peso, estadísticas base y habilidades.
_Evitar_: ficha, perfil.

## Datos sin conexión

**Datos guardados**:
Lo que la app conserva en el dispositivo de lo que ya descargó del servicio: las páginas del listado que se vieron y los detalles que se abrieron.
_Evitar_: datos offline.

**Antigüedad**:
El tiempo que pasó desde que un dato se descargó del servicio por última vez. En el listado es la de la página más vieja de las que están cargadas: nada de lo que se ve es más antiguo que eso.

**Vigente / vencido**:
Un dato guardado está vigente mientras su antigüedad no supera la vigencia que declara el servicio (hoy, 24 h). Uno vigente no se vuelve a consultar; uno vencido se muestra igual y se actualiza.

**Aviso sin conexión**:
El mensaje persistente "Sin conexión, datos descargados hace XX horas" que aparece cuando el dispositivo no tiene red, aunque lo que se ve esté vigente.
_Evitar_: error de red. Un aviso acompaña datos que sí se muestran; un error ocupa el lugar de datos que no hay.

**Aviso de conexión restablecida**:
Lo que pasa a decir la franja del aviso sin conexión cuando el dispositivo recupera la red: "Conexión restablecida", con un botón "Actualizar". No reemplaza nada por su cuenta, y desaparece cuando la persona actualiza o refresca.

**Error**:
Lo que se muestra cuando no hay nada para mostrar (sin red y sin datos guardados, Pokémon inexistente, falla inesperada). Siempre ofrece una forma de seguir.

## Acciones de la persona

**Refrescar**:
Pedirle a la app que traiga los datos del servicio aunque los guardados sigan vigentes: deslizando hacia abajo en pantallas táctiles o con el botón "Refrescar" en web y escritorio. Saltea todas las cachés del lado de la app, la propia y la del navegador. Lo que contesta el CDN del servicio cuenta como respuesta del servicio (D46).
_Evitar_: recargar (en web es la página entera), reintentar.

**Reintentar**:
Volver a pedir algo que falló. Solo aparece junto a un error o a un aviso.
_Evitar_: refrescar.
