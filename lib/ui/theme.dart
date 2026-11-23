import 'package:flutter/material.dart';

import '../domain/place.dart';
import 'format.dart';

/// As cores e o tema do app, num lugar so.
///
/// O Material 3 tinta todas as superficies com a cor semente. Com um verde,
/// a tela inteira fica esverdeada e o cartao some no fundo. Aqui o fundo e
/// neutro de proposito e a cor fica reservada para o que precisa ser visto:
/// o estado de aberto e o tipo do lugar.
abstract final class AppTheme {
  static const Color seed = Color(0xFF15803D);

  static const Color _lightSurface = Color(0xFFF5F6F8);
  static const Color _lightCard = Color(0xFFFFFFFF);
  static const Color _darkSurface = Color(0xFF121416);
  static const Color _darkCard = Color(0xFF1C1F22);

  static ThemeData light() => _build(Brightness.light);
  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ).copyWith(
      surface: dark ? _darkSurface : _lightSurface,
      surfaceContainerLowest: dark ? _darkCard : _lightCard,
    );

    final outline = dark ? const Color(0xFF2E3338) : const Color(0xFFE3E6EA);

    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      fontFamily: 'Roboto',
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: dark ? _darkCard : _lightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: outline),
        ),
      ),
      dividerTheme: DividerThemeData(color: outline, space: 1, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? _darkCard : _lightCard,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      chipTheme: ChipThemeData(
        labelStyle: const TextStyle(fontFamily: 'Roboto'),
        backgroundColor: scheme.surfaceContainerHighest,
        selectedColor: scheme.primary,
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        minLeadingWidth: 0,
        horizontalTitleGap: 12,
      ),
    );
  }
}

/// A cor de cada tipo de lugar.
///
/// Serve para bater o olho e achar a padaria no meio de quinze linhas, sem
/// ler nome nenhum. Nao carrega informacao sozinha: o tipo tambem esta
/// escrito e o icone tambem muda.
abstract final class KindColors {
  static const Map<PlaceKind, Color> _base = {
    PlaceKind.restaurante: Color(0xFFEA580C),
    PlaceKind.pizzaria: Color(0xFFDC2626),
    PlaceKind.lanchonete: Color(0xFFD97706),
    PlaceKind.bar: Color(0xFF7C3AED),
    PlaceKind.cafe: Color(0xFF92400E),
    PlaceKind.padaria: Color(0xFFB45309),
    PlaceKind.sorveteria: Color(0xFFDB2777),
    PlaceKind.mercado: Color(0xFF2563EB),
    PlaceKind.farmacia: Color(0xFF0D9488),
    PlaceKind.outro: Color(0xFF64748B),
  };

  static Color of(PlaceKind kind) => _base[kind] ?? _base[PlaceKind.outro]!;

  /// O fundo do circulo do icone.
  static Color surface(PlaceKind kind, Brightness brightness) =>
      of(kind).withValues(alpha: brightness == Brightness.dark ? 0.22 : 0.12);

  /// A cor do proprio icone, legivel sobre [surface].
  static Color foreground(PlaceKind kind, Brightness brightness) {
    final base = of(kind);
    if (brightness != Brightness.dark) return base;
    // No escuro a mesma cor fica abafada contra o fundo translucido.
    return Color.lerp(base, Colors.white, 0.45)!;
  }
}

/// As duas cores do selo de aberto/fechado, por tema.
///
/// Ficavam fixas e claras, o que no tema escuro punha um retangulo branco no
/// meio de um cartao preto.
class StatusColors {
  final Color background;
  final Color foreground;

  const StatusColors(this.background, this.foreground);

  static StatusColors open(Brightness b) => b == Brightness.dark
      ? const StatusColors(Color(0xFF123524), Color(0xFF6EE7A8))
      : const StatusColors(Color(0xFFDCFCE7), Color(0xFF15803D));

  static StatusColors closed(Brightness b) => b == Brightness.dark
      ? const StatusColors(Color(0xFF3A1D22), Color(0xFFFCA5A5))
      : const StatusColors(Color(0xFFFDE8E8), Color(0xFFB42318));

  static StatusColors unknown(Brightness b) => b == Brightness.dark
      ? const StatusColors(Color(0xFF26292D), Color(0xFF9BA3AB))
      : const StatusColors(Color(0xFFEDEFF2), Color(0xFF5B6470));

  /// Está aberto, mas acaba logo. Âmbar: nem o verde de "pode ir com calma",
  /// nem o vermelho de "não adianta".
  static StatusColors closingSoon(Brightness b) => b == Brightness.dark
      ? const StatusColors(Color(0xFF3B2E10), Color(0xFFFBBF24))
      : const StatusColors(Color(0xFFFEF3C7), Color(0xFF92400E));

  /// Fechado, mas abre já.
  static StatusColors openingSoon(Brightness b) => b == Brightness.dark
      ? const StatusColors(Color(0xFF16243D), Color(0xFF93C5FD))
      : const StatusColors(Color(0xFFDBEAFE), Color(0xFF1D4ED8));

  static StatusColors forTone(StatusTone tone, Brightness b) {
    switch (tone) {
      case StatusTone.aberto:
        return open(b);
      case StatusTone.fechandoEmBreve:
        return closingSoon(b);
      case StatusTone.abrindoEmBreve:
        return openingSoon(b);
      case StatusTone.fechado:
        return closed(b);
      case StatusTone.desconhecido:
        return unknown(b);
    }
  }
}
