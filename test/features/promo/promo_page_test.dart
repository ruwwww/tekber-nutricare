// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/promo/data/in_memory_promo_repository.dart';
import 'package:nutricare/features/promo/data/promo_repository.dart';
import 'package:nutricare/features/promo/pages/promo_page.dart';

class _PromoGagal implements PromoRepository {
  @override
  Future<bool> sudahKlaim() async => false;

  @override
  Future<bool> klaim() async =>
      throw Exception('Belum ada promo e-book yang aktif.');
}

Widget app(PromoRepository repository) => MaterialApp(
  theme: buildAppTheme(),
  home: PromoPage(repository: repository),
);

Future<void> tapKlaim(WidgetTester tester) async {
  final tombol = find.text('Klaim E-Book & reservasi Ahli Gizi');
  await tester.scrollUntilVisible(tombol, 300);
  await tester.ensureVisible(tombol);
  await tester.pumpAndSettle();
  await tester.tap(tombol);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Klaim promo e-book hanya bisa sekali', (tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final repo = InMemoryPromoRepository();
    await tester.pumpWidget(app(repo));
    await tester.pumpAndSettle();

    await tapKlaim(tester);

    expect(find.text('E-Book berhasil diklaim'), findsOneWidget);
    await tester.tap(find.text('Nanti saja'));
    await tester.pumpAndSettle();

    expect(find.text('E-Book sudah diklaim'), findsOneWidget);
    expect(await repo.sudahKlaim(), isTrue);
    expect(await repo.klaim(), isFalse);
  });

  testWidgets('Klaim gagal menampilkan pesan error', (tester) async {
    tester.view.physicalSize = const Size(390, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(app(_PromoGagal()));
    await tester.pumpAndSettle();

    await tapKlaim(tester);

    expect(
      find.text('Klaim gagal: Belum ada promo e-book yang aktif.'),
      findsOneWidget,
    );
    expect(find.text('Klaim E-Book & reservasi Ahli Gizi'), findsOneWidget);
  });
}
