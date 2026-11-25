@Tags(['golden'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ta_aberto/app_state.dart';
import 'package:ta_aberto/data/local_store.dart';
import 'package:ta_aberto/data/place_repository.dart';
import 'package:ta_aberto/data/review_repository.dart';
import 'package:ta_aberto/data/seed_data.dart';
import 'package:ta_aberto/domain/review.dart';
import 'package:ta_aberto/main.dart';
import 'package:ta_aberto/ui/place_detail_page.dart';
import 'package:ta_aberto/ui/place_form_page.dart';
import 'package:ta_aberto/ui/places_page.dart';

/// Retratos da interface, para olhar o resultado em vez de imaginar.
///
/// Gere com: flutter test test/golden_test.dart --update-goldens
Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  final dir = Directory('$root/bin/cache/artifacts/material_fonts');
  if (!dir.existsSync()) return;

  final text = FontLoader('Roboto');
  for (final name in const [
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]) {
    final file = File('${dir.path}/$name');
    if (file.existsSync()) {
      text.addFont(Future.value(file.readAsBytesSync().buffer.asByteData()));
    }
  }
  await text.load();

  final icons = FontLoader('MaterialIcons');
  final iconFile = File('${dir.path}/MaterialIcons-Regular.otf');
  if (iconFile.existsSync()) {
    icons.addFont(Future.value(iconFile.readAsBytesSync().buffer.asByteData()));
    await icons.load();
  }
}

void main() {
  setUpAll(_loadFonts);

  // Uma leitura só do asset: uma segunda `SeedData.load()` no mesmo arquivo
  // de teste nunca retorna, e era o que fazia o segundo retrato travar.
  SeedData? seedCache;

  Future<AppState> buildState({List<Review> reviews = const []}) async {
    SharedPreferences.setMockInitialValues({
      if (reviews.isNotEmpty)
        'avaliacoes_v1': '[${reviews.map((r) => '''
{"id":"${r.id}","lugar":"${r.placeId}","estrelas":${r.stars},"comentario":"${r.comment}","quando":"${r.createdAt.toIso8601String()}"}''').join(',')}]',
    });
    final store = await LocalStore.open();
    final seed = seedCache ??= await SeedData.load();
    return AppState(
      places: PlaceRepository(seed: seed, store: store),
      reviews: ReviewRepository(store),
      store: store,
      cityId: 'palmas-pr',
      // Sexta-feira, 19:30 — hora em que varia bastante o que esta aberto.
      now: DateTime(2026, 11, 27, 19, 30),
    );
  }

  Future<void> shoot(
    WidgetTester tester,
    Widget page,
    AppState state,
    Size size,
    String file, {
    Brightness brightness = Brightness.light,
  }) async {
    addTearDown(state.dispose);
    // So um jeito de definir o tamanho. Misturar `setSurfaceSize` com
    // `view.devicePixelRatio` deixa binding e view discordando, e o segundo
    // retrato do arquivo nunca termina de assentar.
    const ratio = 2.0;
    tester.view.devicePixelRatio = ratio;
    tester.view.physicalSize = size * ratio;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      TaAbertoApp.forTest(brightness: brightness, child: page),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$file'),
    );
  }

  testWidgets('lista no celular', (tester) async {
    final state = await buildState();
    await shoot(tester, PlacesPage(state: state), state,
        const Size(400, 860), 'lista-celular.png');
  });

  testWidgets('lista no escuro', (tester) async {
    final state = await buildState();
    await shoot(tester, PlacesPage(state: state), state,
        const Size(400, 860), 'lista-escuro.png',
        brightness: Brightness.dark);
  });

  testWidgets('detalhe', (tester) async {
    final state = await buildState(reviews: [
      Review(
        id: 'r1',
        placeId: 'ex-pal-02',
        stars: 5,
        comment: 'Melhor lugar da cidade.',
        createdAt: DateTime(2026, 11, 10),
      ),
      Review(
        id: 'r2',
        placeId: 'ex-pal-02',
        stars: 4,
        comment: '',
        createdAt: DateTime(2026, 11, 2),
      ),
    ]);
    await shoot(
      tester,
      PlaceDetailPage(state: state, placeId: 'ex-pal-02'),
      state,
      const Size(400, 1500),
      'detalhe-celular.png',
    );
  });
  testWidgets('lista no desktop', (tester) async {
    final state = await buildState();
    await shoot(tester, PlacesPage(state: state), state,
        const Size(820, 640), 'lista-desktop.png');
  });

  testWidgets('detalhe num monitor', (tester) async {
    final state = await buildState(reviews: [
      Review(
        id: 'r1',
        placeId: 'ex-pal-02',
        stars: 5,
        comment: 'Melhor lugar da cidade.',
        createdAt: DateTime(2026, 11, 10),
      ),
    ]);
    await shoot(
      tester,
      PlaceDetailPage(state: state, placeId: 'ex-pal-02'),
      state,
      const Size(1440, 900),
      'detalhe-monitor.png',
    );
  });

  testWidgets('cadastro num monitor', (tester) async {
    final state = await buildState();
    await shoot(tester, PlaceFormPage(state: state), state,
        const Size(1440, 1000), 'cadastro-monitor.png');
  });

  // O alvo é um site: um monitor comum é a primeira tela, não um caso raro.
  testWidgets('site num monitor', (tester) async {
    final state = await buildState();
    await shoot(tester, PlacesPage(state: state), state,
        const Size(1440, 900), 'site-monitor.png');
  });

}
