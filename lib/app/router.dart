import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/presentation/detail/not_found_page.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_page.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_page.dart';

/// Id válido en la ruta del detalle (data-model.md, Validaciones). Se valida antes de consultar.
final RegExp pokemonIdPattern = RegExp(r'^[1-9]\d{0,4}$');

/// Rutas de la app (contracts/ui.md). Con la estrategia por defecto, las URLs llevan `#` (D13).
GoRouter buildRouter() {
  // Sin esta opción, push/pop no actualizan la URL del navegador (FR-023).
  GoRouter.optionURLReflectsImperativeAPIs = true;
  return GoRouter(
    routes: <RouteBase>[
      GoRoute(path: '/', builder: (_, _) => const PokemonListPage()),
      GoRoute(
        path: '/pokemon/:id',
        builder: (BuildContext context, GoRouterState state) =>
            _detailPage(context, state),
      ),
    ],
    errorBuilder: (_, _) => const NotFoundPage(),
  );
}

/// Si el id no cumple la regla, muestra "no encontrado" sin crear el Cubit.
/// Si cumple, el [PokemonSummary] de `extra` (si llega) es la vista previa.
Widget _detailPage(BuildContext context, GoRouterState state) {
  final String rawId = state.pathParameters['id'] ?? '';
  if (!pokemonIdPattern.hasMatch(rawId)) return const NotFoundPage();

  final Object? extra = state.extra;
  final PokemonSummary? preview = extra is PokemonSummary ? extra : null;

  return BlocProvider<PokemonDetailCubit>(
    create: (BuildContext context) => PokemonDetailCubit(
      id: int.parse(rawId),
      repository: context.read<PokemonRepository>(),
      preview: preview,
    )..load(),
    child: const PokemonDetailPage(),
  );
}
