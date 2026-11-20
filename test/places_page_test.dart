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
    expect(find.text('Aberto ate as 18:00'), findsOneWidget);
  });

  testWidgets('diz quando o fechado abre de novo', (tester) async {
    await pumpPage(tester, await buildState());
    expect(find.text('Fechado - abre sexta-feira as 18:00'), findsOneWidget);
  });

  testWidgets('nao inventa status para quem nao tem horario', (tester) async {
    await pumpPage(tester, await buildState());
    expect(find.text('Horario nao cadastrado'), findsOneWidget);
  });

  testWidgets('o contador conta so os abertos', (tester) async {
    await pumpPage(tester, await buildState());
    expect(find.text('1 de 3 abertos'), findsOneWidget);
  });

  testWidgets('o filtro "so abertos" esconde os fechados', (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    await tester.tap(find.text('So abertos agora'));
    await tester.pumpAndSettle();

    expect(find.text('Padaria da Esquina'), findsOneWidget);
    expect(find.text('Bar da Noite'), findsNothing);
    expect(find.text('Cafe Araucaria'), findsNothing);
  });

  testWidgets('a busca ignora acento', (tester) async {
    final state = await buildState();
    await pumpPage(tester, state);

    await tester.enterText(find.byType(TextField).first, 'araucária');
    await tester.pumpAndSettle();

    expect(find.text('Cafe Araucaria'), findsOneWidget,
        reason: 'quem digita com acento tem que achar o nome sem acento');
    expect(find.text('Padaria da Esquina'), findsNothing);
  });

  testWidgets('sem resultado a tela explica, em vez de ficar em branco',
      (tester) async {
    await pumpPage(tester, await buildState());

    await tester.enterText(find.byType(TextField).first, 'xyzabc');
    await tester.pumpAndSettle();

    expect(find.text('Nada encontrado'), findsOneWidget);
  });
}
