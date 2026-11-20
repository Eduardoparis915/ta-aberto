import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/local_store.dart';
import '../domain/place.dart';
import '../domain/review.dart';
import 'format.dart';
import 'place_form_page.dart';
import 'widgets.dart';

const List<int> _week = [
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
  DateTime.saturday,
  DateTime.sunday,
];

class PlaceDetailPage extends StatefulWidget {
  final AppState state;
  final String placeId;

  const PlaceDetailPage({
    super.key,
    required this.state,
    required this.placeId,
  });

  @override
  State<PlaceDetailPage> createState() => _PlaceDetailPageState();
}

class _PlaceDetailPageState extends State<PlaceDetailPage> {
  AppState get state => widget.state;

  Future<void> _edit(Place place) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PlaceFormPage(state: state, existing: place),
      ),
    );
    if (saved == true && mounted) state.refreshNow();
  }

  Future<void> _delete(Place place) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Apagar ${place.name}?'),
        content: const Text(
          'O lugar sai da lista e as avaliacoes dele somem junto. '
          'Isso nao tem como desfazer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await state.removePlace(place.id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _review(Place place) async {
    final result = await showDialog<_ReviewDraft>(
      context: context,
      builder: (_) => _ReviewDialog(placeName: place.name),
    );
    if (result == null) return;
    await state.addReview(Review(
      id: IdGenerator.next('av'),
      placeId: place.id,
      stars: result.stars,
      comment: result.comment,
      createdAt: DateTime.now(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final place = state.places.byId(widget.placeId);
        if (place == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(
              icon: Icons.not_interested,
              title: 'Lugar nao encontrado',
              message: 'Ele pode ter sido apagado.',
            ),
          );
        }
        return _build(context, place);
      },
    );
  }

  Widget _build(BuildContext context, Place place) {
    final theme = Theme.of(context);
    final now = state.now;
    final status = place.statusAt(now);
    final reviews = state.reviews.forPlace(place.id);
    final summary = RatingSummary.of(reviews);

    return Scaffold(
      appBar: AppBar(
        title: Text(place.name, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Editar',
            onPressed: () => _edit(place),
            icon: const Icon(Icons.edit_outlined),
          ),
          IconButton(
            tooltip: 'Apagar',
            onPressed: () => _delete(place),
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(iconFor(place.kind), size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(place.kind.label,
                            style: theme.textTheme.titleMedium),
                        if (place.isExample) ...[
                          const SizedBox(height: 4),
                          const ExampleChip(),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: OpenBadge(status: status, now: now),
              ),
              if (place.isExample) ...[
                const SizedBox(height: 12),
                Text(
                  'Este lugar e inventado — serve so para o app ter o que '
                  'mostrar. Use "Editar" para trocar pelos dados de um lugar '
                  'de verdade.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              if (place.address.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.place_outlined),
                  title: Text(place.address),
                ),
              if (place.phone != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.phone_outlined),
                  title: Text(place.phone!),
                ),
              const SizedBox(height: 12),
              Text('Horarios', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              _hoursTable(context, place, now),
              const SizedBox(height: 28),
              Row(
                children: [
                  Text('Avaliacoes', style: theme.textTheme.titleMedium),
                  const Spacer(),
                  FilledButton.tonalIcon(
                    onPressed: () => _review(place),
                    icon: const Icon(Icons.star_outline, size: 18),
                    label: const Text('Avaliar'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!summary.hasRatings)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Ainda sem avaliacoes. O app nao traz nota de fabrica — '
                    'a primeira nota deste lugar vai ser a sua.',
                    style: theme.textTheme.bodyMedium,
                  ),
                )
              else ...[
                Row(
                  children: [
                    Text(
                      summary.average.toStringAsFixed(1),
                      style: theme.textTheme.headlineMedium,
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Stars(value: summary.average, size: 18),
                        Text(
                          '${summary.count} '
                          '${summary.count == 1 ? "avaliacao" : "avaliacoes"}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (final r in reviews) _reviewTile(context, r),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _hoursTable(BuildContext context, Place place, DateTime now) {
    final theme = Theme.of(context);
    if (place.hours.isUnknown) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Text(
          'Nenhum horario cadastrado. Sem isso o app nao consegue dizer se '
          'esta aberto.',
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          for (final weekday in _week)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: weekday == now.weekday
                    ? theme.colorScheme.primaryContainer.withValues(alpha: 0.35)
                    : null,
                border: weekday == _week.last
                    ? null
                    : Border(
                        bottom: BorderSide(
                            color: theme.colorScheme.outlineVariant),
                      ),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 108,
                    child: Text(
                      weekdayLong(weekday),
                      style: TextStyle(
                        fontWeight: weekday == now.weekday
                            ? FontWeight.w700
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      dayLabel(place.hours.shiftsOn(weekday)),
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: place.hours.shiftsOn(weekday).isEmpty
                            ? theme.colorScheme.onSurfaceVariant
                            : null,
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

  Widget _reviewTile(BuildContext context, Review review) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Stars(value: review.stars.toDouble(), size: 15),
                const SizedBox(width: 8),
                Text(
                  '${review.createdAt.day.toString().padLeft(2, '0')}/'
                  '${review.createdAt.month.toString().padLeft(2, '0')}/'
                  '${review.createdAt.year}',
                  style: theme.textTheme.bodySmall,
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Apagar avaliacao',
                  iconSize: 18,
                  visualDensity: VisualDensity.compact,
                  onPressed: () => state.removeReview(review.id),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            if (review.comment.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(review.comment),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReviewDraft {
  final int stars;
  final String comment;
  const _ReviewDraft(this.stars, this.comment);
}

class _ReviewDialog extends StatefulWidget {
  final String placeName;

  const _ReviewDialog({required this.placeName});

  @override
  State<_ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<_ReviewDialog> {
  int _stars = 0;
  final TextEditingController _comment = TextEditingController();

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Avaliar ${widget.placeName}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(Review.maxStars, (i) {
              final value = i + 1;
              return IconButton(
                onPressed: () => setState(() => _stars = value),
                icon: Icon(
                  value <= _stars ? Icons.star : Icons.star_border,
                  size: 32,
                  color: const Color(0xFFE2A208),
                ),
              );
            }),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _comment,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Comentario (opcional)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          // Sem estrela nao ha nota: o botao fica desligado em vez de
          // gravar um zero que nenhuma media sabe interpretar.
          onPressed: _stars == 0
              ? null
              : () => Navigator.pop(
                  context, _ReviewDraft(_stars, _comment.text.trim())),
          child: const Text('Salvar'),
        ),
      ],
    );
  }
}
