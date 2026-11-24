import 'package:flutter/material.dart';

import '../app_state.dart';
import '../data/local_store.dart';
import '../domain/place.dart';
import 'acoes.dart';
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
          'O lugar sai da lista e as avaliações dele somem junto. '
          'Isso não tem como desfazer.',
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

    // Guarda o que vai sumir, para o "desfazer" ter o que devolver.
    final avaliacoes = state.reviews.forPlace(place.id);
    final eraFavorito = state.favoritos.contains(place.id);

    await state.removePlace(place.id);
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      content: Text('${place.name} apagado.'),
      duration: const Duration(seconds: 6),
      action: SnackBarAction(
        label: 'Desfazer',
        onPressed: () async {
          await state.savePlace(place);
          for (final r in avaliacoes) {
            await state.addReview(r);
          }
          if (eraFavorito) await state.alternarFavorito(place.id);
        },
      ),
    ));
  }

  /// Uma ação que não acontece precisa dizer isso: num navegador sem app de
  /// telefone, o `tel:` simplesmente não vai a lugar nenhum.
  Future<void> _ligar(Place place) async {
    final ok = await Acoes.ligar(place.phone!);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Não consegui abrir o telefone. ${place.phone}'),
      ));
    }
  }

  Future<void> _mapa(Place place) async {
    final ok = await Acoes.verNoMapa(place, state.places.cityById(place.cityId));
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não consegui abrir o mapa.')),
      );
    }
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
      builder: (context, _) => LayoutBuilder(
        builder: (context, limites) {
          final place = state.places.byId(widget.placeId);
          if (place == null) {
            return Scaffold(
              appBar: BarraDoSite(
                  titulo: 'Tá Aberto?', largura: limites.maxWidth),
              body: const EmptyState(
                icon: Icons.not_interested,
                title: 'Lugar não encontrado',
                message: 'Ele pode ter sido apagado.',
              ),
            );
          }
          return _build(context, place, limites.maxWidth);
        },
      ),
    );
  }

  Widget _build(BuildContext context, Place place, double largura) {
    final now = state.now;
    final reviews = state.reviews.forPlace(place.id);
    final summary = RatingSummary.of(reviews);
    final duasColunas = largura >= bpDuasColunasPagina;

    final identidade = _identidade(context, place, now);
    final horarios = _blocoHorarios(context, place, now);
    final avaliacoes = _blocoAvaliacoes(context, place, reviews, summary);

    return Scaffold(
      appBar: BarraDoSite(
        titulo: 'Tá Aberto?',
        largura: largura,
        acoes: [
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
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: larguraMaximaDoSite),
          child: duasColunas
              // Numa tela larga os horários sobem para o lado da identidade,
              // em vez de empurrarem as avaliações para fora da vista.
              ? SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 400, child: identidade),
                      const SizedBox(width: 32),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            horarios,
                            const SizedBox(height: 32),
                            avaliacoes,
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  children: [
                    identidade,
                    const SizedBox(height: 26),
                    horarios,
                    const SizedBox(height: 30),
                    avaliacoes,
                  ],
                ),
        ),
      ),
    );
  }

  Widget _identidade(BuildContext context, Place place, DateTime now) {
    final theme = Theme.of(context);
    final status = place.statusAt(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            PlaceAvatar(kind: place.kind, size: 54),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    place.name,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700, height: 1.15),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(place.kind.label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          )),
                      if (place.isExample) ...[
                        const SizedBox(width: 8),
                        const ExampleChip(),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Align(
          alignment: Alignment.centerLeft,
          child: OpenBadge(status: status, now: now),
        ),
        if (place.isExample) ...[
          const SizedBox(height: 12),
          Text(
            'Este lugar é inventado — serve só para o app ter o que mostrar. '
            'Use "Editar" para trocar pelos dados de um lugar de verdade.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
        if (place.phone != null || place.address.isNotEmpty) ...[
          const SizedBox(height: 20),
          Row(
            spacing: 10,
            children: [
              if (place.phone != null)
                BotaoAcao(
                  icone: Icons.phone_outlined,
                  rotulo: 'Ligar',
                  aoTocar: () => _ligar(place),
                ),
              BotaoAcao(
                icone: Icons.map_outlined,
                rotulo: 'Ver no mapa',
                aoTocar: () => _mapa(place),
              ),
            ],
          ),
        ],
        const SizedBox(height: 16),
        if (place.address.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.place_outlined,
                    size: 17, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Expanded(
                  child:
                      Text(place.address, style: theme.textTheme.bodyMedium),
                ),
              ],
            ),
          ),
        if (place.phone != null)
          Row(
            children: [
              Icon(Icons.phone_outlined,
                  size: 17, color: theme.colorScheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(place.phone!, style: theme.textTheme.bodyMedium),
            ],
          ),
      ],
    );
  }

  Widget _blocoHorarios(BuildContext context, Place place, DateTime now) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('Horários',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        _hoursTable(context, place, now),
      ],
    );
  }

  Widget _blocoAvaliacoes(BuildContext context, Place place,
      List<Review> reviews, RatingSummary summary) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Text('Avaliações',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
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
              'Ainda sem avaliações. O app não traz nota de fábrica — '
              'a primeira nota deste lugar vai ser a sua.',
              style: theme.textTheme.bodyMedium,
            ),
          )
        else ...[
          Row(
            children: [
              Text(summary.average.toStringAsFixed(1),
                  style: theme.textTheme.headlineMedium),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stars(value: summary.average, size: 18),
                  Text(
                    '${summary.count} '
                    '${summary.count == 1 ? "avaliação" : "avaliações"}',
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
          'Nenhum horário cadastrado. Sem isso o app não consegue dizer se '
          'está aberto.',
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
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
                  tooltip: 'Apagar avaliação',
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
              labelText: 'Comentário (opcional)',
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
