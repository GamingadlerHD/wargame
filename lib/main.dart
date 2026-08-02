import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/world_map_game.dart';
import 'models/geojson_models.dart';
import 'utils/geojson_parser.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GeoJsonMapApp());
}

class GeoJsonMapApp extends StatelessWidget {
  const GeoJsonMapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GeoJSON World Map',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const MapScreen(),
    );
  }
}

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  late Future<WorldMapGame> _gameFuture;

  @override
  void initState() {
    super.initState();
    _gameFuture = _loadGame();
  }

  Future<WorldMapGame> _loadGame() async {
    // ── CONFIGURE YOUR INPUTS HERE ─────────────────────────────
    final geoJsonString = await rootBundle.loadString(
      'assets/worldSimple.geojson',
    );

    // Start centered on Buenos Aires
    const initialCenter = LatLng(-34.6, -58.4);

    // Camera bounds cover the full world.
    const cameraBounds = LatLngBounds(
      LatLng(90.0, -180.0), // top-left
      LatLng(-90.0, 180.0), // bottom-right
    );

    // Toggle this to allow longitude wrapping past +/-180.
    const infiniteDrag = true;
    // ───────────────────────────────────────────────────────────

    final parser = GeoJsonParser();
    final territories = parser.parse(geoJsonString);

    return WorldMapGame(
      territories: territories,
      initialCenter: initialCenter,
      cameraBounds: cameraBounds,
      infiniteDrag: infiniteDrag,
      minZoom: 1.5,
      maxZoom: 8000.0,
    );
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
