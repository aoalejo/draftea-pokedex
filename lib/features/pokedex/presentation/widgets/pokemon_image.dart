import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Imagen de Pokémon de tamaño fijo, con un reemplazo mientras carga y otro si falla.
///
/// En mobile usa [CachedNetworkImage] (caché en disco) y en web, [Image.network]
/// (caché del navegador). Ver D16.
class PokemonImage extends StatelessWidget {
  const PokemonImage({
    required this.url,
    required this.size,
    required this.semanticLabel,
    this.placeholderBuilder,
    this.errorBuilder,
    this.useWebImage = kIsWeb,
    super.key,
  });

  final String url;
  final double size;
  final String semanticLabel;

  /// Reemplazo mientras carga. Por defecto, nada: el fondo del contenedor
  /// (el círculo blanco de la tarjeta o el color de la cabecera) ya indica el
  /// lugar de la imagen, y un cuadrado gris se veía como un velo al cargar.
  final WidgetBuilder? placeholderBuilder;

  /// Reemplazo si la carga falla. Por defecto, un ícono neutro.
  final WidgetBuilder? errorBuilder;

  /// Elige el motor de imagen. Por defecto, `kIsWeb`; se sobrescribe solo en tests.
  final bool useWebImage;

  @override
  Widget build(BuildContext context) {
    final WidgetBuilder placeholder = placeholderBuilder ?? _defaultPlaceholder;
    final WidgetBuilder errorWidget = errorBuilder ?? _defaultError;

    return Semantics(
      label: semanticLabel,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: useWebImage
            ? Image.network(
                url,
                fit: BoxFit.contain,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : placeholder(context),
                errorBuilder: (context, _, _) => errorWidget(context),
              )
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                // Por defecto el reemplazo tarda 1 s en irse y la imagen
                // 0,5 s en entrar: durante ese tramo se veía el Pokémon con
                // un velo encima. Ahora el reemplazo se va al instante y la
                // imagen entra rápido.
                fadeOutDuration: Duration.zero,
                fadeInDuration: const Duration(milliseconds: 150),
                placeholder: (context, _) => placeholder(context),
                errorWidget: (context, _, _) => errorWidget(context),
              ),
      ),
    );
  }
}

Widget _defaultPlaceholder(BuildContext context) => const SizedBox.expand();

Widget _defaultError(BuildContext context) => Center(
  child: Icon(
    Icons.image_not_supported_outlined,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  ),
);
