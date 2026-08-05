import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:wargame/api/game.api.dart';
import '../game/world_map_game.dart';
import '../models/geojson_models.dart';
import '../utils/geojson_parser.dart';

/// All inputs required to spin up a game session.
///
/// [gameId] is passed into [WorldMapGame] so the game can refresh live
/// territory ownership from the backend while it is running.
class GameViewParams {
  final String gameId;
  final String geoJsonString;
  final List<Country> countries;
  final LatLngBounds cameraBounds;
  final LatLng initialCenter;
  final bool infiniteDrag;
  final double minZoom;
  final double maxZoom;
  final double? initialZoom;

  /// Optional callback fired once the game finishes loading, in case
  /// the caller (main.dart) wants a reference to the running game
  /// instance (e.g. to hook up a HUD, pause button, etc.).
  final void Function(WorldMapGame game)? onGameReady;

  const GameViewParams({
    required this.gameId,
    required this.geoJsonString,
    required this.cameraBounds,
    required this.countries,
    this.initialCenter = const LatLng(0, 0),
    this.infiniteDrag = true,
    this.minZoom = 1.5,
    this.maxZoom = 8000.0,
    this.onGameReady,
    this.initialZoom,
  });
}

/// A fully self-contained game screen. Give it [GameViewParams] and it
/// handles parsing, game construction, loading UI, and error UI.
class GameView extends StatefulWidget {
  final GameViewParams params;

  const GameView({super.key, required this.params});

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  late Future<WorldMapGame> _gameFuture;

  @override
  void initState() {
    super.initState();
    _gameFuture = _loadGame();
  }

  Future<WorldMapGame> _loadGame() async {
    final p = widget.params;
    final parser = GeoJsonParser();
    final parsedGeoJson = parser.parse(p.geoJsonString, p.countries);
    final territories = parsedGeoJson.territories;
    final gameId = int.parse(p.gameId);

    final game = WorldMapGame(
      territories: territories,
      gameId: gameId,
      initialCenter: p.initialCenter,
      cameraBounds: p.cameraBounds,
      infiniteDrag: p.infiniteDrag,
      minZoom: p.minZoom,
      maxZoom: p.maxZoom,
      initialZoom: p.initialZoom,
      countries: p.countries,
    );

    p.onGameReady?.call(game);
    return game;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<WorldMapGame>(
        future: _gameFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          return GameWidget(game: snapshot.data!);
        },
      ),
    );
  }
}

/// Call this from anywhere with a [BuildContext] (a menu button, a
/// "resume game" tile, after login, etc.) to launch the game as a new
/// route. Returns the same [Future] `Navigator.push` gives you, in
/// case you want to `await` until the user backs out of the game.
Future<T?> openGameView<T>(BuildContext context, GameViewParams params) {
  return Navigator.of(
    context,
  ).push<T>(MaterialPageRoute(builder: (context) => GameView(params: params)));
}
