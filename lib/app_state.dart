import 'package:flutter/foundation.dart';

import 'data/backup.dart';
import 'data/local_store.dart';
import 'data/place_repository.dart';
import 'data/review_repository.dart';
import 'domain/city.dart';
import 'domain/place.dart';
import 'domain/review.dart';
import 'ui/format.dart';

/// O estado que as telas leem.
///
/// Guarda tambem o "agora" usado por toda a interface. Quem faz esse valor
/// avancar e o `ClockTicker`, montado junto com as telas — um lugar que
/// fechou as 18:00 nao pode continuar verde numa tela aberta desde as 17:50,
/// que e justo o momento em que a resposta importa. O relogio mora la, e nao
/// aqui, porque sem tela montada nao ha a quem avisar: um timer disparando
/// no vazio so gasta bateria.
class AppState extends ChangeNotifier {
  static const String _keyCity = 'cidade_v1';

  final PlaceRepository places;
  final ReviewRepository reviews;
  final LocalStore store;

  String _cityId;
  bool _onlyOpen = false;
  String _query = '';
  final Set<PlaceKind> _tipos = {};
  DateTime _now;

  AppState({
    required this.places,
    required this.reviews,
    required this.store,
    required String cityId,
    DateTime? now,
  })  : _cityId = cityId,
        _now = now ?? DateTime.now();

  DateTime get now => _now;
  String get cityId => _cityId;
  bool get onlyOpen => _onlyOpen;
  String get query => _query;

  List<City> get cities => places.cities();
  City? get city => places.cityById(_cityId);

  Set<PlaceKind> get tipos => Set.unmodifiable(_tipos);
  Set<String> get favoritos => places.favorites();

  /// Os tipos que existem na cidade escolhida, na ordem do enum.
  ///
  /// Oferecer "Sorveteria" numa cidade sem nenhuma é um filtro que só pode
  /// devolver lista vazia.
  List<PlaceKind> get tiposDisponiveis {
    final presentes = places.inCity(_cityId).map((p) => p.kind).toSet();
    return PlaceKind.values.where(presentes.contains).toList();
  }

  int get exampleCount =>
      places.inCity(_cityId).where((p) => p.isExample).length;

  /// Os lugares da cidade escolhida, filtrados e com os abertos no topo.
  List<Place> get visible {
    var list = places.inCity(_cityId);

    final q = deaccent(_query.trim());
    if (q.isNotEmpty) {
      list = list
          .where((p) =>
              deaccent(p.name).contains(q) ||
              deaccent(p.kind.label).contains(q) ||
              deaccent(p.address).contains(q))
          .toList();
    }

    if (_tipos.isNotEmpty) {
      list = list.where((p) => _tipos.contains(p.kind)).toList();
    }

    if (_onlyOpen) {
      list = list.where((p) => p.isOpenAt(_now)).toList();
    }
    list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return list;
  }

  /// A lista partida em dois: o que está aberto e o que não está.
  ///
  /// A tela mostra os dois grupos com um título cada, em vez de uma fila
  /// única ordenada. Quinze cartões iguais obrigam a ler o selo de cada um
  /// para responder a pergunta que dá nome ao app.
  ({List<Place> favoritos, List<Place> abertos, List<Place> fechados})
      get grouped {
    final marcados = places.favorites();
    final favs = <Place>[];
    final abertos = <Place>[];
    final fechados = <Place>[];
    for (final place in visible) {
      if (marcados.contains(place.id)) {
        favs.add(place);
      } else {
        (place.isOpenAt(_now) ? abertos : fechados).add(place);
      }
    }
    return (favoritos: favs, abertos: abertos, fechados: fechados);
  }

  int get openCount => places.inCity(_cityId).where((p) => p.isOpenAt(_now)).length;

  Map<String, RatingSummary> get ratings => reviews.summaries();

  Future<void> setCity(String id) async {
    if (id == _cityId) return;
    _cityId = id;
    notifyListeners();
    await store.writeString(_keyCity, id);
  }

  void setOnlyOpen(bool value) {
    _onlyOpen = value;
    notifyListeners();
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void alternarTipo(PlaceKind tipo) {
    if (!_tipos.remove(tipo)) _tipos.add(tipo);
    notifyListeners();
  }

  void limparTipos() {
    if (_tipos.isEmpty) return;
    _tipos.clear();
    notifyListeners();
  }

  Future<void> alternarFavorito(String placeId) async {
    await places.toggleFavorite(placeId);
    refreshNow();
  }

  Future<({int lugares, int cidades})> restaurarDe(Backup copia) async {
    final resumo = await places.restaurar(copia);
    await reviews.merge(copia.avaliacoes);
    refreshNow();
    return resumo;
  }

  Future<void> salvarCidade(City cidade) async {
    await places.saveCity(cidade);
    refreshNow();
  }

  /// Recalcula o "agora" na hora, sem esperar o proximo tique.
  void refreshNow() {
    _now = DateTime.now();
    notifyListeners();
  }

  Future<void> savePlace(Place place) async {
    await places.save(place);
    refreshNow();
  }

  Future<void> removePlace(String placeId) async {
    await places.remove(placeId);
    await reviews.removeForPlace(placeId);
    refreshNow();
  }

  Future<void> hideAllExamples() async {
    await places.removeAllExamples();
    refreshNow();
  }

  Future<void> addReview(Review review) async {
    await reviews.add(review);
    refreshNow();
  }

  Future<void> removeReview(String reviewId) async {
    await reviews.remove(reviewId);
    refreshNow();
  }
}
