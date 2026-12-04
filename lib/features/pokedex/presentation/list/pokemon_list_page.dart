import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/app/connectivity/connection_banner.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/core/format/relative_age.dart';
import 'package:pokedex/core/layout/breakpoints.dart';
import 'package:pokedex/core/platform/refresh_button_policy.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_state.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/list_status_views.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/pokemon_card.dart';
import 'package:pokedex/l10n/app_localizations.dart';

/// Ancho máximo de una tarjeta en la grilla (D6: unos 200 px).
const double _cardMaxWidth = 200;

/// Alto fijo de una tarjeta en la grilla; el contenido de la tarjeta mide unos 140 px.
const double _cardHeight = 150;

/// Vista pura del listado (D24): pinta [state] y avisa por los callbacks. No lee el Cubit.
class PokemonListView extends StatefulWidget {
  const PokemonListView({
    required this.state,
    required this.onItemVisible,
    required this.onRetry,
    required this.onRetryLoadMore,
    required this.onOpen,
    this.onRefresh,
    super.key,
  });

  final PokemonListState state;
  final ValueChanged<int> onItemVisible;
  final VoidCallback onRetry;
  final VoidCallback onRetryLoadMore;
  final ValueChanged<PokemonSummary> onOpen;

  /// Deslizar hacia abajo desde el principio (FR-030). Null no hace nada.
  final Future<void> Function()? onRefresh;

  @override
  State<PokemonListView> createState() => _PokemonListViewState();
}

class _PokemonListViewState extends State<PokemonListView> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _requestNextIfNotFilled();
  }

  @override
  void didUpdateWidget(PokemonListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) _requestNextIfNotFilled();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Si lo cargado no llena la pantalla, no hay scroll que dispare la carga:
  /// se pide el último ítem después del frame (FR-003).
  void _requestNextIfNotFilled() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final PokemonListState state = widget.state;
      if (state is! ListLoaded) return;
      if (_controller.position.maxScrollExtent > 0) return;
      widget.onItemVisible(state.items.length - 1);
    });
  }

  /// Avisa después del frame: el Cubit emite y no se puede emitir durante un build.
  void _notifyVisible(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onItemVisible(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final PokemonListState state = widget.state;
    final Widget content = switch (state) {
      ListLoading() => const ListSkeleton(),
      ListEmpty() => const ListEmptyView(),
      ListError(:final failure) => ListErrorView(
        failure: failure,
        onRetry: widget.onRetry,
      ),
      ListLoaded() => _buildLoaded(state),
    };
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: Breakpoints.maxContentWidth,
        ),
        child: content,
      ),
    );
  }

  Widget _buildLoaded(ListLoaded state) {
    final bool hasFooter = !state.hasMore || state.loadMoreFailure != null;

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: Stack(
        children: <Widget>[
          // El ancho lo da el padre (ya limitado a 1200 px): de ahí sale el corte.
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return CustomScrollView(
                controller: _controller,
                // Siempre scrollable: el gesto de refresco tiene que funcionar
                // aunque lo cargado no llene la pantalla.
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    sliver: SliverMainAxisGroup(
                      slivers: <Widget>[
                        constraints.maxWidth < Breakpoints.compact
                            ? _listSliver(state)
                            : _gridSliver(state),
                        if (hasFooter)
                          SliverToBoxAdapter(child: _footer(state)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          if (state.loadMore == LoadMoreStatus.loading)
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: LoadingMoreBar(),
            ),
        ],
      ),
    );
  }

  /// Una columna por debajo de 600 px (D6).
  Widget _listSliver(ListLoaded state) {
    return SliverList.builder(
      itemCount: state.items.length,
      itemBuilder: (BuildContext context, int index) {
        _notifyVisible(index);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: _card(state.items[index]),
        );
      },
    );
  }

  /// Grilla desde 600 px: tarjetas de hasta [_cardMaxWidth] px, con más columnas
  /// a medida que hay ancho (D6).
  Widget _gridSliver(ListLoaded state) {
    return SliverGrid.builder(
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _cardMaxWidth,
        mainAxisExtent: _cardHeight,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: state.items.length,
      itemBuilder: (BuildContext context, int index) {
        _notifyVisible(index);
        return _card(state.items[index]);
      },
    );
  }

  Widget _card(PokemonSummary summary) {
    return PokemonCard(summary: summary, onTap: () => widget.onOpen(summary));
  }

  Widget _footer(ListLoaded state) {
    final Failure? failure = state.loadMoreFailure;
    if (failure != null) {
      return LoadMoreFailedFooter(
        failure: failure,
        onRetry: widget.onRetryLoadMore,
      );
    }
    return const EndOfListFooter();
  }
}

/// Contenedor del listado: crea el Cubit con [BlocProvider] y carga la primera página.
class PokemonListPage extends StatelessWidget {
  const PokemonListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PokemonListCubit>(
      create: (BuildContext context) =>
          PokemonListCubit(repository: context.read<PokemonRepository>())
            ..load(),
      child: const _PokemonListScaffold(),
    );
  }
}

class _PokemonListScaffold extends StatelessWidget {
  const _PokemonListScaffold();

  @override
  Widget build(BuildContext context) {
    final PokemonListCubit cubit = context.read<PokemonListCubit>();
    final AppLocalizations l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appTitle),
        actions: <Widget>[
          if (showsRefreshButton())
            TextButton.icon(
              onPressed: () => _refresh(context),
              icon: const Icon(Icons.refresh),
              label: Text(l10n.refresh),
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          BlocBuilder<PokemonListCubit, PokemonListState>(
            builder: (BuildContext context, PokemonListState state) {
              final ListLoaded? loaded = state is ListLoaded ? state : null;
              return BlocBuilder<ConnectivityCubit, ConnectivityState>(
                builder:
                    (BuildContext context, ConnectivityState connectivity) {
                      return ConnectionBanner(
                        state: connectivity,
                        age: loaded == null
                            ? null
                            : relativeAge(
                                loaded.oldestFetchedAt,
                                DateTime.now(),
                                AppLocalizations.of(context),
                              ),
                        onUpdate: () => _refresh(context),
                      );
                    },
              );
            },
          ),
          Expanded(
            child: BlocBuilder<PokemonListCubit, PokemonListState>(
              builder: (BuildContext context, PokemonListState state) {
                return PokemonListView(
                  state: state,
                  onItemVisible: cubit.onItemVisible,
                  onRetry: cubit.retry,
                  onRetryLoadMore: cubit.retryLoadMore,
                  onRefresh: () => _refresh(context),
                  onOpen: (PokemonSummary summary) =>
                      context.push('/pokemon/${summary.id}', extra: summary),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Refresca el listado. Si la red respondió, la franja pasa a "Online" (FR-031).
  Future<void> _refresh(BuildContext context) async {
    final bool responded = await context.read<PokemonListCubit>().refresh();
    if (responded && context.mounted) {
      context.read<ConnectivityCubit>().acknowledge();
    }
  }
}
