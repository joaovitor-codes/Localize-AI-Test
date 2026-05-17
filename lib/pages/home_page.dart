import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/country.dart';
import '../services/countries_api.dart';
import '../widgets/country_flag.dart';
import '../widgets/google_globe_viewer.dart';
import 'country_details_page.dart';

enum HomeFilter { featured, all, region, capitals }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  late final Future<List<CountryPreview>> _featuredCountriesFuture;
  Future<List<Country>>? _countriesFuture;
  HomeFilter _selectedFilter = HomeFilter.featured;

  static const Color _mutedSurface = Color(0xFFE6E9E8);

  @override
  void initState() {
    super.initState();
    _featuredCountriesFuture = CountriesApi.fetchCountryPreviews().then((
      countries,
    ) {
      countries.shuffle(math.Random());
      return countries.take(3).toList();
    });
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() {});
  }

  void _changeFilter(HomeFilter filter) {
    setState(() {
      _selectedFilter = filter;
      if (filter != HomeFilter.featured) {
        _countriesFuture ??= CountriesApi.fetchAllCountries();
      }
    });
  }

  void _changeFilterToFeatured() {
    setState(() {
      _selectedFilter = HomeFilter.featured;
    });
  }

  /// Carrega todos os países, cacheado após primeira requisição
  /// Otimizado para: Listar todos, buscar por nome, agrupar por região
  Future<List<Country>> _loadCountriesIfNeeded() {
    return _countriesFuture ??= CountriesApi.fetchAllCountries();
  }

  /// Carrega países de uma região específica via API
  /// Use quando: Implementar lazy-loading por região em futuras versões
  Future<List<Country>> _loadCountriesByRegionIfNeeded(String region) {
    return CountriesApi.fetchCountriesByRegion(region);
  }

  List<Country> _applyNameFilter(List<Country> countries) {
    final query = _searchController.text.trim().toLowerCase();
    if (query.isEmpty) {
      return countries;
    }

    return countries
        .where((country) => country.name.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: _selectedFilter == HomeFilter.featured
                ? _buildFeaturedHome()
                : _buildCountriesBrowser(),
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedHome() {
    final query = _searchController.text.trim().toLowerCase();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Localize Ai',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 18),
        _buildSearchField(),
        const SizedBox(height: 16),
        Text(
          'Filtros',
          textAlign: TextAlign.left,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 10),
        _buildFilterRow(),
        const SizedBox(height: 18),
        Expanded(
          child: FutureBuilder<List<CountryPreview>>(
            future: _featuredCountriesFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Erro ao carregar destaques: ${snapshot.error}'),
                );
              }

              final countries = snapshot.data ?? const <CountryPreview>[];

              if (query.isEmpty) {
                return _buildFeaturedInitialContent(countries);
              }

              return _buildFeaturedSearchResults(query);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedInitialContent(List<CountryPreview> countries) {
    return ListView(
      key: const ValueKey('featured-initial'),
      physics: const BouncingScrollPhysics(),
      children: [
        Text(
          'Países em destaque',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: countries
              .map(
                (country) => Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _FeaturedFlagTile(
                      country: country,
                      onTap: () => _openCountryDetailsByName(country.name),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 22),
        const SizedBox(height: 10),
        DecoratedBox(
          decoration: BoxDecoration(
            color: _mutedSurface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: const Padding(
            padding: EdgeInsets.all(10),
            child: GoogleGlobeViewer(),
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedSearchResults(String query) {
    return FutureBuilder<List<Country>>(
      future: _loadCountriesIfNeeded(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Erro ao carregar dados: ${snapshot.error}'),
          );
        }

        final countries = snapshot.data ?? const <Country>[];
        final matches = countries
            .where((country) => country.name.toLowerCase().contains(query))
            .toList();

        if (matches.isEmpty) {
          return const Center(
            child: Text('Nenhum país encontrado para essa busca.'),
          );
        }

        return ListView.separated(
          key: const ValueKey('featured-search'),
          itemCount: matches.length,
          separatorBuilder: (_, _) => const SizedBox(height: 8),
          itemBuilder: (context, index) {
            final country = matches[index];
            return _CountryTile(
              country: country,
              onTap: () => _openCountryDetails(country),
            );
          },
        );
      },
    );
  }

  Widget _buildCountriesBrowser() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBrowserHeader(),
        const SizedBox(height: 18),
        _buildSearchField(),
        const SizedBox(height: 16),
        Text(
          'Filtros',
          textAlign: TextAlign.left,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 10),
        _buildFilterRow(),
        const SizedBox(height: 16),
        Expanded(
          child: FutureBuilder<List<Country>>(
            future: _loadCountriesIfNeeded(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError) {
                return Center(
                  child: Text('Erro ao carregar dados: ${snapshot.error}'),
                );
              }

              final countries = snapshot.data ?? const <Country>[];
              final filteredByName = _applyNameFilter(countries);

              if (filteredByName.isEmpty) {
                return const Center(
                  child: Text('Nenhum pais encontrado para essa busca.'),
                );
              }

              switch (_selectedFilter) {
                case HomeFilter.all:
                  return _AllCountriesList(
                    countries: filteredByName,
                    onCountryTap: _openCountryDetails,
                  );
                case HomeFilter.region:
                  return _CountriesByRegionList(
                    countries: filteredByName,
                    onCountryTap: _openCountryDetails,
                  );
                case HomeFilter.capitals:
                  return _CapitalsList(
                    countries: filteredByName,
                    onCountryTap: _openCountryDetails,
                  );
                case HomeFilter.featured:
                  return const SizedBox.shrink();
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBrowserHeader() {
    return Row(
      children: [
        IconButton(
          onPressed: _selectedFilter == HomeFilter.featured
              ? null
              : _changeFilterToFeatured,
          icon: const Icon(Icons.home_outlined),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          visualDensity: VisualDensity.compact,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Consulta de Países',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(width: 42),
      ],
    );
  }

  Widget _buildFilterRow() {
    return Row(
      children: [
        _FilterSquare(
          title: 'Todos',
          icon: Icons.public,
          selected: _selectedFilter == HomeFilter.all,
          onTap: () => _changeFilter(HomeFilter.all),
        ),
        const SizedBox(width: 12),
        _FilterSquare(
          title: 'Regiões',
          icon: Icons.travel_explore,
          selected: _selectedFilter == HomeFilter.region,
          onTap: () => _changeFilter(HomeFilter.region),
        ),
        const SizedBox(width: 12),
        _FilterSquare(
          title: 'Capitais',
          icon: Icons.location_city,
          selected: _selectedFilter == HomeFilter.capitals,
          onTap: () => _changeFilter(HomeFilter.capitals),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        hintText: 'Buscar',
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 16,
        ),
        prefixIcon: const Icon(Icons.search, size: 20),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: Color(0xFFE1E4E2)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: Color(0xFFE1E4E2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: const BorderSide(color: Color(0xFFB7C4BF), width: 1.5),
        ),
      ),
    );
  }

  void _openCountryDetails(Country country) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CountryDetailsPage(country: country)),
    );
  }

  void _openCountryDetailsByName(String countryName) {
    final future = _countriesFuture ??= CountriesApi.fetchAllCountries();
    future.then((countries) {
      final match = countries.firstWhere(
        (country) => country.name.toLowerCase() == countryName.toLowerCase(),
        orElse: () => countries.first,
      );
      if (!mounted) {
        return;
      }
      _openCountryDetails(match);
    });
  }
}

class _FeaturedFlagTile extends StatelessWidget {
  const _FeaturedFlagTile({required this.country, required this.onTap});

  final CountryPreview country;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: AspectRatio(
            aspectRatio: 1.55,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: country.flagUrl.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFFE8EAE8),
                      child: Center(child: Icon(Icons.flag_outlined)),
                    )
                  : Image.network(
                      country.flagUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: Color(0xFFE8EAE8),
                        child: Center(child: Icon(Icons.flag_outlined)),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterSquare extends StatelessWidget {
  const _FilterSquare({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final backgroundColor = selected
        ? const Color(0xFF9FF1E3)
        : const Color(0xFFE0E6E4);
    final borderColor = selected ? const Color(0xFF1B6B5F) : Colors.transparent;

    return Expanded(
      child: Material(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Container(
            height: 108,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: borderColor, width: 2),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 30, color: const Color(0xFF1F1F1F)),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AllCountriesList extends StatelessWidget {
  const _AllCountriesList({
    required this.countries,
    required this.onCountryTap,
  });

  final List<Country> countries;
  final ValueChanged<Country> onCountryTap;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: countries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final country = countries[index];
        return _CountryTile(
          country: country,
          onTap: () => onCountryTap(country),
        );
      },
    );
  }
}

class _CountriesByRegionList extends StatefulWidget {
  const _CountriesByRegionList({
    required this.countries,
    required this.onCountryTap,
  });

  final List<Country> countries;
  final ValueChanged<Country> onCountryTap;

  @override
  State<_CountriesByRegionList> createState() => _CountriesByRegionListState();
}

class _CountriesByRegionListState extends State<_CountriesByRegionList> {
  final Set<String> _expandedRegions = <String>{};

  @override
  Widget build(BuildContext context) {
    final grouped = <String, List<Country>>{};
    for (final country in widget.countries) {
      grouped.putIfAbsent(country.region, () => <Country>[]).add(country);
    }

    final regions = grouped.keys.toList()..sort();

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: regions.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final region = regions[index];
        final countriesInRegion = grouped[region]!
          ..sort((a, b) => a.name.compareTo(b.name));

        final expanded = _expandedRegions.contains(region);

        return _RegionTile(
          region: region,
          countryCount: countriesInRegion.length,
          flagUrl: countriesInRegion.first.flagUrl,
          expanded: expanded,
          children: countriesInRegion,
          onToggleExpanded: () {
            setState(() {
              if (expanded) {
                _expandedRegions.remove(region);
              } else {
                _expandedRegions.add(region);
              }
            });
          },
          onCountryTap: widget.onCountryTap,
        );
      },
    );
  }
}

class _RegionTile extends StatelessWidget {
  const _RegionTile({
    required this.region,
    required this.countryCount,
    required this.flagUrl,
    required this.expanded,
    required this.children,
    required this.onToggleExpanded,
    required this.onCountryTap,
  });

  final String region;
  final int countryCount;
  final String flagUrl;
  final bool expanded;
  final List<Country> children;
  final VoidCallback onToggleExpanded;
  final ValueChanged<Country> onCountryTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = 'Formado por $countryCount países';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: const Color(0xFFEFF6F4),
          elevation: 0,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onToggleExpanded,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Row(
                children: [
                  CountryFlag(
                    flagUrl: flagUrl,
                    width: 56,
                    height: 40,
                    borderRadius: 8,
                    fallbackIconSize: 20,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          region,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                height: 1.1,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(subtitle),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(
                    expanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    size: 34,
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeInOut,
          child: expanded
              ? Padding(
                  padding: const EdgeInsets.only(top: 10, left: 14, right: 14),
                  child: Column(
                    children: children
                        .map(
                          (country) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _RegionCountryTile(
                              country: country,
                              onTap: () => onCountryTap(country),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _RegionCountryTile extends StatelessWidget {
  const _RegionCountryTile({required this.country, required this.onTap});

  final Country country;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 0,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              CountryFlag(
                flagUrl: country.flagUrl,
                width: 44,
                height: 30,
                borderRadius: 8,
                fallbackIconSize: 16,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  country.name,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CapitalsList extends StatelessWidget {
  const _CapitalsList({required this.countries, required this.onCountryTap});

  final List<Country> countries;
  final ValueChanged<Country> onCountryTap;

  @override
  Widget build(BuildContext context) {
    // Extrai capitais localmente e as ordena
    // Alternativa: usar CountriesApi.fetchCountriesByCapital() para filtros mais complexos
    final entries = <({String capital, Country country})>[];
    for (final country in countries) {
      for (final capital in country.capitals) {
        entries.add((capital: capital, country: country));
      }
    }

    entries.sort((a, b) => a.capital.compareTo(b.capital));

    if (entries.isEmpty) {
      return const Center(
        child: Text('Nenhuma capital encontrada para os paises filtrados.'),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      itemCount: entries.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final entry = entries[index];
        return Card(
          elevation: 0,
          color: Colors.white,
          surfaceTintColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CountryFlag(flagUrl: entry.country.flagUrl),
            title: Text(entry.capital),
            subtitle: Text(entry.country.name),
            onTap: () => onCountryTap(entry.country),
          ),
        );
      },
    );
  }
}

class _CountryTile extends StatelessWidget {
  const _CountryTile({required this.country, this.onTap});

  final Country country;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final capitalText = country.capitals.isNotEmpty
        ? country.capitals.join(', ')
        : 'Sem capital registrada';

    return Material(
      color: const Color(0xFFEFF6F4),
      elevation: 0,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CountryFlag(
                flagUrl: country.flagUrl,
                width: 56,
                height: 40,
                borderRadius: 8,
                fallbackIconSize: 20,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      country.name,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('Região: ${country.region}'),
                    const SizedBox(height: 2),
                    Text('Capital: $capitalText'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
