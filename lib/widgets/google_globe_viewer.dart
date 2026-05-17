import 'package:flutter/material.dart';

class GoogleGlobeViewer extends StatefulWidget {
  const GoogleGlobeViewer({super.key});

  @override
  State<GoogleGlobeViewer> createState() => _GoogleGlobeViewerState();
}

class _GoogleGlobeViewerState extends State<GoogleGlobeViewer> {
  bool _loading = true;
  bool _error = false;

  static const Map<String, String> _headers = <String, String>{
    'User-Agent':
        'LocalizeAI/1.0 (Flutter app; contact: suporte@localizeai.app)',
    'Accept': 'image/png,image/*;q=0.8,*/*;q=0.5',
  };

  static const List<String> _tileUrls = <String>[
    'https://tile.openstreetmap.org/1/0/0.png',
    'https://tile.openstreetmap.org/1/1/0.png',
    'https://tile.openstreetmap.org/1/0/1.png',
    'https://tile.openstreetmap.org/1/1/1.png',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadTiles();
    });
  }

  Future<void> _loadTiles() async {
    try {
      await Future.wait(
        _tileUrls.map((url) {
          return precacheImage(NetworkImage(url, headers: _headers), context);
        }),
      );
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error) {
      return Card(
        child: SizedBox(
          height: 280,
          child: Center(
            child: FilledButton.tonalIcon(
              onPressed: () {
                setState(() {
                  _error = false;
                  _loading = true;
                });
                _loadTiles();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Recarregar mapa'),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 280,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            GridView.count(
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              children: _tileUrls
                  .map(
                    (url) => Image.network(
                      url,
                      headers: _headers,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const ColoredBox(color: Color(0xFFE5E7EB)),
                    ),
                  )
                  .toList(),
            ),
            if (_loading)
              const ColoredBox(
                color: Color(0xFFE0F2F1),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}
