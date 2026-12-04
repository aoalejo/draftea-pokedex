import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/app/connectivity/connection_banner.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/core/errors/failures.dart';
import 'package:pokedex/core/format/relative_age.dart';
import 'package:pokedex/core/platform/refresh_button_policy.dart';
import 'package:pokedex/features/pokedex/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokedex/domain/pokemon_repository.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_cubit.dart';
import 'package:pokedex/features/pokedex/presentation/list/pokemon_list_state.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/list_status_views.dart';
import 'package:pokedex/features/pokedex/presentation/list/widgets/pokemon_card.dart';
import 'package:pokedex/l10n/app_localizations.dart';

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
    return switch (state) {
      ListLoading() => const ListSkeleton(),
      ListEmpty() => const ListEmptyView(),
      ListError(:final failure) => ListErrorView(
        failure: failure,
        onRetry: widget.onRetry,
      ),
      ListLoaded() => _buildLoaded(state),
    };
  }

  Widget _buildLoaded(ListLoaded state) {
    final bool hasFooter = !state.hasMore || state.loadMoreFailure != null;
    final int footerCount = hasFooter ? 1 : 0;

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: Stack(
        children: <Widget>[
          ListView.builder(
            controller: _controller,
            // Siempre scrollable: el gesto de refresco tiene que funcionar aunque
            // lo cargado no llene la pantalla.
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: state.items.length + footerCount,
            itemBuilder: (BuildContext context, int index) {
              if (index == state.items.length) return _footer(state);
              _notifyVisible(index);
              final PokemonSummary summary = state.items[index];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: PokemonCard(
                  summary: summary,
                  onTap: () => widget.onOpen(summary),
                ),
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
