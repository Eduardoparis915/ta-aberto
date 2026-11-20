import 'package:flutter/material.dart';

import 'app_state.dart';
import 'data/local_store.dart';
import 'data/place_repository.dart';
import 'data/review_repository.dart';
import 'data/seed_data.dart';
import 'ui/clock_ticker.dart';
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

class TaAbertoApp extends StatelessWidget {
  final AppState state;

  const TaAbertoApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF1F7A4D),
      brightness: Brightness.light,
    );
    return MaterialApp(
      title: 'Ta Aberto?',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: scheme,
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: scheme.outlineVariant),
          ),
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1F7A4D),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: ClockTicker(
        state: state,
        child: PlacesPage(state: state),
      ),
    );
  }
}
