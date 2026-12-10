import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const KarobarApp());
}

class KarobarApp extends StatelessWidget {
  const KarobarApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'کاروبار',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0A3D2E),
          primary: const Color(0xFF0A3D2E),
          secondary: const Color(0xFFD4AF37),
        ),
        useMaterial3: true,
      ),
      home: const KarobaarSplashScreen(nextScreen: KarobarHomeScreen()),
    );
  }
}
