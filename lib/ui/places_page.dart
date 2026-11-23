import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/local_store.dart';
import '../domain/city.dart';
import '../domain/place.dart';
import '../domain/review.dart';
import 'dados_page.dart';
import 'place_detail_page.dart';
import 'place_form_page.dart';
import 'theme.dart';
import 'widgets.dart';

/// Onde o layout deixa de ser de celular.
///
/// O produto é um site: a tela larga é a primeira, não um caso secundário.
/// Abaixo destes limites a mesma página empilha, porque é estreita — e não
/// porque o celular seja o alvo.
const double _bpDuasColunas = 760;
const double _bpSidebar = 940;
const double _bpTresColunas = 1260;
const double _larguraMaxima = 1320;
const double _larguraSidebar = 252;

/// A lista: o que está aberto agora na cidade escolhida.
class PlacesPage extends StatefulWidget {
  final AppState state;

  const PlacesPage({super.key, required this.state});

  @override
  State<PlacesPage> createState() => _PlacesPageState();
}

class _PlacesPageState extends State<PlacesPage> {
  final TextEditingController _search = TextEditingController();

  AppState get state => widget.state;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openForm({Place? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PlaceFormPage(state: state, existing: existing),
      ),
    );
    if (saved == true && mounted) state.refreshNow();
  }

  Future<void> _abrirDados() async {
    await Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => DadosPage(state: state)));
    if (mounted) state.refreshNow();
  }

  static const String _novaCidade = '\u0000nova';

  Future<void> _pickCity() async {
    final chosen = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Escolha a cidade',
                    style: Theme.of(ctx).textTheme.titleMedium),
              ),
            ),
            for (final c in state.cities)
              ListTile(
                leading: Icon(
                  c.id == state.cityId
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: c.id == state.cityId
                      ? Theme.of(ctx).colorScheme.primary
                      : null,
                ),
                title: Text(c.label),
                onTap: () => Navigator.pop(ctx, c.id),
              ),
            const Divider(height: 12),
            ListTile(
              leading: const Icon(Icons.add_location_alt_outlined),
              title: const Text('Adicionar cidade'),
              onTap: () => Navigator.pop(ctx, _novaCidade),
            ),
          ],
        ),
      ),
    );
    if (chosen == _novaCidade) {
      await _cadastrarCidade();
      return;
    }
    if (chosen != null) await state.setCity(chosen);
  }

  Future<void> _cadastrarCidade() async {
    final cidade = await showDialog<City>(
      context: context,
      builder: (_) => const _DialogoCidade(),
    );
    if (cidade == null) return;
    await state.salvarCidade(cidade);
    await state.setCity(cidade.id);
  }

  Future<void> _confirmHideExamples() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar os lugares de exemplo?'),
        content: const Text(
          'Os lugares marcados como EXEMPLO somem da lista. Eles são '
          'inventados, não são estabelecimentos reais.\n\n'
          'Os que você cadastrou continuam. Dá para trazer os exemplos de '
          'volta pelo mesmo menu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apagar exemplos'),
          ),
        ],
      ),
    );
    if (ok == true) await state.hideAllExamples();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => LayoutBuilder(
        builder: (context, limites) => _build(context, limites.maxWidth),
      ),
    );
  }

  Widget _build(BuildContext context, double largura) {
    final theme = Theme.of(context);
    final comSidebar = largura >= _bpSidebar;
    final colunas = largura >= _bpTresColunas
        ? 3
        : (largura >= _bpDuasColunas ? 2 : 1);
    final total = state.places.inCity(state.cityId).length;

    return Scaffold(
      // Num site o botão fica no cabeçalho, onde as ações da página moram.
      // O botão flutuante é gesto de aplicativo e, numa tela larga, some
      // num canto longe do conteúdo.
      floatingActionButton: comSidebar
          ? null
          : FloatingActionButton.extended(
              onPressed: () => _openForm(),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar lugar'),
            ),
      body: Column(
        children: [
          _CabecalhoSite(
            state: state,
            largura: largura,
            mostrarAcoes: comSidebar,
            aoTrocarCidade: _pickCity,
            aoAdicionar: () => _openForm(),
            aoAbrirDados: _abrirDados,
            aoApagarExemplos: _confirmHideExamples,
            aoRestaurarExemplos: () async {
              await state.places.restoreExamples();
              if (mounted) state.refreshNow();
            },
          ),
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _larguraMaxima),
                child: comSidebar
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: _larguraSidebar,
                            child: _PainelFiltros(
                              state: state,
                              busca: _search,
                              emColuna: true,
                              total: total,
                            ),
                          ),
                          VerticalDivider(
                            width: 1,
                            color: theme.colorScheme.outlineVariant,
                          ),
                          Expanded(child: _lista(context, colunas)),
                        ],
                      )
                    : Column(
                        children: [
                          _PainelFiltros(
                            state: state,
                            busca: _search,
                            emColuna: false,
                            total: total,
                          ),
                          Expanded(child: _lista(context, colunas)),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lista(BuildContext context, int colunas) {
    final grupos = state.grouped;
    final ratings = state.ratings;
    final total = state.places.inCity(state.cityId).length;
    if (state.visible.isEmpty) return _empty(context, total);

    final secoes = <({_Secao cabecalho, List<Place> itens})>[
      if (grupos.favoritos.isNotEmpty)
        (
          cabecalho: _Secao('FAVORITOS', grupos.favoritos.length),
          itens: grupos.favoritos
        ),
      if (grupos.abertos.isNotEmpty)
        (
          cabecalho: _Secao('ABERTOS AGORA', grupos.abertos.length),
          itens: grupos.abertos
        ),
      if (grupos.fechados.isNotEmpty)
        (
          cabecalho: _Secao('FECHADOS', grupos.fechados.length),
          itens: grupos.fechados
        ),
    ];

    return CustomScrollView(
      slivers: [
        for (var i = 0; i < secoes.length; i++) ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, i == 0 ? 14 : 22, 16, 10),
              child: _cabecalhoSecao(context, secoes[i].cabecalho),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: colunas,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                // Altura fixa: um cartão mais alto que o vizinho abriria um
                // buraco na linha inteira. Em coluna única o cartão é largo
                // e o nome cabe numa linha — reservar duas deixa um vazio
                // embaixo de cada um.
                mainAxisExtent: colunas == 1 ? 102 : 118,
              ),
              delegate: SliverChildBuilderDelegate(
                childCount: secoes[i].itens.length,
                (context, j) {
                  final place = secoes[i].itens[j];
                  return _PlaceCard(
                    place: place,
                    linhasDoNome: colunas == 1 ? 1 : 2,
                    now: state.now,
                    rating: ratings[place.id] ?? RatingSummary.none,
                    favorito: state.favoritos.contains(place.id),
                    aoFavoritar: () => state.alternarFavorito(place.id),
                    onTap: () async {
                      await Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PlaceDetailPage(
                            state: state,
                            placeId: place.id,
                          ),
                        ),
                      );
                      if (mounted) state.refreshNow();
                    },
                  );
                },
              ),
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }

  Widget _cabecalhoSecao(BuildContext context, _Secao secao) {
    final theme = Theme.of(context);
    final aberto = secao.titulo.startsWith('ABERTOS');
    final favorito = secao.titulo.startsWith('FAVORITOS');
    return Row(
      children: [
        Text(
          '${secao.titulo} · ${secao.quantidade}',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: favorito
                ? const Color(0xFFE2A208)
                : (aberto
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Divider(color: theme.colorScheme.outlineVariant, height: 1),
        ),
      ],
    );
  }

  Widget _empty(BuildContext context, int total) {
    if (total == 0) {
      return EmptyState(
        icon: Icons.storefront_outlined,
        title: 'Nenhum lugar nesta cidade',
        message: 'Cadastre o primeiro e ele aparece aqui com o horário.',
        action: FilledButton.icon(
          onPressed: () => _openForm(),
          icon: const Icon(Icons.add),
          label: const Text('Adicionar lugar'),
        ),
      );
    }
    if (state.onlyOpen) {
      return EmptyState(
        icon: Icons.bedtime_outlined,
        title: 'Nada aberto agora',
        message: 'São $total lugares cadastrados, mas nenhum está aberto '
            'neste momento.',
        action: TextButton(
          onPressed: () => state.setOnlyOpen(false),
          child: const Text('Ver todos'),
        ),
      );
    }
    return const EmptyState(
      icon: Icons.search_off,
      title: 'Nada encontrado',
      message: 'Nenhum lugar com esse nome ou tipo nesta cidade.',
    );
  }
}

