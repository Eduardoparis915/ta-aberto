import 'dart:convert';

import '../domain/city.dart';
import '../domain/place.dart';
import '../domain/review.dart';

/// A cópia de segurança de tudo que mora neste aparelho.
///
/// Os lugares cadastrados vivem no armazenamento do navegador. Limpar os
/// dados do site apaga tudo, e ninguém cadastra quarenta lugares de uma
/// cidade sem uma forma de levar isso embora.
class Backup {
  static const String marca = 'ta-aberto';
  static const int versaoAtual = 1;

  final List<City> cidades;
  final List<Place> lugares;
  final List<Review> avaliacoes;
  final Set<String> favoritos;
  final DateTime quando;

  const Backup({
    required this.cidades,
    required this.lugares,
    required this.avaliacoes,
    required this.favoritos,
    required this.quando,
  });

  bool get vazio =>
      cidades.isEmpty && lugares.isEmpty && avaliacoes.isEmpty && favoritos.isEmpty;

  Map<String, dynamic> toJson() => {
        'app': marca,
        'versao': versaoAtual,
        'quando': quando.toIso8601String(),
        'cidades': cidades.map((c) => c.toJson()).toList(),
        'lugares': lugares.map((p) => p.toJson()).toList(),
        'avaliacoes': avaliacoes.map((r) => r.toJson()).toList(),
        'favoritos': favoritos.toList(),
      };

  String toText() => const JsonEncoder.withIndent('  ').convert(toJson());
}

/// O que deu errado ao ler uma cópia, em português e sem jargão.
class BackupInvalido implements Exception {
  final String motivo;
  const BackupInvalido(this.motivo);
  @override
  String toString() => motivo;
}

/// Lê uma cópia colada pela pessoa.
///
/// Recusa o que não reconhece em vez de importar meia coisa: uma restauração
/// pela metade é pior que uma recusada, porque ninguém percebe o que faltou.
Backup lerBackup(String texto) {
  final limpo = texto.trim();
  if (limpo.isEmpty) {
    throw const BackupInvalido('Cole o texto da cópia de segurança.');
  }

  final Object? bruto;
  try {
    bruto = jsonDecode(limpo);
  } on FormatException {
    throw const BackupInvalido(
        'Esse texto não é uma cópia do Tá Aberto? — copie o conteúdo inteiro.');
  }

  if (bruto is! Map) {
    throw const BackupInvalido('O conteúdo não tem o formato de uma cópia.');
  }
  if (bruto['app'] != Backup.marca) {
    throw const BackupInvalido('Essa cópia é de outro aplicativo.');
  }
  final versao = bruto['versao'];
  if (versao is! int || versao > Backup.versaoAtual) {
    throw const BackupInvalido(
        'Essa cópia foi feita por uma versão mais nova do app.');
  }

  List<T> ler<T>(String chave, T? Function(Map<String, dynamic>) de) {
    final lista = bruto is Map ? bruto[chave] : null;
    if (lista is! List) return const [];
    return lista
        .whereType<Map>()
        .map((m) => de(Map<String, dynamic>.from(m)))
        .whereType<T>()
        .toList();
  }

  final favoritos = <String>{};
  final brutoFav = bruto['favoritos'];
  if (brutoFav is List) favoritos.addAll(brutoFav.whereType<String>());

  final quando = DateTime.tryParse(bruto['quando'] as String? ?? '');

  return Backup(
    cidades: ler('cidades', City.fromJson),
    lugares: ler('lugares', Place.fromJson),
    avaliacoes: ler('avaliacoes', Review.fromJson),
    favoritos: favoritos,
    quando: quando ?? DateTime.fromMillisecondsSinceEpoch(0),
  );
}
