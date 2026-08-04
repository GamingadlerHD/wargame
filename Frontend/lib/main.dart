import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wargame/models/geojson_models.dart';
import 'package:wargame/pages/login.dart';
import 'pages/game.dart';

final navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppRoot());
}

class AppRoot extends StatelessWidget {
  const AppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'GeoJSON World Map',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _startedLoginProcess = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _startedLoginProcess) return;
      _startedLoginProcess = true;
      Login().startLoginProcess();
    });
  }

  Future<void> _playGame(BuildContext context) async {
    final geoJsonString = await rootBundle.loadString(
      'assets/worldSimple.geojson',
    );

    final params = GameViewParams(
      gameId: 'match-123',
      geoJsonString: geoJsonString,
      initialCenter: const LatLng(-34.6, -58.4), // Buenos Aires
      cameraBounds: const LatLngBounds(
        LatLng(90.0, -180.0),
        LatLng(-90.0, 180.0),
      ),
      infiniteDrag: true,
      minZoom: 1.5,
      maxZoom: 8000.0,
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