/// A barra do topo: nome do site, cidade e as ações da página.
class _CabecalhoSite extends StatelessWidget {
  final AppState state;
  final double largura;
  final bool mostrarAcoes;
  final VoidCallback aoTrocarCidade;
  final VoidCallback aoAdicionar;
  final VoidCallback aoAbrirDados;
  final VoidCallback aoApagarExemplos;
  final VoidCallback aoRestaurarExemplos;

  const _CabecalhoSite({
    required this.state,
    required this.largura,
    required this.mostrarAcoes,
    required this.aoTrocarCidade,
    required this.aoAdicionar,
    required this.aoAbrirDados,
    required this.aoApagarExemplos,
    required this.aoRestaurarExemplos,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        border: Border(
          bottom: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            // Largura exata, e não um teto: com um teto o conteúdo encolhe
            // até caber nele mesmo e o cabeçalho termina antes da grade.
            width: largura < _larguraMaxima ? largura : _larguraMaxima,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                children: [
                  Text('Tá Aberto?',
                      style: theme.appBarTheme.titleTextStyle),
                  if (mostrarAcoes) ...[
                    const SizedBox(width: 18),
                    // Um teto, e não Flexible: com flex a pílula disputa o
                    // espaço livre com o Spacer em pé de igualdade, fica com
                    // metade dele sem usar, e as ações param no meio da
                    // barra em vez de alinharem com a grade.
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 300),
                      child: _PilulaCidade(
                          state: state, aoTocar: aoTrocarCidade),
                    ),
                  ],
                  const Spacer(),
                  if (mostrarAcoes) ...[
                    FilledButton.icon(
                      onPressed: aoAdicionar,
                      icon: const Icon(Icons.add, size: 19),
                      label: const Text('Adicionar lugar'),
                    ),
                    const SizedBox(width: 6),
                  ],
                  IconButton(
                    tooltip: 'Atualizar',
                    onPressed: state.refreshNow,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (v) {
                      if (v == 'dados') aoAbrirDados();
                      if (v == 'apagar') aoApagarExemplos();
                      if (v == 'restaurar') aoRestaurarExemplos();
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'dados',
                        child: Text('Meus dados e cópia de segurança'),
                      ),
                      PopupMenuDivider(),
                      PopupMenuItem(
                        value: 'apagar',
                        child: Text('Apagar lugares de exemplo'),
                      ),
                      PopupMenuItem(
                        value: 'restaurar',
                        child: Text('Trazer os exemplos de volta'),
                      ),
                    ],
                  ),
                ],
              ),
                  if (!mostrarAcoes) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _PilulaCidade(
                          state: state, aoTocar: aoTrocarCidade),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PilulaCidade extends StatelessWidget {
  final AppState state;
  final VoidCallback aoTocar;

  const _PilulaCidade({required this.state, required this.aoTocar});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (state.cities.isEmpty) return const SizedBox.shrink();
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: aoTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 7, 10, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on, size: 17, color: theme.colorScheme.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  state.city?.label ?? 'Escolha a cidade',
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600, fontSize: 14.5),
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.expand_more, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Busca, "só abertos" e tipos.
///
/// Em coluna na tela larga, onde sobra espaço lateral e os filtros ficam
/// sempre à vista; em linha na estreita, onde a altura é o recurso caro.
class _PainelFiltros extends StatelessWidget {
  final AppState state;
  final TextEditingController busca;
  final bool emColuna;
  final int total;

