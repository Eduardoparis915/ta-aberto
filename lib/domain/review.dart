/// Uma avaliacao escrita por quem usa o app, guardada no proprio aparelho.
///
/// O app nao vem com nota nenhuma de fabrica. Nenhum numero aqui foi
/// inventado sobre um estabelecimento: ou a pessoa avaliou, ou o lugar
/// aparece como "ainda sem avaliacoes".
class Review {
  final String id;
  final String placeId;

  /// De 1 a 5.
  final int stars;
  final String comment;
  final DateTime createdAt;

  const Review({
    required this.id,
    required this.placeId,
    required this.stars,
    required this.comment,
    required this.createdAt,
  });

  static const int minStars = 1;
  static const int maxStars = 5;

  static Review? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final placeId = json['lugar'];
    final stars = json['estrelas'];
    final createdAt = json['quando'];
    if (id is! String || id.isEmpty) return null;
    if (placeId is! String || placeId.isEmpty) return null;
    if (stars is! int || stars < minStars || stars > maxStars) return null;
    if (createdAt is! String) return null;
    final when = DateTime.tryParse(createdAt);
    if (when == null) return null;
    final comment = json['comentario'];
    return Review(
      id: id,
      placeId: placeId,
      stars: stars,
      comment: comment is String ? comment.trim() : '',
      createdAt: when,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'lugar': placeId,
        'estrelas': stars,
        'comentario': comment,
        'quando': createdAt.toIso8601String(),
      };
}

/// O resumo que a lista mostra: media e quantidade.
///
/// A media e sempre calculada das avaliacoes existentes, nunca guardada num
/// campo — um total gravado e uma segunda versao da verdade, que pode passar
/// a discordar das avaliacoes que o produziram.
class RatingSummary {
  final double average;
  final int count;

  const RatingSummary({required this.average, required this.count});

  static const RatingSummary none = RatingSummary(average: 0, count: 0);

  bool get hasRatings => count > 0;

  factory RatingSummary.of(Iterable<Review> reviews) {
    var total = 0;
    var n = 0;
    for (final r in reviews) {
      total += r.stars;
      n++;
    }
    if (n == 0) return none;
    return RatingSummary(average: total / n, count: n);
  }

  String get label => hasRatings ? average.toStringAsFixed(1) : 'sem nota';
}
