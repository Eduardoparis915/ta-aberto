import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// O README é testado contra o código.
///
/// Ideia tirada do `reckon`, do Arthur (`bin/check.js:877`): um README que
/// ninguém verifica apodrece em silêncio, e a primeira pessoa que o seguir
/// descobre que ele mente. Aqui ele quebra o portão em vez de enganar.
void main() {
  final readme = File('README.md').readAsStringSync();
  final pubspec = File('pubspec.yaml').readAsStringSync();

  test('a versão do Flutter citada é a que o projeto exige', () {
    final noPubspec = RegExp(r'sdk:\s*\^(\d+\.\d+\.\d+)').firstMatch(pubspec);
    expect(noPubspec, isNotNull, reason: 'pubspec sem versão de SDK');
    final dart = noPubspec!.group(1)!;

    expect(readme, contains('3.38.10'),
        reason: 'o README precisa dizer qual Flutter roda aqui');
    expect(readme, contains('macOS 14'),
        reason: 'e por que não dá para subir de versão');

    final ci = File('.github/workflows/ci.yml').readAsStringSync();
    expect(ci, contains('3.38.10'),
        reason: 'a CI rodando outra versão derruba a razão de a versão ser '
            'exata: aqui e lá têm que concordar');
    expect(dart.startsWith('3.10'), isTrue,
        reason: 'o Dart do pubspec ($dart) saiu do par com o Flutter 3.38.10');
  });

  test('todo comando citado no README existe', () {
    for (final script in ['tool/servir.sh', 'tool/gerar_retratos.sh']) {
      if (readme.contains(script)) {
        expect(File(script).existsSync(), isTrue,
            reason: 'o README manda rodar $script, que não existe');
      }
    }
  });

  test('os endereços do README são os que o roteador atende', () {
    final roteador = File('lib/ui/roteador.dart').readAsStringSync();
    // O README mostra exemplos concretos; o roteador declara os padrões.
    if (readme.contains('/palmas-pr/novo')) {
      expect(roteador, contains("path: 'novo'"),
          reason: 'o README promete /cidade/novo e o roteador não atende');
    }
    if (readme.contains('/palmas-pr/bar-do-tatu/editar')) {
      expect(roteador, contains("path: 'editar'"),
          reason: 'o README promete /cidade/lugar/editar');
    }
    if (readme.contains('/meus-dados')) {
      expect(roteador, contains("path: '/meus-dados'"));
    }
  });

  test('o número de lugares de exemplo citado é o que está no arquivo', () {
    final seed = File('assets/places.json').readAsStringSync();
    final quantos = RegExp(r'"id":\s*"ex-').allMatches(seed).length;
    final citado = RegExp(r'(\d+) lugares de exemplo').firstMatch(readme);

    expect(citado, isNotNull,
        reason: 'o README diz quantos exemplos vêm junto; mantenha a frase');
    expect(int.parse(citado!.group(1)!), quantos,
        reason: 'o README diz ${citado.group(1)} e o arquivo tem $quantos');
  });

  test('o que o README promete sobre as notas é o que o código faz', () {
    expect(readme, contains('Não traz nota de fábrica'));

    final seed = File('assets/places.json').readAsStringSync();
    expect(seed.contains('"estrelas"'), isFalse,
        reason: 'o README promete nenhuma nota de fábrica, e o arquivo de '
            'exemplos traria uma');
    expect(seed.contains('"avaliacoes"'), isFalse);
  });

  test('todo exemplo marcado como EXEMPLO de fato carrega a marca', () {
    final seed = File('assets/places.json').readAsStringSync();
    final lugares = RegExp(r'"id":\s*"ex-').allMatches(seed).length;
    final marcados = RegExp(r'"exemplo":\s*true').allMatches(seed).length;
    expect(marcados, lugares,
        reason: 'o README diz que os de exemplo levam o selo; $lugares '
            'lugares e $marcados marcas');
  });

  test('a LICENSE citada existe e é a que o README diz', () {
    expect(readme, contains('MIT'));
    final licenca = File('LICENSE');
    expect(licenca.existsSync(), isTrue);
    expect(licenca.readAsStringSync(), contains('MIT License'));
  });

  test('a seção "o que ele não faz" existe e não está vazia', () {
    // A tentação, quando uma limitação é resolvida, é apagar a linha e
    // deixar a seção secar até sumir. Ela é o pedaço mais honesto do README.
    final indice = readme.indexOf('## O que ele não faz');
    expect(indice, greaterThan(0), reason: 'a seção sumiu do README');
    final trecho = readme.substring(indice);
    final itens = RegExp(r'^- \*\*', multiLine: true).allMatches(trecho).length;
    expect(itens, greaterThanOrEqualTo(5),
        reason: 'restaram $itens limitações declaradas; uma seção que seca '
            'vira propaganda');
  });
}
