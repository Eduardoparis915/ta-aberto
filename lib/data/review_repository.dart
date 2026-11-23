import '../domain/review.dart';
import 'local_store.dart';

/// As avaliacoes escritas neste aparelho.
///
/// Nao ha avaliacao de fabrica: o app comeca sem nota nenhuma e so mostra a
/// media depois que alguem avaliou. Um numero inventado sobre um lugar e pior
/// do que nenhum numero.
class ReviewRepository {
  static const String _key = 'avaliacoes_v1';

  final LocalStore _store;

  ReviewRepository(this._store);

  List<Review> all() => _store
      .readObjects(_key)
      .map(Review.fromJson)
      .whereType<Review>()
      .toList();

  List<Review> forPlace(String placeId) {
    final list = all().where((r) => r.placeId == placeId).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  /// Media e contagem de todos os lugares de uma vez.
  ///
  /// A lista precisa da nota de cada cartao; perguntar um por um faria uma
  /// leitura do armazenamento por linha da tela.
  Map<String, RatingSummary> summaries() {
    final grouped = <String, List<Review>>{};
    for (final review in all()) {
      grouped.putIfAbsent(review.placeId, () => []).add(review);
    }
    return grouped.map((id, list) => MapEntry(id, RatingSummary.of(list)));
  }

  /// Junta avaliações de uma cópia às que já existem.
  Future<void> merge(List<Review> vindas) async {
    final porId = {for (final r in all()) r.id: r};
    for (final r in vindas) {
      porId[r.id] = r;
    }
    await _store.writeObjects(
        _key, porId.values.map((r) => r.toJson()).toList());
  }

  Future<void> add(Review review) async {
    final list = all()..add(review);
    await _store.writeObjects(_key, list.map((r) => r.toJson()).toList());
  }

  Future<void> remove(String reviewId) async {
    final list = all()..removeWhere((r) => r.id == reviewId);
    await _store.writeObjects(_key, list.map((r) => r.toJson()).toList());
  }

  Future<void> removeForPlace(String placeId) async {
    final list = all()..removeWhere((r) => r.placeId == placeId);
    await _store.writeObjects(_key, list.map((r) => r.toJson()).toList());
  }
}
