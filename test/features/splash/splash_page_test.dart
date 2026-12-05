// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/splash/pages/splash_page.dart';

Widget app(Widget home) => MaterialApp(theme: buildAppTheme(), home: home);

void main() {
  testWidgets('Splash pindah ke halaman berikutnya setelah animasi', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(SplashPage(nextPage: (context) => const Text('Halaman Login'))),
    );
    expect(find.byType(SplashPage), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1200)); // animasi logo
    await tester.pump(const Duration(milliseconds: 1000)); // tahan
    await tester.pumpAndSettle(); // transisi fade

    expect(find.text('Halaman Login'), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });
}
