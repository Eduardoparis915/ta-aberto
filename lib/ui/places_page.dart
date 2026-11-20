import 'package:flutter/material.dart';

import '../app_state.dart';
import '../domain/place.dart';
import '../domain/review.dart';
import 'place_detail_page.dart';
import 'place_form_page.dart';
import 'widgets.dart';

/// A lista: o que esta aberto agora na cidade escolhida.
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

  Future<void> _confirmHideExamples() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar os lugares de exemplo?'),
        content: const Text(
          'Os lugares marcados como EXEMPLO somem da lista. Eles sao '
          'inventados, nao sao estabelecimentos reais.\n\n'
          'Os que voce cadastrou continuam. Da para trazer os exemplos de '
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
    final theme = Theme.of(context);
    final places = state.visible;
    final ratings = state.ratings;
    final total = state.places.inCity(state.cityId).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ta Aberto?'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            onPressed: state.refreshNow,
            icon: const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            onSelected: (value) async {
              if (value == 'apagar') await _confirmHideExamples();
              if (value == 'restaurar') await state.places.restoreExamples();
              if (value == 'restaurar' && mounted) state.refreshNow();
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'apagar',
                child: Text('Apagar lugares de exemplo'),
              ),
              const PopupMenuItem(
                value: 'restaurar',
                child: Text('Trazer os exemplos de volta'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Adicionar lugar'),
      ),
      body: Center(
        // Na web a janela e larga; uma lista esticada de ponta a ponta
        // fica ilegivel.
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _cityPicker(context),
              _filters(context, open: state.openCount, total: total),
              if (state.exampleCount > 0) _exampleNotice(context, theme),
              Expanded(
                child: places.isEmpty
                    ? _empty(context, total)
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 96),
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
    );
  }

  Widget _cityPicker(BuildContext context) {
    final cities = state.cities;
    if (cities.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          const Icon(Icons.location_on_outlined, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: state.cityId.isEmpty ? null : state.cityId,
                isExpanded: true,
                hint: const Text('Escolha a cidade'),
                items: [
                  for (final c in cities)
                    DropdownMenuItem(value: c.id, child: Text(c.label)),
                ],
                onChanged: (id) {
                  if (id != null) state.setCity(id);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(BuildContext context, {required int open, required int total}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _search,
            onChanged: state.setQuery,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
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
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              FilterChip(
                selected: state.onlyOpen,
                onSelected: state.setOnlyOpen,
                avatar: state.onlyOpen ? null : const Icon(Icons.bolt, size: 18),
                label: const Text('So abertos agora'),
              ),
              const Spacer(),
              Text(
                total == 0 ? '' : '$open de $total abertos',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _exampleNotice(BuildContext context, ThemeData theme) {
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline,
              size: 18, color: theme.colorScheme.onTertiaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Os lugares marcados EXEMPLO sao inventados, para o app ter o '
              'que mostrar. Cadastre os de verdade no botao "Adicionar lugar".',
              style: theme.textTheme.bodySmall,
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
        message: 'Cadastre o primeiro e ele aparece aqui com o horario.',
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
        message: 'Sao $total lugares cadastrados, mas nenhum esta aberto '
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
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                child: Icon(iconFor(place.kind),
                    color: theme.colorScheme.onSurfaceVariant),
              ),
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
                            style: theme.textTheme.titleMedium,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (place.isExample) ...[
                          const SizedBox(width: 8),
                          const ExampleChip(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      place.kind.label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: OpenBadge(status: status, now: now, compact: true),
                    ),
                    const SizedBox(height: 6),
                    RatingLine(summary: rating),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
