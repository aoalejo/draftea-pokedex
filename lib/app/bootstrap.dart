import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:pokedex/app/app.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/locale/locale_cubit.dart';
import 'package:pokedex/app/locale/locale_store.dart';
import 'package:pokedex/core/connectivity/connection_interceptor.dart';
import 'package:pokedex/core/connectivity/connection_monitor.dart';
import 'package:pokedex/core/network/dio_factory.dart';
import 'package:pokedex/core/network/network_log_interceptor.dart';
import 'package:pokedex/features/pokedex/data/local/pokemon_local_data_source.dart';
import 'package:pokedex/features/pokedex/data/pokemon_repository_impl.dart';
import 'package:pokedex/features/pokedex/data/remote/pokeapi_remote_data_source.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';

/// Raíz de composición (D25): arma las dependencias a mano y arranca la app.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Future.wait(<Future<void>>[
    initializeDateFormatting('es'),
    initializeDateFormatting('en'),
  ]);

  final monitor = ConnectionMonitor(
    connectivity: Connectivity().onConnectivityChanged,
  );
  final dio = createDio(
    interceptors: [
      ConnectionInterceptor(monitor),
      if (kDebugMode) NetworkLogInterceptor(),
    ],
  );
  // Después de la caché: abrirla inicializa Hive.
  final local = await _openLocalCache();
  final PokemonRepository repository = PokemonRepositoryImpl(
    remote: PokeApiRemoteDataSource(dio),
    now: DateTime.now,
    local: local,
  );
  final LocaleCubit localeCubit = LocaleCubit(
    store: await _openLocaleStore(),
    systemLocale: WidgetsBinding.instance.platformDispatcher.locale,
  );

  runApp(
    RepositoryProvider<ConnectionMonitor>(
      create: (_) => monitor,
      dispose: (ConnectionMonitor monitor) => monitor.dispose(),
      child: BlocProvider<LocaleCubit>(
        create: (_) => localeCubit,
        child: BlocProvider<ConnectivityCubit>(
          create: (BuildContext context) =>
              ConnectivityCubit(monitor: context.read<ConnectionMonitor>()),
          child: RepositoryProvider<PokemonRepository>.value(
            value: repository,
            child: const PokedexApp(),
          ),
        ),
      ),
    ),
  );
}

/// Abre la caja del idioma. Si no abre, el idioma vale solo esta sesión (D35, D39).
Future<LocaleStore> _openLocaleStore() async {
  try {
    final Box<String> box = await Hive.openBox<String>(HiveLocaleStore.boxName);
    return HiveLocaleStore(box);
  } catch (_) {
    return MemoryLocaleStore();
  }
}

/// Abre las cajas de la caché. Si no abren (IndexedDB bloqueado, por ejemplo),
/// la app sigue sin caché (D35).
Future<PokemonLocalDataSource> _openLocalCache() async {
  try {
    await Hive.initFlutter();
    final pagesBox = await Hive.openBox<String>(
      PokemonLocalDataSource.pagesBoxName,
    );
    final detailsBox = await Hive.openBox<String>(
      PokemonLocalDataSource.detailsBoxName,
    );
    return PokemonLocalDataSource(pagesBox: pagesBox, detailsBox: detailsBox);
  } catch (error) {
    if (kDebugMode) debugPrint('bootstrap: sin caché local: $error');
    return PokemonLocalDataSource.disabled();
  }
}
