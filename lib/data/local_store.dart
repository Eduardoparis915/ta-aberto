import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Acesso ao armazenamento do aparelho.
///
/// Toda leitura e gravacao esta dentro de um try/catch e devolve um valor
/// vazio no erro, nunca uma excecao. Este codigo le o que **uma versao
/// anterior do app** gravou e roda em navegador com dados de site bloqueados,
/// entao uma falha aqui tem que degradar — se estourar, o app nao abre e a
/// pessoa fica sem acesso nem aos lugares de exemplo.
class LocalStore {
  final SharedPreferences _prefs;

  LocalStore(this._prefs);

  static Future<LocalStore> open() async =>
      LocalStore(await SharedPreferences.getInstance());

  List<Map<String, dynamic>> readObjects(String key) {
    try {
      final raw = _prefs.getString(key);
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<bool> writeObjects(String key, List<Map<String, dynamic>> values) async {
    try {
      return await _prefs.setString(key, jsonEncode(values));
    } catch (_) {
      return false;
    }
  }

  List<String> readStrings(String key) {
    try {
      return _prefs.getStringList(key) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<bool> writeStrings(String key, List<String> values) async {
    try {
      return await _prefs.setStringList(key, values);
    } catch (_) {
      return false;
    }
  }

  String? readString(String key) {
    try {
      return _prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  Future<bool> writeString(String key, String value) async {
    try {
      return await _prefs.setString(key, value);
    } catch (_) {
      return false;
    }
  }
}

/// Ids curtos e unicos o bastante para registros criados neste aparelho.
class IdGenerator {
  static int _counter = 0;

  static String next(String prefix) {
    _counter++;
    final stamp = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return '$prefix-$stamp-$_counter';
  }
}
