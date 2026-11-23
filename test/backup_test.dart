import 'package:flutter_test/flutter_test.dart';
import 'package:ta_aberto/data/backup.dart';
import 'package:ta_aberto/domain/city.dart';
import 'package:ta_aberto/domain/opening_hours.dart';
import 'package:ta_aberto/domain/place.dart';
import 'package:ta_aberto/domain/review.dart';

void main() {
  final copia = Backup(
    cidades: const [City(id: 'c1', name: 'Palmas', uf: 'PR')],
    lugares: [
      Place(
        id: 'p1',
        cityId: 'c1',
        name: 'Padaria do Zé',
        kind: PlaceKind.padaria,
        address: 'Rua A, 1',
        phone: '(46) 99999-0000',
        hours: OpeningHours.fromJson(const {
          'seg': ['06:00-19:00'],
          'sab': ['18:00-02:00'],
        }),
      ),
    ],
    avaliacoes: [
      Review(
        id: 'r1',
        placeId: 'p1',
        stars: 5,
        comment: 'Melhor pão da cidade',
        createdAt: DateTime(2026, 11, 10, 9, 30),
      ),
    ],
    favoritos: {'p1'},
    quando: DateTime(2026, 11, 22, 10, 0),
  );

  test('a cópia volta inteira depois de ir e voltar pelo texto', () {
    final lida = lerBackup(copia.toText());

    expect(lida.cidades.single.name, 'Palmas');
    expect(lida.lugares.single.name, 'Padaria do Zé');
    expect(lida.lugares.single.phone, '(46) 99999-0000');
    expect(lida.lugares.single.hours.toJson(), {
      'seg': ['06:00-19:00'],
      'sab': ['18:00-02:00'],
    }, reason: 'o turno que vira a noite tem que sobreviver à viagem');
    expect(lida.avaliacoes.single.stars, 5);
    expect(lida.avaliacoes.single.comment, 'Melhor pão da cidade');
    expect(lida.favoritos, {'p1'});
  });

  group('recusa o que não reconhece', () {
    void recusa(String texto, String trecho) {
      expect(
        () => lerBackup(texto),
        throwsA(isA<BackupInvalido>().having(
            (e) => e.motivo.toLowerCase(), 'motivo', contains(trecho))),
      );
    }

    test('texto vazio', () => recusa('   ', 'cole o texto'));
    test('texto que não é json', () => recusa('bom dia', 'não é uma cópia'));
    test('json de outra coisa', () {
      recusa('{"app":"outro","versao":1}', 'outro aplicativo');
    });
    test('versão do futuro', () {
      recusa('{"app":"ta-aberto","versao":99}', 'versão mais nova');
    });
    test('lista no lugar de objeto', () => recusa('[1,2,3]', 'formato'));
  });

  test('uma cópia sem nada é lida como vazia, não como erro', () {
    final lida = lerBackup('{"app":"ta-aberto","versao":1}');
    expect(lida.vazio, isTrue);
    expect(lida.lugares, isEmpty);
  });

  test('um lugar corrompido é descartado e o resto sobrevive', () {
    final lida = lerBackup('''
{
  "app": "ta-aberto",
  "versao": 1,
  "lugares": [
    {"id": "bom", "cidade": "c1", "nome": "Vale", "horarios": {"seg": ["09:00-18:00"]}},
    {"id": "", "cidade": "c1", "nome": "Sem id"},
    "nem objeto é"
  ]
}
''');
    expect(lida.lugares.map((p) => p.id), ['bom'],
        reason: 'perder a linha torta é melhor que perder o arquivo');
  });
}
