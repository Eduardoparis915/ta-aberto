import 'opening_hours.dart';

/// O tipo do lugar. Serve para filtrar e para escolher o icone na tela.
enum PlaceKind {
  restaurante('Restaurante'),
  pizzaria('Pizzaria'),
  lanchonete('Lanchonete'),
  bar('Bar'),
  cafe('Cafeteria'),
  padaria('Padaria'),
  sorveteria('Sorveteria'),
  mercado('Mercado'),
  farmacia('Farmacia'),
  outro('Outro');

  final String label;
  const PlaceKind(this.label);

  /// Um tipo desconhecido vira [outro] em vez de derrubar o lugar: o nome e o
  /// horario continuam uteis mesmo quando a categoria nao foi reconhecida.
  static PlaceKind fromJson(Object? raw) {
    if (raw is! String) return outro;
    final key = raw.trim().toLowerCase();
    for (final kind in values) {
      if (kind.name == key) return kind;
    }
    return outro;
  }
}

/// Um lugar que pode estar aberto agora.
class Place {
  final String id;
  final String cityId;
  final String name;
  final PlaceKind kind;
  final String address;
  final String? phone;
  final OpeningHours hours;

  /// Verdadeiro para os lugares de demonstracao que vem com o app.
  ///
  /// Estes nao sao estabelecimentos reais e a tela diz isso em cada um. Sem a
  /// marca, um endereco inventado ficaria indistinguivel de um que alguem
  /// cadastrou de verdade.
  final bool isExample;

  const Place({
    required this.id,
    required this.cityId,
    required this.name,
    required this.kind,
    required this.address,
    required this.hours,
    this.phone,
    this.isExample = false,
  });

  bool isOpenAt(DateTime when) => hours.isOpenAt(when);
  OpenStatus statusAt(DateTime when) => hours.statusAt(when);

  /// Devolve `null` para um registro que nao da para confiar, em vez de um
  /// lugar meio montado. Este mesmo caminho le o que ficou gravado no
  /// aparelho, inclusive o que uma versao anterior do app escreveu.
  static Place? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final cityId = json['cidade'];
    final name = json['nome'];
    if (id is! String || id.isEmpty) return null;
    if (cityId is! String || cityId.isEmpty) return null;
    if (name is! String || name.trim().isEmpty) return null;

    final rawHours = json['horarios'];
    final hours = rawHours is Map
        ? OpeningHours.fromJson(Map<String, dynamic>.from(rawHours))
        : OpeningHours.empty;

    final address = json['endereco'];
    final phone = json['telefone'];

    return Place(
      id: id,
      cityId: cityId,
      name: name.trim(),
      kind: PlaceKind.fromJson(json['tipo']),
      address: address is String ? address.trim() : '',
      phone: phone is String && phone.trim().isNotEmpty ? phone.trim() : null,
      hours: hours,
      isExample: json['exemplo'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'cidade': cityId,
        'nome': name,
        'tipo': kind.name,
        'endereco': address,
        if (phone != null) 'telefone': phone,
        'horarios': hours.toJson(),
        if (isExample) 'exemplo': true,
      };

  @override
  bool operator ==(Object other) => other is Place && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
