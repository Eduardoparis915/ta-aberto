import 'package:flutter/material.dart';

import 'app_state.dart';
import 'data/local_store.dart';
import 'data/place_repository.dart';
import 'data/review_repository.dart';
import 'data/seed_data.dart';
import 'ui/clock_ticker.dart';
import 'ui/theme.dart';
import 'ui/places_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final store = await LocalStore.open();
  final seed = await SeedData.load();
  final places = PlaceRepository(seed: seed, store: store);
  final reviews = ReviewRepository(store);

  // A cidade escolhida da ultima vez, se ela ainda existir.
  final saved = store.readString('cidade_v1');
  final known = places.cities().map((c) => c.id).toSet();
  final cityId = (saved != null && known.contains(saved))
      ? saved
      : (places.cities().isEmpty ? '' : places.cities().first.id);

  runApp(TaAbertoApp(
    state: AppState(
      places: places,
      reviews: reviews,
      store: store,
      cityId: cityId,
    ),
  ));
}

/// O tema pedido pela URL, quando houver (`?tema=claro` ou `?tema=escuro`).
///
/// Existe para o quadro de visualização em `tool/preview.html` conseguir
/// mostrar os dois temas lado a lado sem mexer na preferência do sistema.
/// Fora da web, ou sem o parâmetro, vale o que o aparelho disser.
ThemeMode themeModeFromUrl() {
  switch (Uri.base.queryParameters['tema']) {
    case 'claro':
      return ThemeMode.light;
    case 'escuro':
      return ThemeMode.dark;
    default:
      return ThemeMode.system;
  }
}

class TaAbertoApp extends StatelessWidget {
  final AppState? state;

  /// Usado so pelos retratos de tela: monta o mesmo tema em volta de uma
  /// pagina qualquer, sem o relogio.
  final Widget? child;
  final Brightness? forcedBrightness;

  const TaAbertoApp({super.key, required AppState this.state})
      : child = null,
        forcedBrightness = null;

  const TaAbertoApp.forTest({
    super.key,
    required Widget this.child,
    Brightness brightness = Brightness.light,
  })  : state = null,
        forcedBrightness = brightness;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tá Aberto?',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: forcedBrightness == Brightness.dark
          ? ThemeMode.dark
          : (forcedBrightness == Brightness.light
              ? ThemeMode.light
              : themeModeFromUrl()),
      home: child ??
          ClockTicker(
            state: state!,
            child: PlacesPage(state: state!),
          ),
    );
  }
}
