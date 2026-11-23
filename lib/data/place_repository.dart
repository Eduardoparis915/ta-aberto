import '../domain/city.dart';
import '../domain/place.dart';
import '../domain/review.dart';
import 'backup.dart';
import 'local_store.dart';
import 'seed_data.dart';

/// Junta os lugares de exemplo com os que a pessoa cadastrou.
///
/// Regras: um lugar gravado no aparelho **substitui** o exemplo de mesmo id,
/// e um exemplo apagado entra numa lista de ocultos — o arquivo de exemplos
/// vem junto com o app e nao da para apagar linha dele.
class PlaceRepository {
  static const String _keyPlaces = 'lugares_v1';
  static const String _keyHidden = 'ocultos_v1';
  static const String _keyCities = 'cidades_v1';
  static const String _keyFavorites = 'favoritos_v1';

  final SeedData _seed;
  final LocalStore _store;

  PlaceRepository({required SeedData seed, required LocalStore store})
      : _seed = seed,
        _store = store;

  List<City> _minhasCidades() => _store
      .readObjects(_keyCities)
      .map(City.fromJson)
      .whereType<City>()
      .toList();

  /// As três que vêm com o app mais as que a pessoa cadastrou.
  ///
  /// Uma lista fixa de cidades é um teto escondido: quem mora fora das três
  /// não tem o que fazer com o app.
  List<City> cities() {
    final todas = <String, City>{for (final c in _seed.cities) c.id: c};
    for (final c in _minhasCidades()) {
      todas[c.id] = c;
    }
    final lista = todas.values.toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return List.unmodifiable(lista);
  }

  City? cityById(String id) {
    for (final c in cities()) {
      if (c.id == id) return c;
    }
    return null;
  }

  Future<void> saveCity(City cidade) async {
    final minhas = _minhasCidades()..removeWhere((c) => c.id == cidade.id);
    minhas.add(cidade);
    await _store.writeObjects(_keyCities, minhas.map((c) => c.toJson()).toList());
  }

  /// Quantos lugares ainda apontam para esta cidade.
  ///
  /// Apagar uma cidade com lugares dentro deixaria cada um deles órfão,
  /// invisível em qualquer lista e impossível de corrigir pela tela.
  int placeCountIn(String cityId) => all().where((p) => p.cityId == cityId).length;

  Future<bool> removeCity(String cityId) async {
    if (placeCountIn(cityId) > 0) return false;
    if (_seed.cities.any((c) => c.id == cityId)) return false;
    final minhas = _minhasCidades()..removeWhere((c) => c.id == cityId);
    await _store.writeObjects(_keyCities, minhas.map((c) => c.toJson()).toList());
    return true;
  }

  Set<String> favorites() => _store.readStrings(_keyFavorites).toSet();

  bool isFavorite(String placeId) => favorites().contains(placeId);

  Future<void> toggleFavorite(String placeId) async {
    final favoritos = favorites();
    if (!favoritos.remove(placeId)) favoritos.add(placeId);
    await _store.writeStrings(_keyFavorites, favoritos.toList());
  }

  List<Place> _mine() => _store
      .readObjects(_keyPlaces)
      .map(Place.fromJson)
      .whereType<Place>()
      .toList();

  Set<String> _hidden() => _store.readStrings(_keyHidden).toSet();

  List<Place> all() {
    final mine = _mine();
    final mineIds = mine.map((p) => p.id).toSet();
    final hidden = _hidden();

    final out = <Place>[];
    for (final place in _seed.places) {
      if (hidden.contains(place.id)) continue;
      if (mineIds.contains(place.id)) continue;
      out.add(place);
    }
    out.addAll(mine);
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return out;
  }

  List<Place> inCity(String cityId) =>
      all().where((p) => p.cityId == cityId).toList();

  Place? byId(String id) {
    for (final p in all()) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> save(Place place) async {
    final mine = _mine()..removeWhere((p) => p.id == place.id);
    mine.add(place);
    await _store.writeObjects(_keyPlaces, mine.map((p) => p.toJson()).toList());

    // Salvar por cima de um exemplo apagado o traz de volta.
    final hidden = _hidden();
    if (hidden.remove(place.id)) {
      await _store.writeStrings(_keyHidden, hidden.toList());
    }
  }

  Future<void> remove(String placeId) async {
    // Um favorito apontando para um lugar que não existe mais nunca mais
    // sairia da lista por conta própria.
    final favoritos = favorites();
    if (favoritos.remove(placeId)) {
      await _store.writeStrings(_keyFavorites, favoritos.toList());
    }
    final mine = _mine();
    final had = mine.any((p) => p.id == placeId);
    if (had) {
      mine.removeWhere((p) => p.id == placeId);
      await _store.writeObjects(
          _keyPlaces, mine.map((p) => p.toJson()).toList());
    }
    if (_seed.places.any((p) => p.id == placeId)) {
      final hidden = _hidden()..add(placeId);
      await _store.writeStrings(_keyHidden, hidden.toList());
    }
  }

  /// Esconde de uma vez todos os lugares de demonstracao.
  ///
  /// E o passo final de quem ja cadastrou os reais: deixar os inventados
  /// misturados com os de verdade e pior do que nao ter nenhum.
  Future<void> removeAllExamples() async {
    final hidden = _hidden();
    for (final place in _seed.places) {
      hidden.add(place.id);
    }
    await _store.writeStrings(_keyHidden, hidden.toList());
  }

  Future<void> restoreExamples() async {
    await _store.writeStrings(_keyHidden, const []);
  }

  /// Tudo que foi cadastrado neste aparelho — sem os exemplos, que já vêm
  /// com o app e voltariam duplicados na restauração.
  Backup montarBackup(List<Review> avaliacoes) => Backup(
        cidades: _minhasCidades(),
        lugares: _mine(),
        avaliacoes: avaliacoes,
        favoritos: favorites(),
        quando: DateTime.now(),
      );

  /// Junta uma cópia ao que já existe, sem apagar nada.
  ///
  /// Mesclar, e não substituir: quem restaura num aparelho que já tem
  /// lugares não espera perdê-los. Ids iguais são o mesmo registro, e a
  /// versão da cópia vence.
  Future<({int lugares, int cidades})> restaurar(Backup copia) async {
    final cidades = {for (final c in _minhasCidades()) c.id: c};
    for (final c in copia.cidades) {
      cidades[c.id] = c;
    }
    await _store.writeObjects(
        _keyCities, cidades.values.map((c) => c.toJson()).toList());

    final lugares = {for (final p in _mine()) p.id: p};
    for (final p in copia.lugares) {
      lugares[p.id] = p;
    }
    await _store.writeObjects(
        _keyPlaces, lugares.values.map((p) => p.toJson()).toList());

    final favoritos = favorites()..addAll(copia.favoritos);
    await _store.writeStrings(_keyFavorites, favoritos.toList());

    return (lugares: copia.lugares.length, cidades: copia.cidades.length);
  }
}
