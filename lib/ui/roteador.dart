import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app_state.dart';
import '../domain/city.dart';
import '../domain/place.dart';
import '../domain/rotas.dart';
import 'clock_ticker.dart';
import 'dados_page.dart';
import 'place_detail_page.dart';
import 'place_form_page.dart';
import 'places_page.dart';
import 'widgets.dart';

/// Os endereços do site.
///
/// `/palmas-pr` é a cidade, `/palmas-pr/bar-do-tatu` é um lugar. Com isso o
/// botão voltar do navegador funciona, um lugar pode ser mandado por
/// mensagem, e recarregar a página cai onde a pessoa estava.
///
/// A URL manda na cidade escolhida: entrar num endereço de outra cidade
/// troca a cidade do app, e não o contrário. Duas fontes de verdade para a
/// mesma escolha discordariam na primeira vez que alguém colasse um link.
GoRouter criarRoteador(AppState state, {String? localInicial}) {
  String paraCidade(City? c) =>
      c == null ? '/' : '/${segmentoDaCidade(c)}';

  return GoRouter(
    initialLocation: localInicial ?? paraCidade(state.city),
    routes: [
      GoRoute(
        path: '/',
        redirect: (context, estado) => paraCidade(state.city),
      ),
      GoRoute(
        path: '/meus-dados',
        builder: (context, estado) => DadosPage(state: state),
      ),
      GoRoute(
        path: '/:cidade',
        builder: (context, estado) {
          final cidade = _resolverCidade(state, estado);
          if (cidade == null) return _naoEncontrado(context, 'cidade');
          return ClockTicker(state: state, child: PlacesPage(state: state));
        },
        routes: [
          // Antes de `/:lugar`, senão um lugar chamado "Novo" roubaria a
          // tela de cadastro. `segmentosReservados` fecha o outro lado.
          GoRoute(
            path: 'novo',
            builder: (context, estado) {
              final cidade = _resolverCidade(state, estado);
              if (cidade == null) return _naoEncontrado(context, 'cidade');
              return PlaceFormPage(state: state);
            },
          ),
          GoRoute(
            path: ':lugar',
            builder: (context, estado) {
              final lugar = _resolverLugar(state, estado);
              if (lugar == null) return _naoEncontrado(context, 'lugar');
              return PlaceDetailPage(state: state, placeId: lugar.id);
            },
            routes: [
              GoRoute(
                path: 'editar',
                builder: (context, estado) {
                  final lugar = _resolverLugar(state, estado);
                  if (lugar == null) return _naoEncontrado(context, 'lugar');
                  return PlaceFormPage(state: state, existing: lugar);
                },
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, estado) => _naoEncontrado(context, 'pagina'),
  );
}

/// Lê a cidade do endereço e deixa o app na mesma página que a URL.
City? _resolverCidade(AppState state, GoRouterState estado) {
  final segmento = estado.pathParameters['cidade'];
  if (segmento == null) return null;
  final cidade = cidadePorSegmento(segmento, state.cities);
  if (cidade == null) return null;
  if (cidade.id != state.cityId) {
    // Depois do frame: trocar a cidade avisa os ouvintes, e mexer no estado
    // durante a construção da árvore é erro de framework.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      state.setCity(cidade.id);
    });
  }
  return cidade;
}

Place? _resolverLugar(AppState state, GoRouterState estado) {
  final cidade = _resolverCidade(state, estado);
  if (cidade == null) return null;
  final segmento = estado.pathParameters['lugar'];
  if (segmento == null) return null;
  return lugarPorSegmento(segmento, state.places.inCity(cidade.id));
}

Widget _naoEncontrado(BuildContext context, String oQue) {
  final mensagens = {
    'cidade': 'Esse endereço aponta para uma cidade que não existe aqui.',
    'lugar': 'Esse lugar não está mais na lista — pode ter sido apagado, ou '
        'renomeado depois que o link foi criado.',
    'pagina': 'Esse endereço não existe no site.',
  };
  return Scaffold(
    appBar: BarraDoSite(
      titulo: 'Tá Aberto?',
      largura: MediaQuery.sizeOf(context).width,
    ),
    body: EmptyState(
      icon: Icons.link_off,
      title: 'Página não encontrada',
      message: mensagens[oQue] ?? mensagens['pagina']!,
      action: FilledButton.icon(
        onPressed: () => context.go('/'),
        icon: const Icon(Icons.home_outlined),
        label: const Text('Ir para a lista'),
      ),
    ),
  );
}

/// Os endereços que as telas usam para navegar.
abstract final class Links {
  static String cidade(City c) => '/${segmentoDaCidade(c)}';

  static String lugar(Place p, City? c, Iterable<Place> naCidade) {
    if (c == null) return '/';
    return '/${segmentoDaCidade(c)}/${segmentoDoLugar(p, naCidade)}';
  }

  static String novo(City? c) => c == null ? '/' : '/${segmentoDaCidade(c)}/novo';

  static String editar(Place p, City? c, Iterable<Place> naCidade) =>
      '${lugar(p, c, naCidade)}/editar';

  static const String dados = '/meus-dados';
}
