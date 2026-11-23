import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ta_aberto/app_state.dart';
import 'package:ta_aberto/data/local_store.dart';
import 'package:ta_aberto/data/place_repository.dart';
import 'package:ta_aberto/data/review_repository.dart';
import 'package:ta_aberto/data/seed_data.dart';
import 'package:ta_aberto/domain/city.dart';
import 'package:ta_aberto/domain/opening_hours.dart';
import 'package:ta_aberto/domain/place.dart';
import 'package:ta_aberto/ui/places_page.dart';

/// Monta a tela de verdade e le o que ela escreve.
///
/// Os testes de dominio provam a conta; este prova que a conta chega na tela.
void main() {
  const city = City(id: 'teste', name: 'Teste', uf: 'PR');

  final seed = SeedData(
    cities: const [city],
    places: [
      Place(
        id: 'p1',
        cityId: 'teste',
        name: 'Padaria da Esquina',
        kind: PlaceKind.padaria,
        address: 'Rua A, 1',
        hours: OpeningHours.fromJson(const {
          'seg': ['06:00-18:00'],
          'ter': ['06:00-18:00'],
          'qua': ['06:00-18:00'],
        }),
      ),
      Place(
        id: 'p2',
        cityId: 'teste',
        name: 'Bar da Noite',
        kind: PlaceKind.bar,
        address: 'Rua B, 2',
        hours: OpeningHours.fromJson(const {
          'sex': ['18:00-02:00'],
        }),
      ),
      Place(
        id: 'p4',
        cityId: 'teste',
        name: 'Açaí do Parque',
        kind: PlaceKind.sorveteria,
        address: 'Rua D, 4',
        hours: OpeningHours.fromJson(const {
          'ter': ['14:00-22:00'],
        }),
      ),
      Place(
        id: 'p3',
        cityId: 'teste',
        name: 'Cafe Araucaria',
        kind: PlaceKind.cafe,
        address: 'Rua C, 3',
        hours: OpeningHours.empty,
      ),
    ],
  );

  // Terca-feira, 10h da manha.
  final agora = DateTime(2026, 11, 24, 10, 0);

  Future<AppState> buildState() async {
    SharedPreferences.setMockInitialValues({});
    final store = await LocalStore.open();
    return AppState(
      places: PlaceRepository(seed: seed, store: store),
      reviews: ReviewRepository(store),
      store: store,
      cityId: 'teste',
      now: agora,
    );
  }

  Future<void> pumpPage(WidgetTester tester, AppState state) async {
    addTearDown(state.dispose);
    // Um celular alto de verdade. Na tela padrão de teste (800x600) a lista
    // mal cabe, e um item fora da área visível reprova um teste sobre o que
    // a tela mostra, não sobre o que ela faz.
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(420, 1400);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(MaterialApp(home: PlacesPage(state: state)));
    await tester.pumpAndSettle();
  }


  testWidgets('mostra os lugares da cidade', (tester) async {
    await pumpPage(tester, await buildState());
    expect(find.text('Padaria da Esquina'), findsOneWidget);
    expect(find.text('Bar da Noite'), findsOneWidget);
    expect(find.text('Cafe Araucaria'), findsOneWidget);
  });

  testWidgets('diz ate que horas o que esta aberto fica aberto',
      (tester) async {
    await pumpPage(tester, await buildState());
    expect(find.text('Aberto até às 18:00'), findsOneWidget);
  });

  testWidgets('diz quando o fechado abre de novo', (tester) async {
    await pumpPage(tester, await buildState());
    expect(find.text('Fechado · abre sexta-feira às 18:00'), findsOneWidget);
  });

  testWidgets('nao inventa status para quem nao tem horario', (tester) async {
    await pumpPage(tester, await buildState());
    expect(find.text('Horário não cadastrado'), findsOneWidget);
  });

  testWidgets('o filtro "so abertos" esconde os fechados', (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    await tester.tap(find.text('Só abertos agora'));
    await tester.pumpAndSettle();

    expect(find.text('Padaria da Esquina'), findsOneWidget);
    expect(find.text('Bar da Noite'), findsNothing);
    expect(find.text('Cafe Araucaria'), findsNothing);
    expect(find.text('Açaí do Parque'), findsNothing);
  });

  testWidgets('buscar COM acento acha o nome escrito sem', (tester) async {
    await pumpPage(tester, await buildState());

    await tester.enterText(find.byType(TextField).first, 'araucária');
    await tester.pumpAndSettle();

    expect(find.text('Cafe Araucaria'), findsOneWidget);
    expect(find.text('Padaria da Esquina'), findsNothing);
  });

  testWidgets('buscar SEM acento acha o nome escrito com', (tester) async {
    await pumpPage(tester, await buildState());

    await tester.enterText(find.byType(TextField).first, 'acai');
    await tester.pumpAndSettle();

    expect(find.text('Açaí do Parque'), findsOneWidget,
        reason: 'ninguem acentua ao buscar no celular');
    expect(find.text('Padaria da Esquina'), findsNothing);
  });

  testWidgets('sem resultado a tela explica, em vez de ficar em branco',
      (tester) async {
    await pumpPage(tester, await buildState());

    await tester.enterText(find.byType(TextField).first, 'xyzabc');
    await tester.pumpAndSettle();

    expect(find.text('Nada encontrado'), findsOneWidget);
  });

  // O agrupamento é o que faz a lista responder "o que está aberto" sem
  // obrigar a ler o selo de cada cartão.

  testWidgets('a lista vem partida em abertos e fechados', (tester) async {
    await pumpPage(tester, await buildState());

    expect(find.text('ABERTOS AGORA · 1'), findsOneWidget);
    expect(find.text('FECHADOS · 3'), findsOneWidget);
  });

  testWidgets('com o filtro ligado não existe seção de fechados',
      (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    await tester.tap(find.text('Só abertos agora'));
    await tester.pumpAndSettle();

    expect(find.text('ABERTOS AGORA · 1'), findsOneWidget);
    expect(find.textContaining('FECHADOS'), findsNothing);
  });

  testWidgets('favoritar move o lugar para uma seção própria no topo',
      (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    expect(find.textContaining('FAVORITOS'), findsNothing);

    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pumpAndSettle();

    expect(find.text('FAVORITOS · 1'), findsOneWidget);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
  });

  testWidgets('o favorito sai junto quando o lugar é apagado', (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    await tester.tap(find.byIcon(Icons.favorite_border).first);
    await tester.pumpAndSettle();
    expect(find.text('FAVORITOS · 1'), findsOneWidget);

    await state.removePlace(state.grouped.favoritos.single.id);
    await tester.pumpAndSettle();

    expect(find.textContaining('FAVORITOS'), findsNothing,
        reason: 'um favorito apontando para o nada nunca sairia da lista');
  });

  testWidgets('o filtro de tipo deixa só o tipo marcado', (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    state.alternarTipo(PlaceKind.bar);
    await tester.pumpAndSettle();

    expect(find.text('Bar da Noite'), findsOneWidget);
    expect(find.text('Padaria da Esquina'), findsNothing);
    expect(find.text('Açaí do Parque'), findsNothing);
  });

  testWidgets('dois tipos marcados mostram os dois', (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    state.alternarTipo(PlaceKind.bar);
    state.alternarTipo(PlaceKind.padaria);
    await tester.pumpAndSettle();

    expect(find.text('Bar da Noite'), findsOneWidget);
    expect(find.text('Padaria da Esquina'), findsOneWidget);
    expect(find.text('Açaí do Parque'), findsNothing);
  });

  testWidgets('só oferece tipos que existem na cidade', (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    expect(state.tiposDisponiveis, contains(PlaceKind.bar));
    expect(state.tiposDisponiveis, isNot(contains(PlaceKind.farmacia)),
        reason: 'um filtro que só pode devolver lista vazia não serve');
  });

  testWidgets('uma cidade nova entra na lista e pode receber lugares',
      (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    await state.salvarCidade(
        const City(id: 'nova', name: 'Clevelândia', uf: 'PR'));
    await state.setCity('nova');
    await tester.pumpAndSettle();

    expect(state.cities.map((c) => c.id), contains('nova'));
    expect(find.text('Nenhum lugar nesta cidade'), findsOneWidget);
  });

  testWidgets('não apaga cidade que ainda tem lugares', (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    await state.salvarCidade(const City(id: 'nova', name: 'Nova', uf: 'PR'));
    expect(await state.places.removeCity('nova'), isTrue);

    await state.salvarCidade(const City(id: 'nova2', name: 'Nova2', uf: 'PR'));
    await state.savePlace(Place(
      id: 'x1',
      cityId: 'nova2',
      name: 'Lugar',
      kind: PlaceKind.outro,
      address: '',
      hours: OpeningHours.empty,
    ));
    expect(await state.places.removeCity('nova2'), isFalse,
        reason: 'apagar a cidade deixaria o lugar órfão e invisível');
  });
}
