/// Uma cidade atendida pelo app.
class City {
  final String id;
  final String name;
  final String uf;

  const City({required this.id, required this.name, required this.uf});

  String get label => '$name - $uf';

  static City? fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['nome'];
    final uf = json['uf'];
    if (id is! String || name is! String || uf is! String) return null;
    if (id.isEmpty || name.isEmpty) return null;
    return City(id: id, name: name, uf: uf);
  }

  Map<String, dynamic> toJson() => {'id': id, 'nome': name, 'uf': uf};

  @override
  bool operator ==(Object other) => other is City && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
