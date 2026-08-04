import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wargame/models/geojson_models.dart';
import 'game.dart';

/// This holds what used to live in main.dart's HomeScreen. It is opened
/// once the user is confirmed to be logged in (either because they already
/// had a session, or right after they finish logging in / registering).
/// This is meant to later grow into the real menu page.
class MenuPage extends StatelessWidget {
  const MenuPage({super.key});

  Future<void> _playGame(BuildContext context) async {
    final geoJsonString = await rootBundle.loadString(
      'assets/worldSimple.geojson',
    );

    final params = GameViewParams(
      gameId: 'match-123',
      geoJsonString: geoJsonString,
      initialCenter: const LatLng(-34.6, -58.4), // Buenos Aires
      cameraBounds: const LatLngBounds(
        LatLng(90.0, -100.0),
        LatLng(-90.0, 100.0),
      ),
      infiniteDrag: false,
      minZoom: 1.5,
      maxZoom: 8000.0,
      initialZoom: 4000,
    );

    if (!context.mounted) return;
    await openGameView(context, params);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => _playGame(context),
          child: const Text('Play Game'),
        ),
      ),
    );
  }
}
