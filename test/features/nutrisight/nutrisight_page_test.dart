// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/nutrisight/data/in_memory_nutrisight_repository.dart';
import 'package:nutricare/features/nutrisight/pages/nutrisight_page.dart';
import 'package:nutricare/features/promo/data/in_memory_promo_repository.dart';

Widget app({InMemoryNutriSightRepository? repository}) => MaterialApp(
  theme: buildAppTheme(),
  home: NutriSightPage(
    repository: repository ?? InMemoryNutriSightRepository(),
    promoRepository: InMemoryPromoRepository(),
  ),
);

void main() {
  testWidgets('Daftar NutriSight bisa difilter per kategori', (tester) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Nutrisight'), findsWidgets);
    expect(
      find.text('Strategi cukupi protein tanpa boros di kantin ITS'),
      findsOneWidget,
    );
    expect(find.text('Artikel terbaru'), findsOneWidget);

    // Chip "Alergi" bisa di luar layar, jadi scroll list chip dulu.
    final chipAlergi = find.byKey(const ValueKey('chip-alergi'));
    await tester.scrollUntilVisible(
      chipAlergi,
      100,
      scrollable: find.descendant(
        of: find.byKey(const ValueKey('kategori-chips')),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.ensureVisible(chipAlergi);
    await tester.pumpAndSettle();
    await tester.tap(chipAlergi);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Mengenali alergi laktosa & alternatif susu ramah kantong anak kos',
      ),
      findsOneWidget,
    );
    expect(
      find.text('Strategi cukupi protein tanpa boros di kantin ITS'),
      findsNothing,
    );
  });

  testWidgets('Pencarian tanpa hasil menampilkan state kosong', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();

    expect(find.text('Belum ada artikel'), findsOneWidget);
  });

  testWidgets('Gagal memuat menampilkan error dan bisa coba lagi', (
    tester,
  ) async {
    final repo = InMemoryNutriSightRepository(gagal: true);
    await tester.pumpWidget(app(repository: repo));
    await tester.pumpAndSettle();

    expect(find.textContaining('Gagal memuat artikel'), findsOneWidget);

    repo.gagal = false;
    await tester.tap(find.text('Coba Lagi'));
    await tester.pumpAndSettle();

    expect(
      find.text('Strategi cukupi protein tanpa boros di kantin ITS'),
      findsOneWidget,
    );
  });
}
