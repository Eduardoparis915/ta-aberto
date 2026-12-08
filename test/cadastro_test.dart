import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ta_aberto/app_state.dart';
import 'package:ta_aberto/data/local_store.dart';
import 'package:ta_aberto/data/place_repository.dart';
import 'package:ta_aberto/data/review_repository.dart';
import 'package:ta_aberto/data/seed_data.dart';
import 'package:ta_aberto/ui/format.dart';
import 'package:ta_aberto/ui/roteador.dart';

/// O dono de um lugar preenche o cadastro e o lugar passa a aparecer no site.
void main() {
  // Uma leitura só do asset: a segunda trava o arquivo inteiro.
  SeedData? seedCache;
  // Uma sexta às 15h: o turno de 09:00 às 17:00 marcado abaixo cobre.
  final sexta15h = DateTime(2026, 11, 27, 15, 0);

  Future<AppState> abrirCadastro(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    final seed = seedCache ??= await SeedData.load();
    final state = AppState(
      places: PlaceRepository(seed: seed, store: store),
      reviews: ReviewRepository(store),
      store: store,
      cityId: 'palmas-pr',
      now: sexta15h,
    );
    addTearDown(state.dispose);
    // Alta o bastante para os sete dias caberem acima do botão fixo.
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: criarRoteador(state, localInicial: '/palmas-pr'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar lugar').first);
    await tester.pumpAndSettle();
    return state;
  }

  Future<void> preencher(WidgetTester tester) async {
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nome do lugar *'),
      'Pastel da Vó',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Endereço *'),
      'Rua XV, 10',
    );
  }

  Future<void> salvar(WidgetTester tester) async {
    await tester.tap(find.byWidgetPredicate((w) => w is FilledButton));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'sem endereço e sem horário, o cadastro não salva e diz o porquê',
    (tester) async {
      final state = await abrirCadastro(tester);
      final antes = state.visible.length;

      await salvar(tester);

      expect(find.text('O nome é obrigatório'), findsOneWidget);
      expect(find.text('O endereço é obrigatório'), findsOneWidget);
      expect(
        find.text('Marque o horário de pelo menos um dia.'),
        findsOneWidget,
      );

      // Nome e endereço certos não bastam: sem horário ele seria "fechado"
      // para sempre, e o site não responderia nada sobre ele.
      await preencher(tester);
      await salvar(tester);
      expect(find.text('Novo lugar'), findsOneWidget);
      expect(state.visible.length, antes);
    },
  );

  testWidgets('o lugar cadastrado aparece aberto na lista da cidade', (
    tester,
  ) async {
    final state = await abrirCadastro(tester);
    await preencher(tester);

    // Sexta: aceita os relógios sugeridos, abre 09:00 e fecha 17:00.
    // O botão é achado dentro da linha da sexta, não pela posição na lista.
    final linhaDaSexta = find
        .ancestor(
          of: find.text(weekdayLong(DateTime.friday)),
          matching: find.byType(Row),
        )
        .first;
    final somarSexta = find.descendant(
      of: linhaDaSexta,
      matching: find.byTooltip('Adicionar horário'),
    );
    await tester.ensureVisible(somarSexta);
    await tester.tap(somarSexta);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('09:00 às 17:00'), findsOneWidget);

    await salvar(tester);

    expect(
      find.text('Novo lugar'),
      findsNothing,
      reason: 'depois de salvar, a pessoa volta para a lista',
    );
    expect(find.text('Pastel da Vó'), findsWidgets);
    final novo = state.visible.singleWhere((p) => p.name == 'Pastel da Vó');
    expect(novo.isOpenAt(sexta15h), isTrue);
    expect(novo.isExample, isFalse);
  });
}
