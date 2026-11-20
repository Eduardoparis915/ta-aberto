import 'dart:convert';

import 'package:flutter/services.dart' show AssetBundle, rootBundle;

import '../domain/city.dart';
import '../domain/place.dart';

/// Os lugares de demonstracao que vem dentro do app.
///
/// Sao inventados, vem todos com `exemplo: true` e existem so para a tela ter
/// o que mostrar antes de alguem cadastrar os de verdade.
class SeedData {
  final List<City> cities;
  final List<Place> places;

  const SeedData({required this.cities, required this.places});

  static const SeedData none = SeedData(cities: [], places: []);

  static const String assetPath = 'assets/places.json';

  static Future<SeedData> load([AssetBundle? bundle]) async {
    try {
      final raw = await (bundle ?? rootBundle).loadString(assetPath);
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return none;

      final cities = <City>[];
      final rawCities = decoded['cidades'];
      if (rawCities is List) {
        for (final item in rawCities) {
          if (item is! Map) continue;
          final city = City.fromJson(Map<String, dynamic>.from(item));
          if (city != null) cities.add(city);
        }
      }

      final places = <Place>[];
      final rawPlaces = decoded['lugares'];
      if (rawPlaces is List) {
        for (final item in rawPlaces) {
          if (item is! Map) continue;
          final place = Place.fromJson(Map<String, dynamic>.from(item));
          if (place != null) places.add(place);
        }
      }

      return SeedData(cities: cities, places: places);
    } catch (_) {
      // O app ainda funciona vazio: o cadastro de lugares nao depende disto.
      return none;
    }
  }
}
