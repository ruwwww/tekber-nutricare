// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/consultation/data/in_memory_consultation_repository.dart';
import 'package:nutricare/features/profile/data/in_memory_profil_repository.dart';
import 'package:nutricare/features/profile/models/profil.dart';
import 'package:nutricare/features/profile/pages/biodata_page.dart';
import 'package:nutricare/features/profile/pages/profile_page.dart';
import 'package:nutricare/features/promo/data/in_memory_promo_repository.dart';
import 'package:nutricare/features/tracking/data/in_memory_nutri_track_repository.dart';

// Senin 30 Nov 2026, seperti desain.
final hariIni = DateTime(2026, 11, 30, 15);

Future<void> siapkan(
  WidgetTester tester,
  InMemoryProfilRepository repo, {
  void Function(BuildContext context)? onKeluar,
}) async {
  tester.view.physicalSize = const Size(800, 7000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: ProfilePage(
        repository: repo,
        trackRepository: InMemoryNutriTrackRepository(sekarang: hariIni),
        consultationRepository: InMemoryConsultationRepository(
          clock: () => hariIni,
        ),
        promoRepository: InMemoryPromoRepository(),
        hariIni: hariIni,
        onKeluar: onKeluar,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

InMemoryProfilRepository buatRepo({ProfilMahasiswa? profil}) =>
    InMemoryProfilRepository(profil: profil, sekarang: () => hariIni);

Future<void> ketuk(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Read: identitas, BMI, target, streak, dan alergi', (
    tester,
  ) async {
    await siapkan(tester, buatRepo());

    expect(find.byKey(const ValueKey('profil-nama')), findsOneWidget);
    expect(find.text('Raka Adiputra'), findsOneWidget);
    expect(find.text('NRP 5026211048'), findsOneWidget);
    expect(find.text('S1 Sistem Informasi · Angkatan 2021'), findsOneWidget);

    expect(find.text('172'), findsOneWidget);
    expect(find.text('64'), findsOneWidget);
    expect(find.text('22'), findsOneWidget);
    expect(find.text('21,6'), findsOneWidget);
    expect(find.text('Normal (Ideal)'), findsOneWidget);
    expect(find.textContaining('Update: 24 Nov'), findsOneWidget);

    expect(find.text('2.300'), findsOneWidget);
    expect(find.text('316 g (1.264 kkal)'), findsOneWidget);

    expect(find.text('5 hari beruntun'), findsOneWidget);
    expect(find.text('Alergi Kacang tanah'), findsOneWidget);
    expect(find.text('Jadwal pengingat gizi'), findsOneWidget);
    expect(find.text('10.00 WIB'), findsOneWidget);
    expect(find.text('Dokumen medis & E-Book'), findsOneWidget);
  });

  testWidgets('streak: hari ini (Senin) bertanda centang', (tester) async {
    await siapkan(tester, buatRepo());

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('hari-1')),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsOneWidget,
    );
    // Selasa belum datang: tidak ada centang.
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('hari-2')),
        matching: find.byIcon(Icons.check_rounded),
      ),
      findsNothing,
    );
  });

  testWidgets('Delete: hapus alergi lewat dialog konfirmasi', (tester) async {
    final repo = buatRepo();
    await siapkan(tester, repo);

    await tester.ensureVisible(find.byKey(const ValueKey('chip-alergi-1')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('chip-alergi-1')),
        matching: find.byTooltip('Hapus'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hapus alergi?'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('chip-alergi-1')), findsNothing);
    expect(find.byKey(const ValueKey('filter-kosong')), findsOneWidget);
    expect((await repo.ambilProfil()).alergi, isEmpty);
  });

  testWidgets('Delete dibatalkan: alergi tetap ada', (tester) async {
    final repo = buatRepo();
    await siapkan(tester, repo);

    await tester.ensureVisible(find.byKey(const ValueKey('chip-alergi-1')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('chip-alergi-1')),
        matching: find.byTooltip('Hapus'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('chip-alergi-1')), findsOneWidget);
    expect((await repo.ambilProfil()).alergi.length, 1);
  });

  testWidgets('Create: tambah alergen dari daftar dan pantangan sendiri', (
    tester,
  ) async {
    final repo = buatRepo();
    await siapkan(tester, repo);

    await ketuk(tester, find.byKey(const ValueKey('tombol-tambah-filter')));
    // Kacang tanah sudah dipilih, jadi tidak ada di daftar.
    expect(find.byKey(const ValueKey('tambah-alergen-1')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('tambah-alergen-3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chip-alergi-3')), findsOneWidget);
    expect(find.text('Alergi Susu / laktosa'), findsOneWidget);

    await ketuk(tester, find.byKey(const ValueKey('tombol-tambah-filter')));
    await tester.tap(find.byKey(const ValueKey('tambah-pantangan-lain')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('field-pantangan')),
      'Gorengan',
    );
    await tester.tap(find.byKey(const ValueKey('tombol-tambah-pantangan')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('chip-pantangan-Gorengan')),
      findsOneWidget,
    );
    expect((await repo.ambilProfil()).pantangan, ['Gorengan']);
  });

  testWidgets('Update: saklar pengingat gizi', (tester) async {
    final repo = buatRepo();
    await siapkan(tester, repo);

    expect(find.textContaining('Notifikasi lokal'), findsOneWidget);
    await ketuk(tester, find.byKey(const ValueKey('switch-pengingat')));

    expect(find.textContaining('Pengingat dimatikan'), findsOneWidget);
    expect((await repo.ambilProfil()).pengingatAktif, isFalse);
  });

  testWidgets('Update: tombol edit membuka Biodata mode edit', (tester) async {
    await siapkan(tester, buatRepo());

    await ketuk(tester, find.byKey(const ValueKey('tombol-edit-profil')));
    expect(find.byType(BiodataPage), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsOneWidget);
  });

  testWidgets('keluar meminta konfirmasi lalu memanggil logout', (
    tester,
  ) async {
    var keluar = false;
    await siapkan(tester, buatRepo(), onKeluar: (_) => keluar = true);

    await ketuk(tester, find.byKey(const ValueKey('tombol-keluar')));
    expect(find.text('Keluar dari akun?'), findsOneWidget);
    expect(keluar, isFalse);

    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(keluar, isTrue);
  });

  testWidgets('data tubuh dan target kosong menampilkan empty state', (
    tester,
  ) async {
    final kosong = ProfilMahasiswa(
      id: 'baru',
      nama: 'Mahasiswa Baru',
      nrp: '5026241999',
    );
    await siapkan(tester, buatRepo(profil: kosong));

    expect(find.byKey(const ValueKey('tubuh-kosong')), findsOneWidget);
    expect(find.byKey(const ValueKey('target-kosong')), findsOneWidget);
    expect(find.byKey(const ValueKey('filter-kosong')), findsOneWidget);
    expect(find.text('Lengkapi biodata'), findsNWidgets(2));
  });
}
