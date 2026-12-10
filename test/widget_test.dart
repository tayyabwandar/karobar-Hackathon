import 'package:flutter_test/flutter_test.dart';
import 'package:karobar/main.dart';
import 'package:karobar/screens/home_screen.dart';
import 'package:karobar/screens/splash_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Karobaar splash screen renders Urdu content and navigates home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KarobarApp());

    // Splash screen is shown initially with RTL Urdu text.
    expect(find.byType(KarobaarSplashScreen), findsOneWidget);
    expect(find.text('کاروبار'), findsOneWidget);
    expect(find.text('آپ کے کاروبار کا ڈیجیٹل ساتھی'), findsOneWidget);
    expect(find.text('خوش آمدید'), findsOneWidget);

    final directionality = tester.widget<Directionality>(
      find
          .descendant(
            of: find.byType(KarobaarSplashScreen),
            matching: find.byType(Directionality),
          )
          .first,
    );
    expect(directionality.textDirection, TextDirection.rtl);

    // Advance partway through the staggered animation.
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.byType(KarobaarSplashScreen), findsOneWidget);

    // Advance past the 3200ms splash duration and the 600ms route transition.
    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.byType(KarobarHomeScreen), findsOneWidget);
    expect(find.text('کاروبار میں خوش آمدید'), findsOneWidget);

    // Tapping the replay button brings back the animated splash screen.
    await tester.tap(find.text('سپلیش اینیمیشن دوبارہ دیکھیں'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(KarobaarSplashScreen), findsOneWidget);
  });
}
