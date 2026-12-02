
/// Como um endereço do site vira uma cidade e um lugar, e o contrário.
///
/// Tudo puro: a mesma função que monta o link é a que lê o endereço de
/// volta, então um link que o site escreve é sempre um link que ele sabe
/// abrir.
library;

import 'city.dart';
import 'place.dart';
import 'texto.dart';

/// Segmentos que a navegação já usa e nenhum lugar pode tomar.
///
/// Um lugar chamado "Novo" viraria `/palmas-pr/novo`, que é a tela de
/// cadastro: o link abriria a tela errada. Nesses casos a URL usa o id.
const Set<String> segmentosReservados = {'novo', 'editar', 'meus-dados'};

/// `Bar do Tatu` vira `bar-do-tatu`; `Açaí do Parque` vira `acai-do-parque`.
String slugify(String texto) {
  final limpo = semAcento(texto);
  final saida = StringBuffer();
  var pendenteDeHifen = false;
  var escreveu = false;

  for (final unidade in limpo.codeUnits) {
    final eLetra = unidade >= 97 && unidade <= 122;
    final eDigito = unidade >= 48 && unidade <= 57;
    if (eLetra || eDigito) {
      if (pendenteDeHifen && escreveu) saida.write('-');
      saida.writeCharCode(unidade);
      pendenteDeHifen = false;
      escreveu = true;
    } else {
      pendenteDeHifen = true;
    }
  }
  return saida.toString();
}

/// O pedaço de endereço de uma cidade: `Palmas` + `PR` vira `palmas-pr`.
String segmentoDaCidade(City cidade) {
  final slug = slugify('${cidade.name} ${cidade.uf}');
  return slug.isEmpty ? cidade.id : slug;
}

City? cidadePorSegmento(String segmento, Iterable<City> cidades) {
  for (final c in cidades) {
    if (c.id == segmento) return c;
  }
  final alvo = slugify(segmento);
  for (final c in cidades) {
    if (segmentoDaCidade(c) == alvo) return c;
  }
  return null;
}

/// O pedaço de endereço de um lugar, dentro da cidade dele.
///
/// Usa o nome quando ele identifica o lugar sozinho. Cai no id quando o
/// nome não serve: dois lugares com o mesmo nome na cidade, um nome que
/// vira um segmento reservado, ou um nome sem letra nenhuma.
String segmentoDoLugar(Place lugar, Iterable<Place> naCidade) {
  final slug = slugify(lugar.name);
  if (slug.isEmpty || segmentosReservados.contains(slug)) return lugar.id;

  var repetidos = 0;
  for (final outro in naCidade) {
    if (slugify(outro.name) == slug) repetidos++;
  }
  return repetidos > 1 ? lugar.id : slug;
}

/// Acha o lugar que um pedaço de endereço nomeia.
///
/// O id vem primeiro: ele é exato, e um link antigo guardado por alguém
/// continua abrindo mesmo depois de o lugar ser renomeado.
Place? lugarPorSegmento(String segmento, Iterable<Place> naCidade) {
  for (final p in naCidade) {
    if (p.id == segmento) return p;
  }

  final alvo = slugify(segmento);
  if (alvo.isEmpty) return null;

  Place? achado;
  var quantos = 0;
  for (final p in naCidade) {
    if (slugify(p.name) == alvo) {
      achado = p;
      quantos++;
    }
  }
  // Com dois lugares de mesmo nome, abrir "um deles" seria escolher no
  // escuro: nenhum dos dois tem esse endereço.
  return quantos == 1 ? achado : null;
}
