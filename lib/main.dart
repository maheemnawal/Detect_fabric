import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const FabricDetectorApp());
}

class FabricDetectorApp extends StatelessWidget {
  const FabricDetectorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fabric Inspector',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      home: const HomeScreen(),
    );
  }

  ThemeData _buildTheme() {
    const seedColor = Color(0xFF1A1A2E);
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: seedColor,
        brightness: Brightness.dark,
        primary: const Color(0xFF00D4FF),
        secondary: const Color(0xFF7B2FFF),
        surface: const Color(0xFF0F0F1A),
        background: const Color(0xFF08080F),
      ),
      scaffoldBackgroundColor: const Color(0xFF08080F),
      fontFamily: 'monospace',
    );
  }
}