import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:wargame/models/geojson_models.dart';

import '../api/game.api.dart';
import '../api/files.api.dart';
import 'game.dart'; // GameViewParams, LatLng, LatLngBounds, openGameView

/// Minimal home/menu screen: shows active modes, the user's games, and
/// joinable games. No styling/layout polish yet — just wired up and working.
class MenuPage extends StatefulWidget {
  const MenuPage({super.key});

  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  final GameApi _gameApi = GameApi();
  final FilesApi _filesApi = FilesApi();

  bool _loading = true;
  bool _launching = false;
  String? _error;

  List<Mode> _modes = [];
  List<Game> _myGames = [];
  List<Game> _joinableGames = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        _gameApi.getActiveModes(),
        _gameApi.getUserGames(),
        _gameApi.getJoinableGames(),
      ]);

      setState(() {
        _modes = results[0] as List<Mode>;
        _myGames = results[1] as List<Game>;
        _joinableGames = results[2] as List<Game>;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _joinGame(int gameId) async {
    //show a dialog to select a country from the mode's countries list
    final game = _joinableGames.firstWhere((g) => g.id == gameId);
    final availableCountries = await _gameApi.getGameAvalableCountries(gameId);
    //show popup
    String? country;
    // Implementation for showing the popup and selecting a country would go here
    await showDialog<String>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Select a country'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: availableCountries.length,
              itemBuilder: (BuildContext context, int index) {
                final c = availableCountries[index];
                return ListTile(
                  title: Text(c),
                  onTap: () {
                    country = c;
                    Navigator.of(context).pop();
                  },
                );
              },
            ),
          ),
        );
      },
    );
    if (country == null) return; // user cancelled
    try {
      await _gameApi.joinGame(gameId, country!);
      await _loadData(); // refresh lists after joining
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not join game: $e')));
    }
  }

  /// Loads the game's mode geoJson from the file endpoint and opens the
  /// game view. All camera/zoom/drag settings come from the mode itself.
  Future<void> _playGame(Game game) async {
    final mode = game.mode;
    if (mode == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Game is missing mode data')),
      );
      return;
    }

    setState(() => _launching = true);

    try {
      final geoJsonBytes = await _filesApi.getFile(mode.geoJsonUrl);
      final geoJsonString = utf8.decode(geoJsonBytes);

      final centerLat = (mode.cameraBoundYMin + mode.cameraBoundYMax) / 2;
      final centerLng = (mode.cameraBoundXMin + mode.cameraBoundXMax) / 2;

      final countryList = await _gameApi.getAllCountries();

      final params = GameViewParams(
        gameId: game.id.toString(),
        geoJsonString: geoJsonString,
        countries: countryList,
        initialCenter: LatLng(centerLat, centerLng),
        cameraBounds: LatLngBounds(
          LatLng(mode.cameraBoundYMax, mode.cameraBoundXMin),
          LatLng(mode.cameraBoundYMin, mode.cameraBoundXMax),
        ),
        infiniteDrag: mode.infiniteDrag,
        minZoom: mode.minZoom,
        maxZoom: mode.maxZoom,
        initialZoom: mode.minZoom, // starting zoom, adjust as needed
      );

      if (!mounted) return;
      await openGameView(context, params);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not open game: $e')));
    } finally {
      if (mounted) setState(() => _launching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_error != null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Failed to load: $_error'),
              ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: Stack(
        children: [
          RefreshIndicator(
            onRefresh: _loadData,
            child: ListView(
              children: [
                const _SectionHeader('Modes'),
                if (_modes.isEmpty) const _EmptyRow('No active modes'),
                for (final mode in _modes)
                  ListTile(
                    title: Text(mode.name),
                    subtitle: Text(mode.description),
                    trailing: Text('${mode.maxPlayers} players'),
                  ),

                const _SectionHeader('My Games'),
                if (_myGames.isEmpty)
                  const _EmptyRow('You are not in any games'),
                for (final game in _myGames)
                  ListTile(
                    title: Text('Game #${game.id}'),
                    subtitle: Text(game.mode?.name ?? 'Mode ${game.modeId}'),
                    trailing: ElevatedButton(
                      onPressed: _launching ? null : () => _playGame(game),
                      child: const Text('Play'),
                    ),
                  ),

                const _SectionHeader('Joinable Games'),
                if (_joinableGames.isEmpty)
                  const _EmptyRow('No joinable games right now'),
                for (final game in _joinableGames)
                  ListTile(
                    title: Text('Game #${game.id}'),
                    subtitle: Text(game.mode?.name ?? 'Mode ${game.modeId}'),
                    trailing: ElevatedButton(
                      onPressed: () => _joinGame(game.id),
                      child: const Text('Join'),
                    ),
                  ),
              ],
            ),
          ),
          if (_launching)
            const ColoredBox(
              color: Colors.black26,
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}

class _EmptyRow extends StatelessWidget {
  final String text;
  const _EmptyRow(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Text(text, style: const TextStyle(color: Colors.grey)),
    );
  }
}
