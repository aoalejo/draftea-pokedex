import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/core/network/dio_factory.dart';
import 'package:pokedex/core/network/network_log_interceptor.dart';
import 'package:pokedex/features/pokedex/data/pokemon_repository_impl.dart';
import 'package:pokedex/features/pokedex/data/remote/pokeapi_remote_data_source.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';

/// Raíz de composición (D25): arma las dependencias a mano y arranca la app.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_AR');

  final dio = createDio(
    interceptors: [if (kDebugMode) NetworkLogInterceptor()],
  );
  final PokemonRepository repository = PokemonRepositoryImpl(
    remote: PokeApiRemoteDataSource(dio),
    now: DateTime.now,
  );

  runApp(
    RepositoryProvider<PokemonRepository>.value(
      value: repository,
      child: const PokedexApp(),
    ),
  );
}
