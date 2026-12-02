/// Normalização de texto usada pela busca e pelos endereços do site.
library;

const String _comAcento = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
const String _semAcento = 'aaaaaeeeeiiiiooooouuuucn';

/// Tira acento e caixa.
///
/// Quem procura "cafe" tem que achar "Café Araucária" e quem digita "açai"
/// tem que achar "Açaí do Parque" — ninguém acentua ao buscar no celular.
/// A mesma conta serve para montar o endereço de uma página.
String semAcento(String texto) {
  final saida = StringBuffer();
  for (final ch in texto.toLowerCase().split('')) {
    final i = _comAcento.indexOf(ch);
    saida.write(i >= 0 ? _semAcento[i] : ch);
  }
  return saida.toString();
}
