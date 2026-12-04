import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/domain/resource.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/list_status_views.dart';

import 'helpers/connectivity_fakes.dart';
import 'helpers/locale_fakes.dart';

/// Repositorio falso que no emite ni cierra: el listado queda en carga.
///
/// Un stream que cierra sin emitir cuenta como error (PR-06c), así que el
/// stream tiene que quedar abierto.
class _SilentRepository implements PokemonRepository {
  const _SilentRepository();

  @override
  Stream<Resource<PokemonPage>> watchPage(
    int offset, {
    bool forceRefresh = false,
  }) => Stream.fromFuture(Completer<Resource<PokemonPage>>().future);

  @override
  Stream<Resource<PokemonDetail>> watchDetail(
    int id, {
    bool forceRefresh = false,
  }) => Stream.fromFuture(Completer<Resource<PokemonDetail>>().future);
}

void main() {
  testWidgets('la app arranca en el listado, en español, cargando', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      RepositoryProvider<PokemonRepository>.value(
        value: const _SilentRepository(),
        child: BlocProvider<ConnectivityCubit>.value(
          value: onlineConnectivityCubit(),
          child: withSpanishLocale(const PokedexApp()),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Pokédex'), findsOneWidget);
    expect(find.byType(ListSkeleton), findsOneWidget);
  });
}
