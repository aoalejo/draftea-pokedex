import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/app/connectivity/connection_banner.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/locale/language_menu_button.dart';
import 'package:pokedex/core/format/relative_age.dart';
import 'package:pokedex/core/layout/breakpoints.dart';
import 'package:pokedex/core/platform/refresh_button_policy.dart';
import 'package:pokedex/features/pokedex/data/sprite_urls.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_detail.dart';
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
    required this.onUpdate,
    this.onRefresh,
    this.languageAction,
    super.key,
  });

  final PokemonDetailState state;

  /// Globo de idioma, a la izquierda de "Refrescar" (D39). Lo pone el contenedor.
  final Widget? languageAction;
  final VoidCallback onRetry;
  final VoidCallback onGoToList;

  /// Estado de red para la franja (T040). Sin franja si es [ConnectivityOnline].
  final ConnectivityState connectivity;

  /// Antigüedad de lo mostrado, si hay datos.
  final String? age;

  /// Toca "Actualizar" en la franja: refresca y, si la red responde, `acknowledge()`.
  final VoidCallback onUpdate;

  /// Deslizar hacia abajo y botón "Refrescar" (web y escritorio). Null no hace nada.
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Future<void> Function() refresh = onRefresh ?? () async {};
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: <Widget>[
          ?languageAction,
          if (onRefresh != null && showsRefreshButton())
            TextButton.icon(
              onPressed: () => refresh(),
              icon: const Icon(Icons.refresh),
              label: Text(l10n.refresh),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          ConnectionBanner(state: connectivity, age: age, onUpdate: onUpdate),
          Expanded(
            child: RefreshIndicator(onRefresh: refresh, child: _body(l10n)),
          ),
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
            builder: (BuildContext context, Color color) =>
                _loadedLayout(context, detail, color),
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

  /// Con datos: una columna, o desde 840 px y en horizontal, la cabecera a la
  /// izquierda y los datos a la derecha (FR-021).
  Widget _loadedLayout(
    BuildContext context,
    PokemonDetail detail,
    Color color,
  ) {
    final Widget header = DetailHeader.fromDetail(detail, color: color);
    final Widget facts = DetailFacts(
      heightDecimeters: detail.heightDecimeters,
      weightHectograms: detail.weightHectograms,
    );
    final Widget stats = StatBars(stats: detail.stats, color: color);
    final Widget abilities = AbilitiesSection(abilities: detail.abilities);

    if (!_isTwoColumn(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[header, facts, stats, abilities],
      );
    }
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: Breakpoints.maxContentWidth,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Expanded(child: header),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[facts, stats, abilities],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _isTwoColumn(BuildContext context) {
    final bool wide = MediaQuery.sizeOf(context).width >= Breakpoints.medium;
    final bool landscape =
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return wide || landscape;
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
              onUpdate: () => _refresh(context),
              onRefresh: () => _refresh(context),
              onRetry: cubit.retry,
              onGoToList: () => context.go('/'),
              languageAction: const LanguageMenuButton(),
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

  /// Refresca el detalle. Si la red respondió, la franja pasa a "Online" (FR-031).
  Future<void> _refresh(BuildContext context) async {
    final bool responded = await context.read<PokemonDetailCubit>().refresh();
    if (responded && context.mounted) {
      context.read<ConnectivityCubit>().acknowledge();
    }
  }
}

class _DetailScroll extends StatelessWidget {
  const _DetailScroll({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // Android 15+ dibuja de borde a borde: sin este margen, lo último del
    // detalle queda debajo de la barra de navegación del sistema.
    final EdgeInsets insets = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      // Siempre scrollable: el gesto de refresco tiene que funcionar aunque
      // el contenido no llene la pantalla.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(insets.left, 0, insets.right, insets.bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
