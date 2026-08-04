import 'package:flutter/material.dart';
import 'package:wargame/pages/login.dart';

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

/// This is now just an auth gate: it does not show any app content itself.
/// It checks whether the user is already logged in and, if not, kicks off
/// the login/registration flow. Once we know the user is authenticated
/// (either they already had a session, or they just finished logging in),
/// [Login] takes care of opening the real app content (currently
/// [MenuPage], see pages/menu.dart), replacing this screen in the stack.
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

  @override
  Widget build(BuildContext context) {
    // Nothing to show here anymore besides a loading state while we
    // figure out whether the user needs to log in or can go straight in.
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
