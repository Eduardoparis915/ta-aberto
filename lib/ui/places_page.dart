import 'package:flutter/material.dart';

import '../app_state.dart';
import '../domain/place.dart';
import '../domain/city.dart';
import '../domain/review.dart';
import '../data/local_store.dart';
import 'theme.dart';
import 'place_detail_page.dart';
import 'dados_page.dart';
import 'place_form_page.dart';
import 'widgets.dart';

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

  /// Marcador para a opção "adicionar" dentro da mesma folha de escolha.
  static const String _novaCidade = '\u0000nova';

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
      builder: (context, _) => _build(context),
    );
  }

  Widget _build(BuildContext context) {
    final grupos = state.grouped;
    final ratings = state.ratings;
    final total = state.places.inCity(state.cityId).length;
    final places = state.visible;

    // Cabeçalho de seção e cartões numa lista só, para rolar junto.
    final entradas = <Object>[];
    if (grupos.favoritos.isNotEmpty) {
      entradas.add(_Secao('FAVORITOS', grupos.favoritos.length));
      entradas.addAll(grupos.favoritos);
    }
    if (grupos.abertos.isNotEmpty) {
      entradas.add(_Secao('ABERTOS AGORA', grupos.abertos.length));
      entradas.addAll(grupos.abertos);
    }
    if (grupos.fechados.isNotEmpty) {
      entradas.add(_Secao('FECHADOS', grupos.fechados.length));
      entradas.addAll(grupos.fechados);
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Adicionar lugar'),
      ),
      body: SafeArea(
        child: Center(
          // Na web a janela é larga; uma lista esticada de ponta a ponta
          // fica ilegível. O título entra na mesma coluna que a lista: numa
          // AppBar ele fica grudado na borda esquerda enquanto o conteúdo
          // está centralizado, e os dois parecem de telas diferentes.
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _titleBar(context),
                _header(context, total: total),
                if (state.exampleCount > 0) _exampleNotice(context),
                const SizedBox(height: 4),
                Expanded(
                  child: places.isEmpty
                      ? _empty(context, total)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 2, 16, 100),
                          itemCount: entradas.length,
                          itemBuilder: (context, i) {
                            final entrada = entradas[i];
                            if (entrada is _Secao) {
                              return _cabecalhoSecao(context, entrada,
                                  primeiro: i == 0);
                            }
                            final place = entrada as Place;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _PlaceCard(
                                place: place,
                                now: state.now,
                                rating: ratings[place.id] ?? RatingSummary.none,
                                favorito: state.favoritos.contains(place.id),
                                aoFavoritar: () =>
                                    state.alternarFavorito(place.id),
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
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _titleBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 6, 2),
      child: Row(
        children: [
          Text('Tá Aberto?', style: Theme.of(context).appBarTheme.titleTextStyle),
          const Spacer(),
          IconButton(
            tooltip: 'Atualizar',
            onPressed: state.refreshNow,
            icon: const Icon(Icons.refresh_rounded),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'dados') {
                await Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => DadosPage(state: state),
                ));
                if (mounted) state.refreshNow();
              }
              if (value == 'apagar') await _confirmHideExamples();
              if (value == 'restaurar') {
                await state.places.restoreExamples();
                if (mounted) state.refreshNow();
              }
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
    );
  }

  Widget _header(BuildContext context, {required int total}) {
    final theme = Theme.of(context);
    final cities = state.cities;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (cities.isNotEmpty)
                // O nome da cidade é o que pode crescer; numa tela estreita
                // ele encurta em vez de empurrar o filtro para fora.
                Flexible(
                  child: Material(
                    color: theme.colorScheme.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(999),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: _pickCity,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 8, 10, 8),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.location_on,
                                size: 17, color: theme.colorScheme.primary),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                state.city?.label ?? 'Escolha a cidade',
                                overflow: TextOverflow.ellipsis,
                                softWrap: false,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14.5),
                              ),
                            ),
                            const SizedBox(width: 2),
                            const Icon(Icons.expand_more, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 8),
              FilterChip(
                selected: state.onlyOpen,
                onSelected: state.setOnlyOpen,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  Icons.bolt,
                  size: 16,
                  color: state.onlyOpen
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                label: const Text('Só abertos agora'),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      state.onlyOpen ? FontWeight.w600 : FontWeight.w500,
                  color: state.onlyOpen
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          TextField(
            controller: _search,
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
                        _search.clear();
                        state.setQuery('');
                      },
                    ),
            ),
          ),
          if (state.tiposDisponiveis.length > 1) ...[
            const SizedBox(height: 10),
            _filtroDeTipos(context),
          ],
        ],
      ),
    );
  }

  /// Os tipos presentes na cidade, como chips que se somam.
  ///
  /// Marcar dois tipos mostra os dois — é o que a pessoa espera ao tocar em
  /// "Pizzaria" e depois em "Lanchonete" com fome.
  Widget _filtroDeTipos(BuildContext context) {
    final theme = Theme.of(context);
    final tipos = state.tiposDisponiveis;
    return SizedBox(
      height: 34,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: tipos.length + (state.tipos.isEmpty ? 0 : 1),
        separatorBuilder: (_, _) => const SizedBox(width: 7),
        itemBuilder: (context, i) {
          if (i == tipos.length) {
            return ActionChip(
              onPressed: state.limparTipos,
              avatar: const Icon(Icons.close, size: 15),
              label: const Text('Limpar'),
              labelStyle: const TextStyle(fontSize: 12.5),
              visualDensity: VisualDensity.compact,
            );
          }
          final tipo = tipos[i];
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
        },
      ),
    );
  }

  Widget _cabecalhoSecao(BuildContext context, _Secao secao,
      {required bool primeiro}) {
    final theme = Theme.of(context);
    final aberto = secao.titulo.startsWith('ABERTOS');
    final favorito = secao.titulo.startsWith('FAVORITOS');
    return Padding(
      padding: EdgeInsets.only(top: primeiro ? 6 : 18, bottom: 8, left: 2),
      child: Row(
        children: [
          // Um Text só, e não título e número separados: além de ler melhor,
          // é o texto inteiro que os testes procuram.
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
            child: Divider(
              color: theme.colorScheme.outlineVariant,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _exampleNotice(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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

/// Um título de grupo dentro da lista.
class _Secao {
  final String titulo;
  final int quantidade;
  const _Secao(this.titulo, this.quantidade);
}

class _PlaceCard extends StatelessWidget {
  final Place place;
  final DateTime now;
  final RatingSummary rating;
  final bool favorito;
  final VoidCallback onTap;
  final VoidCallback aoFavoritar;

  const _PlaceCard({
    required this.place,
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
          padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlaceAvatar(kind: place.kind),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            place.name,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                              height: 1.15,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (place.isExample) ...[
                          const SizedBox(width: 7),
                          const ExampleChip(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    KindAndRating(kind: place.kind, summary: rating),
                    const SizedBox(height: 7),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OpenBadge(status: status, now: now, compact: true),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: aoFavoritar,
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                // O alvo de toque padrão é 48x48 e rouba a largura do nome
                // num cartão de celular.
                constraints: const BoxConstraints.tightFor(width: 34, height: 34),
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
      context,
      City(id: IdGenerator.next('cid'), name: nome, uf: uf),
    );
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
