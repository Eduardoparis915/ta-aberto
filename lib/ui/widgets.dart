import 'package:flutter/material.dart';

import '../domain/opening_hours.dart';
import '../domain/place.dart';
import '../domain/review.dart';
import 'format.dart';
import 'theme.dart';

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

/// O circulo colorido com o icone do tipo.
class PlaceAvatar extends StatelessWidget {
  final PlaceKind kind;
  final double size;

  const PlaceAvatar({super.key, required this.kind, this.size = 42});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: KindColors.surface(kind, brightness),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
        iconFor(kind),
        size: size * 0.5,
        color: KindColors.foreground(kind, brightness),
      ),
    );
  }
}

/// Aberto, fechado ou sem horário.
///
/// A cor nunca vai sozinha: quem não distingue verde de vermelho lê a
/// palavra, e o ícone reforça de novo.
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
    final brightness = Theme.of(context).brightness;
    final tone = toneFor(status, now);
    final colors = StatusColors.forTone(tone, brightness);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 12,
        vertical: compact ? 5 : 8,
      ),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _iconeDoTom(tone),
            size: compact ? 13 : 16,
            color: colors.foreground,
          ),
          SizedBox(width: compact ? 5 : 7),
          Flexible(
            child: Text(
              statusLine(status, now),
              style: TextStyle(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
                fontSize: compact ? 12.5 : 14,
                height: 1.1,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

IconData _iconeDoTom(StatusTone tone) {
  switch (tone) {
    case StatusTone.aberto:
      return Icons.check_circle;
    case StatusTone.fechandoEmBreve:
      return Icons.hourglass_bottom;
    case StatusTone.abrindoEmBreve:
      return Icons.update;
    case StatusTone.fechado:
      return Icons.schedule;
    case StatusTone.desconhecido:
      return Icons.help_outline;
  }
}

/// A marca dos lugares que vieram de demonstração.
class ExampleChip extends StatelessWidget {
  const ExampleChip({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        'EXEMPLO',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.4,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// As estrelas de uma nota já existente.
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
            ? Icons.star_rounded
            : (filled >= 0.25 ? Icons.star_half_rounded : Icons.star_outline_rounded);
        return Icon(icon, size: size, color: amber);
      }),
    );
  }
}

/// Tipo e nota numa linha so, para o cartão não gastar três.
class KindAndRating extends StatelessWidget {
  final PlaceKind kind;
  final RatingSummary summary;

  const KindAndRating({super.key, required this.kind, required this.summary});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontSize: 12.5,
    );

    // A linha precisa ceder quando o nome do tipo e a contagem não cabem;
    // sem isto ela estoura para a direita num cartão estreito.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(kind.label,
              style: muted, overflow: TextOverflow.ellipsis, softWrap: false),
        ),
        Text('  ·  ', style: muted),
        if (!summary.hasRatings)
          Flexible(
            child: Text('sem avaliações',
                style: muted, overflow: TextOverflow.ellipsis, softWrap: false),
          )
        else ...[
          const Icon(Icons.star_rounded, size: 14, color: Color(0xFFE2A208)),
          const SizedBox(width: 2),
          Flexible(
            child: Text(
              '${summary.average.toStringAsFixed(1)} (${summary.count})',
              style: muted?.copyWith(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
              softWrap: false,
            ),
          ),
        ],
      ],
    );
  }
}

/// Uma tela sem conteúdo, dizendo o que fazer em vez de ficar em branco.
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
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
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

/// A largura máxima do conteúdo em qualquer página do site.
const double larguraMaximaDoSite = 1320;

/// Onde uma página interna passa a usar duas colunas.
const double bpDuasColunasPagina = 920;

/// A barra do topo das páginas internas.
///
/// Repete o nome do site e o botão de voltar. Sem ela, abrir um lugar tirava
/// a pessoa do site: a página chegava sem cabeçalho, com dois ícones soltos
/// num canto e nada dizendo onde ela estava.
class BarraDoSite extends StatelessWidget implements PreferredSizeWidget {
  final String titulo;
  final List<Widget> acoes;
  final double largura;

  const BarraDoSite({
    super.key,
    required this.titulo,
    required this.largura,
    this.acoes = const [],
  });

  @override
  Size get preferredSize => const Size.fromHeight(60);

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
            width: largura < larguraMaximaDoSite ? largura : larguraMaximaDoSite,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 8, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Voltar',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back),
                  ),
                  const SizedBox(width: 2),
                  // Teto, e não Flexible: com flex o título divide o espaço
                  // livre com o Spacer e as ações param no meio da barra.
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Text(
                      titulo,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const Spacer(),
                  ...acoes,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
