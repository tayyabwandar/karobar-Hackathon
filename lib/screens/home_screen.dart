import 'package:material_ui/material_ui.dart';

import 'splash_screen.dart';

/// Main landing screen shown after [KarobaarSplashScreen] completes.
class KarobarHomeScreen extends StatelessWidget {
  const KarobarHomeScreen({super.key});

  static const _emeraldPrimary = Color(0xFF0A3D2E);
  static const _goldAccent = Color(0xFFD4AF37);
  static const _surfaceCream = Color(0xFFFAF8F3);

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _surfaceCream,
        appBar: AppBar(
          backgroundColor: _emeraldPrimary,
          foregroundColor: Colors.white,
          centerTitle: true,
          title: const Text(
            'کاروبار',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: _emeraldPrimary,
                    shape: BoxShape.circle,
                    border: Border.all(color: _goldAccent, width: 2.5),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: _goldAccent,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'کاروبار میں خوش آمدید',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: _emeraldPrimary,
                  ),
                ),
                const SizedBox(height: 10),
                const Text(
                  'آپ کے کاروبار کا ڈیجیٹل ساتھی تیار ہے۔',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF475B53),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 28),
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: _emeraldPrimary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(
                        builder: (_) => const KarobaarSplashScreen(
                          nextScreen: KarobarHomeScreen(),
                        ),
                      ),
                    );
                  },
                  icon: const Icon(Icons.replay_rounded, color: _goldAccent),
                  label: const Text(
                    'سپلیش اینیمیشن دوبارہ دیکھیں',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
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
