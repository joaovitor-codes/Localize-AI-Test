import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/country.dart';
import '../widgets/country_flag.dart';

class CountryDetailsPage extends StatelessWidget {
  const CountryDetailsPage({super.key, required this.country});

  final Country country;

  @override
  Widget build(BuildContext context) {
    final formatter = NumberFormat('#,##0', 'pt_BR');
    final capitalText = country.capitals.isNotEmpty
        ? country.capitals.join(', ')
        : 'Sem capital registrada';

    return Scaffold(
      backgroundColor: Colors.white,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  country.name,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
              const SizedBox(width: 44),
            ],
          ),
          const SizedBox(height: 18),
          Card(
            elevation: 0,
            color: const Color(0xFFF5F8F7),
            surfaceTintColor: const Color(0xFFF5F8F7),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      CountryFlag(
                        flagUrl: country.flagUrl,
                        width: 60,
                        height: 42,
                        borderRadius: 8,
                        fallbackIconSize: 20,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          country.name,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _InfoLine(label: 'Nome oficial', value: country.officialName),
                  const SizedBox(height: 6),
                  _InfoLine(
                    label: 'População',
                    value: '${formatter.format(country.population)} habitantes',
                  ),
                  const SizedBox(height: 6),
                  _InfoLine(
                    label: 'Idiomas',
                    value: country.languages.isNotEmpty
                        ? country.languages.join(', ')
                        : 'Não informado',
                  ),
                  const SizedBox(height: 6),
                  _InfoLine(label: 'Região', value: country.region),
                  const SizedBox(height: 6),
                  _InfoLine(label: 'Capital', value: capitalText),
                  const SizedBox(height: 6),
                  _InfoLine(
                    label: 'Moedas',
                    value: country.currencies.isNotEmpty
                        ? country.currencies.join(', ')
                        : 'Não informado',
                  ),
                  const SizedBox(height: 16),
                  FilledButton.tonalIcon(
                    onPressed: country.openStreetMapsUrl.isEmpty
                        ? null
                        : () => _openExternalUrl(country.openStreetMapsUrl),
                    icon: const Icon(Icons.map_outlined),
                    label: const Text('Abrir OpenStreetMap'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  FilledButton.tonalIcon(
                    onPressed: country.googleMapsUrl.isEmpty
                        ? null
                        : () => _openExternalUrl(country.googleMapsUrl),
                    icon: const Icon(Icons.public),
                    label: const Text('Abrir Google Maps'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      textStyle: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const SizedBox(height: 8),
          _CountryMiniMap(country: country),
        ],
      ),
    );
  }

  Future<void> _openExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      return;
    }
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _CountryMiniMap extends StatelessWidget {
  const _CountryMiniMap({required this.country});

  static const Map<String, String> _osmHeaders = <String, String>{
    'User-Agent':
        'LocalizeAI/1.0 (Flutter app; contact: suporte@localizeai.app)',
    'Accept': 'image/png,image/*;q=0.8,*/*;q=0.5',
  };

  final Country country;

  @override
  Widget build(BuildContext context) {
    if (country.latitude == null || country.longitude == null) {
      return const Card(
        elevation: 0,
        color: Color(0xFFF5F8F7),
        child: SizedBox(
          height: 220,
          child: Center(
            child: Text('Coordenadas indisponíveis para este país.'),
          ),
        ),
      );
    }

    final lat = country.latitude!;
    final lon = country.longitude!;
    const zoom = 5;
    final tileX = _longitudeToTileX(lon, zoom);
    final tileY = _latitudeToTileY(lat, zoom);
    final tileUrl = 'https://tile.openstreetmap.org/$zoom/$tileX/$tileY.png';

    return SizedBox(
      height: 320,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Image.network(
          tileUrl,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          headers: _osmHeaders,
          errorBuilder: (_, _, _) => const ColoredBox(
            color: Color(0xFFE5E7EB),
            child: Center(child: Text('Falha ao carregar mini mapa.')),
          ),
        ),
      ),
    );
  }

  int _longitudeToTileX(double longitude, int zoom) {
    final scale = math.pow(2, zoom).toDouble();
    return ((longitude + 180.0) / 360.0 * scale).floor();
  }

  int _latitudeToTileY(double latitude, int zoom) {
    final latRad = latitude * math.pi / 180.0;
    final scale = math.pow(2, zoom).toDouble();
    final mercator = math.log(math.tan(latRad) + 1 / math.cos(latRad));
    return ((1.0 - mercator / math.pi) / 2.0 * scale).floor();
  }
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: Colors.black, height: 1.35),
        children: [
          TextSpan(
            text: '$label: ',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          TextSpan(text: value),
        ],
      ),
    );
  }
}
