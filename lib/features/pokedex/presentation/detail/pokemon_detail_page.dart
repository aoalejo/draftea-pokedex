import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/app/connectivity/connection_banner.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/core/format/relative_age.dart';
import 'package:pokedex/features/pokedex/data/sprite_urls.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_type.dart';
import 'package:pokedex/features/pokedex/presentation/detail/not_found_page.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_state.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/abilities_section.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_color_scope.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_facts.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_header.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/detail_skeleton.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/stat_bars.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/list_status_views.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Vista pura del detalle (D24): pinta [state] y avisa por los callbacks. No lee el Cubit.
class PokemonDetailView extends StatelessWidget {
  const PokemonDetailView({
    required this.state,
    required this.onRetry,
    required this.onGoToList,
    this.connectivity = const ConnectivityOnline(),
    this.age,
    this.onUpdate,
    super.key,
  });

  final PokemonDetailState state;
  final VoidCallback onRetry;
  final VoidCallback onGoToList;

  /// Estado de red para la franja (T040). Sin franja si es [ConnectivityOnline].
  final ConnectivityState connectivity;

  /// Antigüedad de lo mostrado, si hay datos.
  final String? age;

  /// Toca "Actualizar" en la franja.
  final VoidCallback? onUpdate;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: Column(
        children: <Widget>[
          ConnectionBanner(
            state: connectivity,
            age: age,
            onUpdate: onUpdate ?? () {},
          ),
          Expanded(child: _body(l10n)),
        ],
      ),
    );
  }

  Widget _body(AppLocalizations l10n) {
    return switch (state) {
      DetailLoading(:final preview) => _DetailScroll(
        children: <Widget>[
          if (preview != null) _previewHeader(preview),
          const DetailSkeleton(),
        ],
      ),
      DetailLoaded(:final detail) => _DetailScroll(
        children: <Widget>[
          DetailColorScope(
            id: detail.id,
            spriteUrl: spriteUrl(detail.id),
            types: detail.types,
            builder: (BuildContext context, Color color) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                DetailHeader.fromDetail(detail, color: color),
                DetailFacts(
                  heightDecimeters: detail.heightDecimeters,
                  weightHectograms: detail.weightHectograms,
                ),
                StatBars(stats: detail.stats, color: color),
                AbilitiesSection(abilities: detail.abilities),
              ],
            ),
          ),
        ],
      ),
      DetailNotFound() => const _DetailScroll(
        children: <Widget>[NotFoundBody()],
      ),
      DetailError(:final failure, :final preview) => _DetailScroll(
        children: <Widget>[
          if (preview != null) _previewHeader(preview),
          SizedBox(
            height: 360,
            child: ListErrorView(failure: failure, onRetry: onRetry),
          ),
          Center(
            child: TextButton(
              onPressed: onGoToList,
              child: Text(l10n.goToList),
            ),
          ),
        ],
      ),
    };
  }

  Widget _previewHeader(PokemonSummary preview) => DetailColorScope(
    id: preview.id,
    spriteUrl: preview.spriteUrl,
    types: const <PokemonType>[],
    builder: (BuildContext context, Color color) =>
        DetailHeader.fromPreview(preview, color: color),
  );
}

/// Contenedor del detalle. La ruta crea el [PokemonDetailCubit] (con BlocProvider)
/// y esta página lo escucha.
class PokemonDetailPage extends StatelessWidget {
  const PokemonDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PokemonDetailCubit, PokemonDetailState>(
      builder: (BuildContext context, PokemonDetailState state) {
        final PokemonDetailCubit cubit = context.read<PokemonDetailCubit>();
        return BlocBuilder<ConnectivityCubit, ConnectivityState>(
          builder: (BuildContext context, ConnectivityState connectivity) {
            return PokemonDetailView(
              state: state,
              connectivity: connectivity,
              age: _ageOf(context, state),
              onUpdate: () => context.read<ConnectivityCubit>().acknowledge(),
              onRetry: cubit.retry,
              onGoToList: () => context.go('/'),
            );
          },
        );
      },
    );
  }

  String? _ageOf(BuildContext context, PokemonDetailState state) {
    if (state is! DetailLoaded) return null;
    return relativeAge(
      state.fetchedAt,
      DateTime.now(),
      AppLocalizations.of(context),
    );
  }
}

class _DetailScroll extends StatelessWidget {
  const _DetailScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
