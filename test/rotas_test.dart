import 'package:flutter_test/flutter_test.dart';
import 'package:ta_aberto/domain/city.dart';
import 'package:ta_aberto/domain/opening_hours.dart';
import 'package:ta_aberto/domain/place.dart';
import 'package:ta_aberto/domain/rotas.dart';

Place lugar(String id, String nome) => Place(
      id: id,
      cityId: 'c1',
      name: nome,
      kind: PlaceKind.outro,
      address: '',
      hours: OpeningHours.empty,
    );

void main() {
  group('slug', () {
    test('tira acento, caixa e pontuação', () {
      expect(slugify('Bar do Tatu'), 'bar-do-tatu');
      expect(slugify('Açaí do Parque'), 'acai-do-parque');
      expect(slugify('Café Araucária'), 'cafe-araucaria');
      expect(slugify('Restaurante Panela de Barro'),
          'restaurante-panela-de-barro');
    });

    test('não começa nem termina com hífen, e não repete hífen', () {
      expect(slugify('  Bar   do  Tatu!!  '), 'bar-do-tatu');
      expect(slugify('--Pizzaria--'), 'pizzaria');
      expect(slugify('Pão & Cia.'), 'pao-cia');
    });

    test('mantém números', () => expect(slugify('Lanches 24h'), 'lanches-24h'));

    test('um nome sem letra nenhuma vira vazio', () {
      expect(slugify('!!!'), '');
      expect(slugify('   '), '');
    });
  });

  group('cidade no endereço', () {
    const palmas = City(id: 'palmas-pr', name: 'Palmas', uf: 'PR');
    const nova = City(id: 'cid-abc123', name: 'Clevelândia', uf: 'PR');

    test('o nome e o estado formam o endereço', () {
      expect(segmentoDaCidade(palmas), 'palmas-pr');
      expect(segmentoDaCidade(nova), 'clevelandia-pr',
          reason: 'uma cidade cadastrada no app tem id feio; a URL não herda');
    });

    test('acha pela URL e também pelo id', () {
      const todas = [palmas, nova];
      expect(cidadePorSegmento('palmas-pr', todas), palmas);
      expect(cidadePorSegmento('clevelandia-pr', todas), nova);
      expect(cidadePorSegmento('cid-abc123', todas), nova);
      expect(cidadePorSegmento('nao-existe', todas), isNull);
    });
  });

  group('lugar no endereço', () {
    test('o nome vira o endereço, e o endereço acha o lugar', () {
      final bar = lugar('p1', 'Bar do Tatu');
      final todos = [bar, lugar('p2', 'Padaria Trigo Dourado')];

      expect(segmentoDoLugar(bar, todos), 'bar-do-tatu');
      expect(lugarPorSegmento('bar-do-tatu', todos), bar);
    });

    test('dois lugares de mesmo nome caem no id', () {
      final a = lugar('p1', 'Bar do Tatu');
      final b = lugar('p2', 'Bar do Tatu');
      final todos = [a, b];

      expect(segmentoDoLugar(a, todos), 'p1');
      expect(segmentoDoLugar(b, todos), 'p2');
      expect(lugarPorSegmento('bar-do-tatu', todos), isNull,
          reason: 'abrir "um deles" seria escolher no escuro');
      expect(lugarPorSegmento('p2', todos), b);
    });

    test('um nome que colide com a navegação cai no id', () {
      final novo = lugar('p9', 'Novo');
      final todos = [novo];
      expect(segmentoDoLugar(novo, todos), 'p9',
          reason: '/cidade/novo é a tela de cadastro');
    });

    test('um nome sem letra nenhuma cai no id', () {
      final estranho = lugar('p7', '!!!');
      expect(segmentoDoLugar(estranho, [estranho]), 'p7');
    });

    test('o id continua abrindo depois de renomear', () {
      final antes = lugar('p1', 'Bar do Tatu');
      final depois = lugar('p1', 'Bar do Tatu Novo Nome');
      expect(lugarPorSegmento('p1', [depois]), depois,
          reason: 'um link guardado por alguém não pode morrer num rename');
      expect(lugarPorSegmento('bar-do-tatu', [depois]), isNull);
      expect(segmentoDoLugar(antes, [antes]), 'bar-do-tatu');
    });

    test('endereço desconhecido devolve nulo em vez de um lugar qualquer', () {
      final todos = [lugar('p1', 'Bar do Tatu')];
      expect(lugarPorSegmento('churrascaria-fantasma', todos), isNull);
      expect(lugarPorSegmento('', todos), isNull);
    });
  });

  test('ida e volta: todo link que o site escreve, o site sabe abrir', () {
    final todos = [
      lugar('p1', 'Bar do Tatu'),
      lugar('p2', 'Açaí do Parque'),
      lugar('p3', 'Novo'),
      lugar('p4', '!!!'),
      lugar('p5', 'Lanches 24h'),
      lugar('p6', 'Café Araucária'),
    ];

    for (final p in todos) {
      final segmento = segmentoDoLugar(p, todos);
      expect(lugarPorSegmento(segmento, todos), p,
          reason: 'o link de ${p.name} foi para $segmento e não voltou');
    }
  });
}
