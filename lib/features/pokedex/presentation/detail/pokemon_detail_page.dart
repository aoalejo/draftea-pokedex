import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/presentation/detail/not_found_page.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/detail/pokemon_detail_state.dart';
import 'package:pokedex/features/pokedex/presentation/detail/widgets/abilities_section.dart';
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
    super.key,
  });

  final PokemonDetailState state;
  final VoidCallback onRetry;
  final VoidCallback onGoToList;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Color color = Theme.of(context).colorScheme.primaryContainer;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appTitle)),
      body: switch (state) {
        DetailLoading(:final preview) => _DetailScroll(
          children: <Widget>[
            if (preview != null) _previewHeader(preview, color),
            const DetailSkeleton(),
          ],
        ),
        DetailLoaded(:final detail) => _DetailScroll(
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
        DetailNotFound() => const _DetailScroll(
          children: <Widget>[NotFoundBody()],
        ),
        DetailError(:final failure, :final preview) => _DetailScroll(
          children: <Widget>[
            if (preview != null) _previewHeader(preview, color),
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
      },
    );
  }

  Widget _previewHeader(PokemonSummary preview, Color color) =>
      DetailHeader.fromPreview(preview, color: color);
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
        return PokemonDetailView(
          state: state,
          onRetry: cubit.retry,
          onGoToList: () => context.go('/'),
        );
      },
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
