import 'package:go_router/go_router.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_page.dart';

/// Rutas de la app (contracts/ui.md). Con la estrategia por defecto, las URLs llevan `#` (D13).
GoRouter buildRouter() => GoRouter(
  routes: <RouteBase>[
    GoRoute(path: '/', builder: (_, _) => const PokemonListPage()),
  ],
);
