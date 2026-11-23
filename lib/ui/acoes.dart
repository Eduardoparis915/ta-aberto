import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../domain/city.dart';
import '../domain/place.dart';

/// O que dá para fazer com um lugar fora do app.
///
/// Guardar o telefone e não conseguir ligar é guardar um número para a
/// pessoa copiar na mão.
abstract final class Acoes {
  /// Só dígitos: o `tel:` não aceita parênteses nem traço.
  static String _somenteDigitos(String telefone) =>
      telefone.replaceAll(RegExp(r'[^0-9+]'), '');

  static Future<bool> ligar(String telefone) =>
      _abrir(Uri(scheme: 'tel', path: _somenteDigitos(telefone)));

  /// Abre o endereço no mapa que o aparelho tiver.
  ///
  /// Uma busca por texto, e não coordenadas: o app não guarda latitude e
  /// longitude, e inventar um ponto no mapa seria pior que deixar o mapa
  /// procurar pelo endereço escrito.
  static Future<bool> verNoMapa(Place lugar, City? cidade) {
    final partes = [
      lugar.name,
      if (lugar.address.isNotEmpty) lugar.address,
      if (cidade != null) '${cidade.name} ${cidade.uf}',
    ];
    return _abrir(Uri.https(
      'www.google.com',
      '/maps/search/',
      {'api': '1', 'query': partes.join(', ')},
    ));
  }

  static Future<bool> _abrir(Uri uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}

/// Um botão de ação do detalhe: ícone em cima, rótulo embaixo.
class BotaoAcao extends StatelessWidget {
  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;

  const BotaoAcao({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Material(
        color: theme.colorScheme.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: aoTocar,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                Icon(icone, size: 21, color: theme.colorScheme.primary),
                const SizedBox(height: 5),
                Text(
                  rotulo,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
