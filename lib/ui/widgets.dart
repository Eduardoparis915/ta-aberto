import 'package:flutter/material.dart';

import '../domain/opening_hours.dart';
import '../domain/place.dart';
import '../domain/review.dart';
import 'format.dart';

IconData iconFor(PlaceKind kind) {
  switch (kind) {
    case PlaceKind.restaurante:
      return Icons.restaurant;
    case PlaceKind.pizzaria:
      return Icons.local_pizza;
    case PlaceKind.lanchonete:
      return Icons.lunch_dining;
    case PlaceKind.bar:
      return Icons.sports_bar;
    case PlaceKind.cafe:
      return Icons.local_cafe;
    case PlaceKind.padaria:
      return Icons.bakery_dining;
    case PlaceKind.sorveteria:
      return Icons.icecream;
    case PlaceKind.mercado:
      return Icons.shopping_cart;
    case PlaceKind.farmacia:
      return Icons.local_pharmacy;
    case PlaceKind.outro:
      return Icons.place;
  }
}

/// Aberto, fechado ou sem horario.
///
/// A cor nunca vai sozinha: quem nao distingue verde de vermelho le a
/// palavra, e o ponto colorido e so reforco.
class OpenBadge extends StatelessWidget {
  final OpenStatus status;
  final DateTime now;
  final bool compact;

  const OpenBadge({
    super.key,
    required this.status,
    required this.now,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unknown = status.changesAt == null && !status.isOpen;

    final Color fg;
    final Color bg;
    if (unknown) {
      fg = scheme.onSurfaceVariant;
      bg = scheme.surfaceContainerHighest;
    } else if (status.isOpen) {
      fg = const Color(0xFF0B5B36);
      bg = const Color(0xFFD7F2E3);
    } else {
      fg = const Color(0xFF7A1F2B);
      bg = const Color(0xFFFBE0E4);
    }

    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10, vertical: compact ? 4 : 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            unknown
                ? Icons.help_outline
                : (status.isOpen ? Icons.check_circle : Icons.cancel),
            size: compact ? 14 : 16,
            color: fg,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              statusLine(status, now),
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w600,
                fontSize: compact ? 12 : 13,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// A marca dos lugares que vieram de demonstracao.
class ExampleChip extends StatelessWidget {
  const ExampleChip({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        'EXEMPLO',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: scheme.onTertiaryContainer,
        ),
      ),
    );
  }
}

/// As estrelas de uma nota ja existente.
class Stars extends StatelessWidget {
  final double value;
  final double size;

  const Stars({super.key, required this.value, this.size = 16});

  @override
  Widget build(BuildContext context) {
    const amber = Color(0xFFE2A208);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(Review.maxStars, (i) {
        final filled = value - i;
        final icon = filled >= 0.75
            ? Icons.star
            : (filled >= 0.25 ? Icons.star_half : Icons.star_border);
        return Icon(icon, size: size, color: amber);
      }),
    );
  }
}

/// A nota do lugar, ou o convite para ser a primeira.
class RatingLine extends StatelessWidget {
  final RatingSummary summary;

  const RatingLine({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    if (!summary.hasRatings) {
      return Text('Ainda sem avaliacoes', style: style);
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stars(value: summary.average, size: 14),
        const SizedBox(width: 6),
        Text(
          '${summary.average.toStringAsFixed(1)} '
          '(${summary.count} ${summary.count == 1 ? "avaliacao" : "avaliacoes"})',
          style: style,
        ),
      ],
    );
  }
}

/// Uma tela sem conteudo, dizendo o que fazer em vez de ficar em branco.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: scheme.outline),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
