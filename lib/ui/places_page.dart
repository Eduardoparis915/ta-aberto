import 'package:flutter/material.dart';

import '../app_state.dart';
import '../domain/place.dart';
import '../domain/review.dart';
import 'place_detail_page.dart';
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
          ],
        ),
      ),
    );
    if (chosen != null) await state.setCity(chosen);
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
    final places = state.visible;
    final ratings = state.ratings;
    final total = state.places.inCity(state.cityId).length;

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
                _header(context, open: state.openCount, total: total),
                if (state.exampleCount > 0) _exampleNotice(context),
                const SizedBox(height: 4),
                Expanded(
                  child: places.isEmpty
                      ? _empty(context, total)
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                          itemCount: places.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (context, i) {
                            final place = places[i];
                            return _PlaceCard(
                              place: place,
                              now: state.now,
                              rating: ratings[place.id] ?? RatingSummary.none,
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
              if (value == 'apagar') await _confirmHideExamples();
              if (value == 'restaurar') {
                await state.places.restoreExamples();
                if (mounted) state.refreshNow();
              }
            },
            itemBuilder: (_) => const [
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

  Widget _header(BuildContext context, {required int open, required int total}) {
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
                Material(
                  color: theme.colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: _pickCity,
                    child: Padding(
                      padding:
                          const EdgeInsets.fromLTRB(12, 8, 10, 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_on,
                              size: 17, color: theme.colorScheme.primary),
                          const SizedBox(width: 6),
                          Text(
                            state.city?.label ?? 'Escolha a cidade',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14.5),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.expand_more, size: 18),
                        ],
                      ),
                    ),
                  ),
                ),
              const Spacer(),
              if (total > 0)
                Text.rich(
                  TextSpan(children: [
                    TextSpan(
                      text: '$open',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: open > 0
                            ? theme.colorScheme.primary
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    TextSpan(
                      text: ' de $total abertos',
                      style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ]),
                  style: theme.textTheme.bodySmall?.copyWith(fontSize: 13),
                ),
            ],
          ),
          const SizedBox(height: 10),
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
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: FilterChip(
              selected: state.onlyOpen,
              onSelected: state.setOnlyOpen,
              showCheckmark: false,
              avatar: Icon(
                Icons.bolt,
                size: 17,
                color: state.onlyOpen
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              label: const Text('Só abertos agora'),
              labelStyle: TextStyle(
                fontSize: 13.5,
                fontWeight: state.onlyOpen ? FontWeight.w600 : FontWeight.w500,
                color: state.onlyOpen
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurface,
              ),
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
              'Os marcados EXEMPLO são inventados — cadastre os de verdade '
              'no botão abaixo.',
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

class _PlaceCard extends StatelessWidget {
  final Place place;
  final DateTime now;
  final RatingSummary rating;
  final VoidCallback onTap;

  const _PlaceCard({
    required this.place,
    required this.now,
    required this.rating,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = place.statusAt(now);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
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
                    const SizedBox(height: 3),
                    KindAndRating(kind: place.kind, summary: rating),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OpenBadge(status: status, now: now, compact: true),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Icon(Icons.chevron_right,
                    size: 20, color: theme.colorScheme.outline),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
