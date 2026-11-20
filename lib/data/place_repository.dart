import '../domain/city.dart';
import '../domain/place.dart';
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

  final SeedData _seed;
  final LocalStore _store;

  PlaceRepository({required SeedData seed, required LocalStore store})
      : _seed = seed,
        _store = store;

  List<City> cities() => List.unmodifiable(_seed.cities);

  City? cityById(String id) {
    for (final c in _seed.cities) {
      if (c.id == id) return c;
    }
    return null;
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
}
