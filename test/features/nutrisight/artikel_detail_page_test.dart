// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/app_shell.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/nutriplate/pages/nutriplate_page.dart';
import 'package:nutricare/features/nutrisight/pages/artikel_detail_page.dart';

void main() {
  testWidgets(
    'Dari tab NutriSight: buka artikel, A+ memperbesar teks, lalu ke NutriPlate',
    (tester) async {
      // Lebar 800 seperti app_entry_test: tab Food Diary di AppShell
      // overflow di font test (Ahem) kalau lebarnya 390.
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(theme: buildAppTheme(), home: const AppShell()),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('NutriSight'));
      await tester.pumpAndSettle();

      await tester.tap(
        find.text('Strategi cukupi protein tanpa boros di kantin ITS'),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ArtikelDetailPage), findsOneWidget);
      expect(find.text('Telur Rebus (2 Butir)'), findsOneWidget);
      expect(find.text('Rp500/g'), findsOneWidget);

      final paragraf = find.textContaining('Sering merasa mengantuk');
      final ukuranAwal = tester.widget<Text>(paragraf).style!.fontSize!;
      await tester.tap(find.text('A+'));
      await tester.pump();
      expect(
        tester.widget<Text>(paragraf).style!.fontSize,
        greaterThan(ukuranAwal),
      );

      // Tombol NutriPlate menutup artikel lalu pindah ke tab NutriPlate.
      final tombol = find.text('Buka NutriPlate Kantin ITS');
      await tester.scrollUntilVisible(tombol, 300);
      await tester.ensureVisible(tombol);
      await tester.pumpAndSettle();
      await tester.tap(tombol);
      await tester.pumpAndSettle();

      expect(find.byType(ArtikelDetailPage), findsNothing);
      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
      // Dibuat oleh Fabian NRP <5026241087>
      // Tab Home ditambahkan di posisi pertama, jadi NutriPlate = indeks 2.
      expect(bar.selectedIndex, 2);
      expect(find.byType(NutriPlatePage), findsOneWidget);
    },
  );
}