  const _PainelFiltros({
    required this.state,
    required this.busca,
    required this.emColuna,
    required this.total,
  });

  @override
  Widget build(BuildContext context) => emColuna
      ? _coluna(context)
      : _linha(context);

  Widget _campoBusca(BuildContext context) => TextField(
        controller: busca,
        onChanged: state.setQuery,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: 'Buscar por nome ou tipo',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: state.query.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () {
                    busca.clear();
                    state.setQuery('');
                  },
                ),
        ),
      );

  Widget _chipAbertos(BuildContext context) {
    final theme = Theme.of(context);
    return FilterChip(
      selected: state.onlyOpen,
      onSelected: state.setOnlyOpen,
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      avatar: Icon(Icons.bolt,
          size: 16,
          color: state.onlyOpen
              ? theme.colorScheme.onPrimary
              : theme.colorScheme.onSurfaceVariant),
      label: const Text('Só abertos agora'),
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: state.onlyOpen ? FontWeight.w600 : FontWeight.w500,
        color: state.onlyOpen
            ? theme.colorScheme.onPrimary
            : theme.colorScheme.onSurface,
      ),
    );
  }

  Widget _chipTipo(BuildContext context, PlaceKind tipo) {
    final theme = Theme.of(context);
    final marcado = state.tipos.contains(tipo);
    final cor = KindColors.of(tipo);
    return FilterChip(
      selected: marcado,
      onSelected: (_) => state.alternarTipo(tipo),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      selectedColor: cor.withValues(alpha: 0.16),
      side: marcado ? BorderSide(color: cor, width: 1.3) : BorderSide.none,
      avatar: Icon(iconFor(tipo),
          size: 15,
          color: marcado ? cor : theme.colorScheme.onSurfaceVariant),
      label: Text(tipo.label),
      labelStyle: TextStyle(
        fontSize: 12.5,
        fontWeight: marcado ? FontWeight.w600 : FontWeight.w500,
        color: marcado ? cor : theme.colorScheme.onSurface,
      ),
    );
  }

  Widget _rotulo(BuildContext context, String texto) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          texto,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.8,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      );

  Widget _coluna(BuildContext context) {
    final theme = Theme.of(context);
    final tipos = state.tiposDisponiveis;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _campoBusca(context),
          const SizedBox(height: 16),
          _chipAbertos(context),
          if (tipos.length > 1) ...[
            const SizedBox(height: 22),
            Row(
              children: [
                _rotulo(context, 'TIPO'),
                const Spacer(),
                if (state.tipos.isNotEmpty)
                  InkWell(
                    onTap: state.limparTipos,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8, left: 6),
                      child: Text('limpar',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                  ),
              ],
            ),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final t in tipos) _chipTipo(context, t)],
            ),
          ],
          const SizedBox(height: 22),
          Text(
            total == 0
                ? 'Nenhum lugar nesta cidade'
                : '${state.openCount} de $total abertos agora',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (state.exampleCount > 0) ...[
            const SizedBox(height: 14),
            Text(
              'Os marcados EXEMPLO são lugares inventados.',
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _linha(BuildContext context) {
    final theme = Theme.of(context);
    final tipos = state.tiposDisponiveis;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _campoBusca(context),
          const SizedBox(height: 10),
          Row(
            children: [
              Flexible(child: _chipAbertos(context)),
              const SizedBox(width: 10),
              if (total > 0)
                Flexible(
                  child: Text(
                    '${state.openCount} de $total abertos',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 12.5),
                    textAlign: TextAlign.right,
                    overflow: TextOverflow.ellipsis,
                    softWrap: false,
                  ),
                ),
            ],
          ),
          if (tipos.length > 1) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.zero,
                itemCount: tipos.length + (state.tipos.isEmpty ? 0 : 1),
                separatorBuilder: (_, _) => const SizedBox(width: 7),
                itemBuilder: (context, i) => i == tipos.length
                    ? ActionChip(
                        onPressed: state.limparTipos,
                        avatar: const Icon(Icons.close, size: 15),
                        label: const Text('Limpar'),
                        labelStyle: const TextStyle(fontSize: 12.5),
                        visualDensity: VisualDensity.compact,
                      )
                    : _chipTipo(context, tipos[i]),
              ),
            ),
          ],
          if (state.exampleCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 10, left: 2),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 14, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Os marcados EXEMPLO são lugares inventados.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Um título de grupo dentro da lista.
