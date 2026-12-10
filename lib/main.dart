import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'services/ai_chat_controller.dart';
import 'services/credit_risk_controller.dart';
import 'services/dm_automator_controller.dart';
import 'services/karobar_store.dart';
import 'services/reorder_controller.dart';
import 'services/supplier_detector_controller.dart';
import 'theme/karobar_theme.dart';

void main() {
  runApp(const KarobarApp());
}

class KarobarApp extends StatelessWidget {
  const KarobarApp({super.key, this.store, this.aiChatController});

  final KarobarStore? store;
  final AiChatController? aiChatController;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<KarobarStore>(
          create: (_) => store ?? KarobarStore(),
        ),
        ChangeNotifierProvider<DmAutomatorController>(
          create: (_) => DmAutomatorController(),
        ),
        ChangeNotifierProvider<SupplierDetectorController>(
          create: (_) => SupplierDetectorController(),
        ),
        ChangeNotifierProvider<CreditRiskController>(
          create: (_) => CreditRiskController(),
        ),
        ChangeNotifierProvider<ReorderController>(
          create: (_) => ReorderController(),
        ),
        ChangeNotifierProvider<AiChatController>(
          create: (_) => aiChatController ?? AiChatController(),
        ),
      ],
      child: MaterialApp(
        title: 'Karobaar',
        debugShowCheckedModeBanner: false,
        theme: KarobarTheme.dark(),
        themeMode: ThemeMode.dark,
        home: const KarobaarSplashScreen(nextScreen: KarobarHomeScreen()),
      ),
    );
  }
}
