import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/country.dart';

class CountriesApi {
  static const String _baseUrl = 'https://restcountries.com/v3.1';

  // Endpoints otimizados por caso de uso
  static const String _previewEndpoint = '$_baseUrl/all?fields=name,flags';
  static const String _allCountriesEndpoint =
      '$_baseUrl/all?fields=name,capital,region,flags,maps,latlng,population,languages,currencies';

  // Endpoints específicos por filtro
  static String _byRegionEndpoint(String region) =>
      '$_baseUrl/region/$region?fields=name,capital,region,flags,maps,latlng,population,languages,currencies';

  static Future<List<CountryPreview>> fetchCountryPreviews() async {
    final response = await http.get(Uri.parse(_previewEndpoint));

    if (response.statusCode != 200) {
      throw Exception(
        'Falha ao carregar destaques: HTTP ${response.statusCode}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception('Resposta invalida da API.');
    }

    final countries = decoded
        .whereType<Map<String, dynamic>>()
        .map(CountryPreview.fromJson)
        .toList();

    countries.sort((a, b) => a.name.compareTo(b.name));
    return countries;
  }

  static Future<List<Country>> fetchAllCountries() async {
    final response = await http.get(Uri.parse(_allCountriesEndpoint));

    if (response.statusCode != 200) {
      throw Exception('Falha ao carregar paises: HTTP ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception('Resposta invalida da API.');
    }

    final countries = decoded
        .whereType<Map<String, dynamic>>()
        .map(Country.fromJson)
        .toList();

    countries.sort((a, b) => a.name.compareTo(b.name));
    return countries;
  }

  static Future<List<Country>> fetchCountriesByRegion(String region) async {
    final response = await http.get(Uri.parse(_byRegionEndpoint(region)));

    if (response.statusCode != 200) {
      throw Exception(
        'Falha ao carregar paises da regiao: HTTP ${response.statusCode}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw Exception('Resposta invalida da API.');
    }

    final countries = decoded
        .whereType<Map<String, dynamic>>()
        .map(Country.fromJson)
        .toList();

    countries.sort((a, b) => a.name.compareTo(b.name));
    return countries;
  }

  static Future<List<Country>> fetchCountriesByCapital(
    String capital,
    List<Country> allCountries,
  ) async {
    return allCountries
        .where(
          (country) =>
              country.capitals.any(
                (cap) => cap.toLowerCase().contains(capital.toLowerCase()),
              ) ||
              country.name.toLowerCase().contains(capital.toLowerCase()),
        )
        .toList();
  }
}