class _Secao {
  final String titulo;
  final int quantidade;
  const _Secao(this.titulo, this.quantidade);
}

class _PlaceCard extends StatelessWidget {
  final Place place;

  /// Em coluna única o cartão é largo e o nome cabe numa linha; na grade
  /// ele é estreito e precisa de duas, senão vira reticências.
  final int linhasDoNome;
  final DateTime now;
  final RatingSummary rating;
  final bool favorito;
  final VoidCallback onTap;
  final VoidCallback aoFavoritar;

  const _PlaceCard({
    required this.place,
    required this.linhasDoNome,
    required this.now,
    required this.rating,
    required this.favorito,
    required this.onTap,
    required this.aoFavoritar,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = place.statusAt(now);

    // Um lugar fechado continua legível, mas não disputa atenção com os que
    // estão abertos — que é a pergunta que trouxe a pessoa até aqui.
    final apagado = !status.isOpen && status.changesAt != null;

    return Opacity(
      opacity: apagado ? 0.72 : 1,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlaceAvatar(kind: place.kind),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              place.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                                fontSize: 15.5,
                                height: 1.15,
                              ),
                              maxLines: linhasDoNome,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (place.isExample) ...[
                            const SizedBox(width: 6),
                            const ExampleChip(),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      KindAndRating(kind: place.kind, summary: rating),
                      const SizedBox(height: 7),
                      Align(
                        alignment: Alignment.centerLeft,
                        child:
                            OpenBadge(status: status, now: now, compact: true),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: aoFavoritar,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 34, height: 34),
                  tooltip: favorito ? 'Tirar dos favoritos' : 'Favoritar',
                  icon: Icon(
                    favorito ? Icons.favorite : Icons.favorite_border,
                    size: 19,
                    color: favorito
                        ? const Color(0xFFE2456B)
                        : theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cadastro de uma cidade nova.
class _DialogoCidade extends StatefulWidget {
  const _DialogoCidade();

  @override
  State<_DialogoCidade> createState() => _DialogoCidadeState();
}

class _DialogoCidadeState extends State<_DialogoCidade> {
  final _nome = TextEditingController();
  final _uf = TextEditingController();
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _uf.dispose();
    super.dispose();
  }

  void _salvar() {
    final nome = _nome.text.trim();
    final uf = _uf.text.trim().toUpperCase();
    if (nome.isEmpty) {
      setState(() => _erro = 'Escreva o nome da cidade.');
      return;
    }
    if (uf.length != 2) {
      setState(() => _erro = 'O estado tem duas letras, como PR.');
      return;
    }
    Navigator.pop(
        context, City(id: IdGenerator.next('cid'), name: nome, uf: uf));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Adicionar cidade'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nome,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Cidade',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _uf,
            maxLength: 2,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: 'Estado',
              hintText: 'PR',
              counterText: '',
              errorText: _erro,
              border: const OutlineInputBorder(),
            ),
            onSubmitted: (_) => _salvar(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _salvar, child: const Text('Adicionar')),
      ],
    );
  }
}
