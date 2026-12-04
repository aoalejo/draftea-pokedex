import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:pokedex/app/connectivity/connection_banner.dart';
import 'package:pokedex/app/connectivity/connectivity_cubit.dart';
import 'package:pokedex/app/locale/language_menu_button.dart';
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

/// Ancho mínimo de una tarjeta en la grilla (D44: 300 px, para que el número entre
/// a la derecha del círculo sin pisarlo).
const double _cardMinWidth = 300;

/// Alto de una tarjeta en la grilla a escala de texto 1 (D44: 120 px).
const double _cardHeight = 120;

/// Separación entre tarjetas, en horizontal y en vertical.
const double _cardSpacing = 12;

/// Padding superior del listado: el primer renglón empieza en este offset.
const double _listTopPadding = 8;

/// Disposición de la grilla: columnas y alto de renglón (tarjeta más separación).
typedef _Layout = ({int columns, double rowExtent});

/// Margen lateral del listado: 16 px, o más si la pantalla supera el ancho máximo
/// del contenido, para centrarlo. El scroll ocupa todo el ancho.
double _sideGutter(double width) =>
    math.max(16, (width - Breakpoints.maxContentWidth) / 2 + 16);

/// Columnas para un ancho de [maxWidth] con [crossExtent] disponible.
/// Por debajo de 600 px es una columna; desde ahí, las que entren con tarjetas
/// de al menos [_cardMinWidth] (D44: se cuenta con mínimo, no con máximo, y nunca menos de una).
int _columnsFor(double maxWidth, double crossExtent) {
  if (maxWidth < Breakpoints.compact) return 1;
  return math.max(
    1,
    ((crossExtent + _cardSpacing) / (_cardMinWidth + _cardSpacing)).floor(),
  );
}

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

  /// Disposición del último layout; null antes del primero.
  _Layout? _layout;

  /// Índice del primer ítem visible, según el último scroll del layout vigente.
  int _topIndex = 0;

  /// Ítem que tiene que quedar arriba tras un cambio de layout. Mientras esté
  /// pendiente, el scroll no se registra (el layout nuevo lo mueve solo).
  int? _anchorIndex;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_recordTopIndex);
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

  /// Guarda el primer ítem visible (no el píxel) para poder reanclarlo tras un reflow.
  void _recordTopIndex() {
    final _Layout? layout = _layout;
    if (layout == null || _anchorIndex != null) return;
    final double rows =
        math.max(0, _controller.offset - _listTopPadding) / layout.rowExtent;
    _topIndex = rows.floor() * layout.columns;
  }

  /// Si cambió la disposición (rotar, cruzar un corte, escalar el texto), deja
  /// arriba el mismo ítem: salta al renglón que lo contiene en el layout nuevo.
  /// Así se conserva el Pokémon y no el píxel (V14, US4).
  void _reanchor(_Layout layout) {
    final _Layout? previous = _layout;
    _layout = layout;
    if (previous == null || previous == layout) return;
    _anchorIndex = _topIndex;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final int? anchor = _anchorIndex;
      if (!mounted || anchor == null || !_controller.hasClients) return;
      final _Layout current = _layout!;
      _anchorIndex = null;
      final double target =
          _listTopPadding + (anchor ~/ current.columns) * current.rowExtent;
      _controller.jumpTo(
        math.min(target, _controller.position.maxScrollExtent),
      );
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
      ListLoading() => _centered(const ListSkeleton()),
      ListEmpty() => _centered(const ListEmptyView()),
      ListError(:final failure) => _centered(
        ListErrorView(failure: failure, onRetry: widget.onRetry),
      ),
      // El scroll ocupa todo el ancho (rueda en los márgenes); el contenido se
      // limita con el padding lateral de [_sideGutter].
      ListLoaded() => _buildLoaded(state),
    };
  }

  /// Estados sin scroll: se limitan al ancho máximo y se centran (D6).
  Widget _centered(Widget child) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: Breakpoints.maxContentWidth,
        ),
        child: child,
      ),
    );
  }

  Widget _buildLoaded(ListLoaded state) {
    final bool hasFooter = !state.hasMore || state.loadMoreFailure != null;
    final TextScaler textScaler = MediaQuery.textScalerOf(context);

    return RefreshIndicator(
      onRefresh: widget.onRefresh ?? () async {},
      child: Stack(
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final double side = _sideGutter(constraints.maxWidth);
              final int columns = _columnsFor(
                constraints.maxWidth,
                constraints.maxWidth - 2 * side,
              );
              final double cellHeight = textScaler.scale(_cardHeight);
              _reanchor((
                columns: columns,
                rowExtent: cellHeight + _cardSpacing,
              ));
              return CustomScrollView(
                controller: _controller,
                // Siempre scrollable: el gesto de refresco tiene que funcionar
                // aunque lo cargado no llene la pantalla.
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: <Widget>[
                  SliverPadding(
                    // Más los márgenes del sistema (barra de navegación de
                    // Android de borde a borde, recortes en horizontal).
                    padding: EdgeInsets.fromLTRB(
                      side + MediaQuery.paddingOf(context).left,
                      8,
                      side + MediaQuery.paddingOf(context).right,
                      16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    sliver: SliverMainAxisGroup(
                      slivers: <Widget>[
                        _itemsSliver(state, columns, cellHeight),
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

  /// Una columna por debajo de 600 px; desde ahí, grilla con las columnas de
  /// [_columnsFor] (D6). Una sola disposición para ambos casos: el alto de renglón
  /// es fijo, así el reanclaje por ítem (V14) es exacto.
  Widget _itemsSliver(ListLoaded state, int columns, double cellHeight) {
    return SliverGrid.builder(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        // Con texto grande la tarjeta crece con él, para que no desborde.
        mainAxisExtent: cellHeight,
        crossAxisSpacing: _cardSpacing,
        mainAxisSpacing: _cardSpacing,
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
          const LanguageMenuButton(),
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
