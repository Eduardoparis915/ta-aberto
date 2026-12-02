import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ta_aberto/app_state.dart';
import 'package:ta_aberto/data/local_store.dart';
import 'package:ta_aberto/data/place_repository.dart';
import 'package:ta_aberto/data/review_repository.dart';
import 'package:ta_aberto/data/seed_data.dart';
import 'package:ta_aberto/ui/roteador.dart';

/// Um endereço colado na barra do navegador precisa abrir a página certa.
/// É o que separa "tem URL bonita" de "tem URL que funciona".
void main() {
  // Uma leitura só do asset: a segunda trava o arquivo inteiro.
  SeedData? seedCache;

  Future<AppState> montar() async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    final seed = seedCache ??= await SeedData.load();
    return AppState(
      places: PlaceRepository(seed: seed, store: store),
      reviews: ReviewRepository(store),
      store: store,
      cityId: 'palmas-pr',
      now: DateTime(2026, 11, 27, 19, 30),
    );
  }

  Future<AppState> abrir(WidgetTester tester, String endereco) async {
    final state = await montar();
    addTearDown(state.dispose);
    await tester.pumpWidget(MaterialApp.router(
      routerConfig: criarRoteador(state, localInicial: endereco),
    ));
    await tester.pumpAndSettle();
    return state;
  }

  testWidgets('/palmas-pr abre a lista de Palmas', (tester) async {
    await abrir(tester, '/palmas-pr');
    expect(find.text('Tá Aberto?'), findsOneWidget);
    expect(find.text('Bar do Tatu'), findsWidgets);
  });

  testWidgets('/palmas-pr/bar-do-tatu abre aquele lugar', (tester) async {
    await abrir(tester, '/palmas-pr/bar-do-tatu');
    expect(find.text('Bar do Tatu'), findsOneWidget);
    expect(find.text('Horários'), findsOneWidget);
    expect(find.text('Rua do Campo, 88 - Centro'), findsOneWidget);
  });

  testWidgets('/palmas-pr/novo abre o cadastro, e não um lugar',
      (tester) async {
    await abrir(tester, '/palmas-pr/novo');
    expect(find.text('Novo lugar'), findsOneWidget);
    expect(find.text('Cadastrar lugar'), findsOneWidget);
  });

  testWidgets('/palmas-pr/bar-do-tatu/editar abre aquele lugar para editar',
      (tester) async {
    await abrir(tester, '/palmas-pr/bar-do-tatu/editar');
    expect(find.text('Editar lugar'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Nome do lugar *'),
        findsOneWidget);
  });

  testWidgets('/meus-dados abre a cópia de segurança', (tester) async {
    await abrir(tester, '/meus-dados');
    expect(find.text('Meus dados'), findsOneWidget);
  });

  testWidgets('entrar pelo endereço de outra cidade troca a cidade do app',
      (tester) async {
    final state = await abrir(tester, '/curitiba-pr');
    expect(state.cityId, 'curitiba-pr',
        reason: 'a URL manda na cidade; duas fontes de verdade discordariam '
            'na primeira vez que alguém colasse um link');
    expect(find.text('Bar Pinhão Preto'), findsWidgets);
  });

  group('endereço que não existe explica, em vez de quebrar', () {
    testWidgets('lugar inexistente', (tester) async {
      await abrir(tester, '/palmas-pr/churrascaria-fantasma');
      expect(find.text('Página não encontrada'), findsOneWidget);
      expect(find.textContaining('não está mais na lista'), findsOneWidget);
      expect(find.text('Ir para a lista'), findsOneWidget);
    });

    testWidgets('cidade inexistente', (tester) async {
      await abrir(tester, '/florianopolis-sc');
      expect(find.text('Página não encontrada'), findsOneWidget);
      expect(find.textContaining('cidade que não existe'), findsOneWidget);
    });
  });

  testWidgets('tocar num lugar muda o endereço do navegador', (tester) async {
    await abrir(tester, '/palmas-pr');

    await tester.tap(find.text('Bar do Tatu').first);
    await tester.pumpAndSettle();

    expect(find.text('Horários'), findsOneWidget,
        reason: 'tocar no cartão abre a página daquele lugar');
    expect(find.byTooltip('Voltar'), findsOneWidget);
  });
}
