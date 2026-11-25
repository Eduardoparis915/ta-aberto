import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ta_aberto/app_state.dart';
import 'package:ta_aberto/data/local_store.dart';
import 'package:ta_aberto/data/place_repository.dart';
import 'package:ta_aberto/data/review_repository.dart';
import 'package:ta_aberto/data/seed_data.dart';
import 'package:ta_aberto/ui/place_detail_page.dart';
import 'package:ta_aberto/ui/place_form_page.dart';
import 'package:ta_aberto/ui/places_page.dart';

/// O produto é um site: numa tela larga ele precisa usar a largura, e as
/// partes precisam alinhar entre si. Sem um teste, "quase alinhado" passa
/// despercebido em toda revisão.
void main() {
  // A janela fica no maior tamanho que algum teste pede; cada teste recorta
  // a sua dentro dela. Sem isto as coordenadas medidas saem do lugar.
  setUpAll(() {
    final view = TestWidgetsFlutterBinding.ensureInitialized()
        .platformDispatcher
        .views
        .first;
    view.devicePixelRatio = 1.0;
    view.physicalSize = const Size(2400, 1600);
  });

  // Carregado uma vez só: `SeedData.load()` lê um asset pelo rootBundle, e
  // uma segunda leitura no mesmo arquivo de teste nunca retorna.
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

  // A janela real fica fixa no maior tamanho que algum teste pede, e cada
  // teste recorta a sua dentro dela.
  //
  // Mexer em `tester.view.physicalSize` mais de uma vez no mesmo arquivo
  // trava a suíte: o segundo teste nunca termina de assentar. É o mesmo
  // motivo pelo qual os retratos de tela rodam um por invocação.
  Future<void> abrir(WidgetTester tester, Size tela) async {
    final state = await montar();
    addTearDown(state.dispose);
    await tester.pumpWidget(Center(
      child: SizedBox(
        width: tela.width,
        height: tela.height,
        child: MediaQuery(
          data: MediaQueryData(size: tela),
          child: MaterialApp(home: PlacesPage(state: state)),
        ),
      ),
    ));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 15),
    );
  }

  double direitaDoUltimoCartao(WidgetTester tester) {
    final cards = find.byType(Card);
    var maior = 0.0;
    for (var i = 0; i < tester.widgetList(cards).length; i++) {
      final r = tester.getRect(cards.at(i));
      if (r.right > maior) maior = r.right;
    }
    return maior;
  }

  testWidgets('num monitor, o cabeçalho termina onde a grade termina',
      (tester) async {
    await abrir(tester, const Size(1440, 900));

    final menu = tester.getRect(find.byType(PopupMenuButton<String>));
    final cartao = direitaDoUltimoCartao(tester);

    expect(menu.right, closeTo(cartao, 24),
        reason: 'as ações paravam no meio da barra enquanto a grade '
            'seguia até a borda');
  });

  testWidgets('num monitor a lista é uma grade, não uma coluna',
      (tester) async {
    await abrir(tester, const Size(1440, 900));

    final primeiro = tester.getRect(find.byType(Card).at(0));
    final segundo = tester.getRect(find.byType(Card).at(1));

    expect(segundo.left, greaterThan(primeiro.right),
        reason: 'dois cartões lado a lado, e não um embaixo do outro');
    expect(primeiro.top, closeTo(segundo.top, 1));
  });

  testWidgets('num monitor os filtros ficam numa coluna lateral',
      (tester) async {
    await abrir(tester, const Size(1440, 900));

    final busca = tester.getRect(find.byType(TextField).first);
    final cartao = tester.getRect(find.byType(Card).first);

    expect(busca.right, lessThan(cartao.left),
        reason: 'a busca fica à esquerda da lista, não acima dela');
    expect(find.text('TIPO'), findsOneWidget);
  });

  testWidgets('num celular tudo empilha em uma coluna só', (tester) async {
    await abrir(tester, const Size(400, 900));

    final primeiro = tester.getRect(find.byType(Card).at(0));
    final segundo = tester.getRect(find.byType(Card).at(1));

    expect(segundo.top, greaterThan(primeiro.bottom - 1),
        reason: 'numa tela estreita não cabem dois lado a lado');
    expect(find.byType(FloatingActionButton), findsOneWidget,
        reason: 'no estreito o botão volta a flutuar, por falta de barra');
  });

  testWidgets('a largura do conteúdo tem teto — não estica sem fim',
      (tester) async {
    await abrir(tester, const Size(2200, 1000));
    final cartao = direitaDoUltimoCartao(tester);
    expect(cartao, lessThan(2000),
        reason: 'num monitor ultralargo a leitura não deve atravessar a tela');
  });

  testWidgets('a página de um lugar também alinha as ações com o conteúdo',
      (tester) async {
    final state = await montar();
    addTearDown(state.dispose);
    await tester.pumpWidget(Center(
      child: SizedBox(
        width: 1440,
        height: 900,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(1440, 900)),
          child: MaterialApp(
            home: PlaceDetailPage(state: state, placeId: 'ex-pal-02'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final apagar = tester.getRect(find.byTooltip('Apagar'));
    final tabela = tester.getRect(find.text('segunda-feira'));
    expect(apagar.right, greaterThan(tabela.right),
        reason: 'as ações paravam no meio da barra, longe da borda');
    expect(find.byTooltip('Voltar'), findsOneWidget,
        reason: 'sem voltar, a página de um lugar tira a pessoa do site');
  });

  testWidgets('num monitor, o lugar abre em duas colunas', (tester) async {
    final state = await montar();
    addTearDown(state.dispose);
    await tester.pumpWidget(Center(
      child: SizedBox(
        width: 1440,
        height: 900,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(1440, 900)),
          child: MaterialApp(
            home: PlaceDetailPage(state: state, placeId: 'ex-pal-02'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final nome = tester.getRect(find.text('Bar do Tatu'));
    final horarios = tester.getRect(find.text('Horários'));
    expect(horarios.left, greaterThan(nome.right),
        reason: 'os horários ficam ao lado da identidade, não embaixo');
  });

  testWidgets('o cadastro num monitor separa dados e horários em colunas',
      (tester) async {
    final state = await montar();
    addTearDown(state.dispose);
    await tester.pumpWidget(Center(
      child: SizedBox(
        width: 1440,
        height: 1000,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(1440, 1000)),
          child: MaterialApp(home: PlaceFormPage(state: state)),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final nome = tester.getRect(find.widgetWithText(TextFormField, 'Nome do lugar *'));
    final horarios = tester.getRect(find.text('Horários'));
    expect(horarios.left, greaterThan(nome.right),
        reason: 'os horários ficam ao lado dos dados, não abaixo deles');

    // Um botão de ponta a ponta num monitor lê como rodapé, não como botão.
    final botao = tester.getRect(find.ancestor(
      of: find.text('Cadastrar lugar'),
      matching: find.byWidgetPredicate((w) => w is FilledButton),
    ).first);
    expect(botao.width, lessThan(500));
    expect(find.byTooltip('Voltar'), findsOneWidget);
  });

  testWidgets('no celular o cadastro empilha e o botão fica fixo embaixo',
      (tester) async {
    final state = await montar();
    addTearDown(state.dispose);
    await tester.pumpWidget(Center(
      child: SizedBox(
        width: 400,
        height: 900,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(400, 900)),
          child: MaterialApp(home: PlaceFormPage(state: state)),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    final nome = tester.getRect(find.widgetWithText(TextFormField, 'Nome do lugar *'));
    final botao = tester.getRect(find.ancestor(
      of: find.text('Cadastrar lugar'),
      matching: find.byWidgetPredicate((w) => w is FilledButton),
    ).first);
    expect(botao.top, greaterThan(nome.bottom),
        reason: 'na tela estreita o botão fica embaixo, ao alcance do polegar');
  });
}
