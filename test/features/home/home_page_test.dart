// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/consultation/data/in_memory_consultation_repository.dart';
import 'package:nutricare/features/home/pages/home_page.dart';
import 'package:nutricare/features/nutriplate/data/in_memory_nutriplate_repository.dart';
import 'package:nutricare/features/nutrisight/data/in_memory_nutrisight_repository.dart';
import 'package:nutricare/features/profile/data/in_memory_profil_repository.dart';
import 'package:nutricare/features/profile/models/profil.dart';
import 'package:nutricare/features/tracking/data/in_memory_nutri_track_repository.dart';

// Senin 30 Nov 2026 pukul 12.30, seperti desain.
final sekarang = DateTime(2026, 11, 30, 12, 30);

Future<void> siapkan(
  WidgetTester tester, {
  InMemoryProfilRepository? profil,
  InMemoryNutriTrackRepository? track,
  VoidCallback? onBukaNutriTrack,
  VoidCallback? onBukaNutriPlate,
  VoidCallback? onBukaDokter,
  VoidCallback? onBukaRecord,
  VoidCallback? onBukaNutriSight,
  VoidCallback? onCatatanBaru,
}) async {
  tester.view.physicalSize = const Size(800, 7000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: HomePage(
        profilRepository:
            profil ?? InMemoryProfilRepository(sekarang: () => sekarang),
        trackRepository:
            track ?? InMemoryNutriTrackRepository(sekarang: sekarang),
        nutriPlateRepository: InMemoryNutriPlateRepository(sekarang: sekarang),
        consultationRepository: InMemoryConsultationRepository(
          clock: () => sekarang,
        ),
        nutriSightRepository: InMemoryNutriSightRepository(),
        sekarang: sekarang,
        onBukaNutriTrack: onBukaNutriTrack,
        onBukaNutriPlate: onBukaNutriPlate,
        onBukaDokter: onBukaDokter,
        onBukaRecord: onBukaRecord,
        onBukaNutriSight: onBukaNutriSight,
        onCatatanBaru: onCatatanBaru,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> ketuk(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

String teksKunci(WidgetTester tester, String kunci) =>
    tester.widget<Text>(find.byKey(ValueKey(kunci))).textSpan!.toPlainText();

void main() {
  testWidgets('Read: sapaan, streak, dan ringkasan kalori', (tester) async {
    await siapkan(tester);

    expect(find.text('Senin, 30 Nov 2026'), findsOneWidget);
    expect(find.text('Halo, Raka'), findsOneWidget);
    expect(find.text('5 hari streak sehat'), findsOneWidget);
    expect(teksKunci(tester, 'home-total-kalori'), '1.280 / 2.300');
    expect(find.text('Tersisa 1.020 kkal'), findsOneWidget);
    expect(find.text('56%'), findsOneWidget);
  });

  testWidgets('pengingat gizi: siang pada pukul 12.30 memakai sisa kalori', (
    tester,
  ) async {
    var catat = false;
    await siapkan(tester, onBukaNutriTrack: () => catat = true);

    expect(find.text('PENGINGAT GIZI SIANG'), findsOneWidget);
    expect(find.textContaining('Sisa 1.020 kkal'), findsOneWidget);
    expect(find.text('14.00 WIB'), findsOneWidget);

    await ketuk(tester, find.byKey(const ValueKey('pengingat-catat')));
    expect(catat, isTrue);
  });

  testWidgets('pengingat disembunyikan bila saklar Profile dimatikan', (
    tester,
  ) async {
    final profil = InMemoryProfilRepository(sekarang: () => sekarang);
    await profil.setPengingatAktif(false);
    await siapkan(tester, profil: profil);

    expect(find.byKey(const ValueKey('kartu-pengingat')), findsNothing);
  });

  testWidgets('rekomendasi NutriPlate menyaring menu beralergen (kacang)', (
    tester,
  ) async {
    await siapkan(tester);

    expect(find.text('2 menu cocok'), findsOneWidget);
    expect(find.text('Ayam Bakar Madu Bu Siti'), findsOneWidget);
    expect(find.text('Bandeng Sambal Matah'), findsOneWidget);
    // Menu berkacang tidak boleh direkomendasikan untuk Raka.
    expect(find.text('Gado-Gado Telur & Tahu Mantap'), findsNothing);
    expect(find.text('Nasi Pecel Madiun Bu Tin'), findsNothing);
  });

  testWidgets('tanpa alergi, menu berkacang boleh muncul kembali', (
    tester,
  ) async {
    final profil = InMemoryProfilRepository(sekarang: () => sekarang);
    await profil.hapusAlergi(1);
    await siapkan(tester, profil: profil);

    // Protein tertinggi: Ayam Bakar (32 g) lalu Bandeng (28 g); menu berkacang
    // tidak lebih tinggi, jadi daftar tetap 2 menu.
    expect(find.text('2 menu cocok'), findsOneWidget);
  });

  testWidgets('tombol + mencatat menu ke Nutri Track dan menambah total', (
    tester,
  ) async {
    final track = InMemoryNutriTrackRepository(sekarang: sekarang);
    var dicatat = false;
    await siapkan(tester, track: track, onCatatanBaru: () => dicatat = true);

    final sebelum = (await track.ambilCatatan(DateTime(2026, 11, 30))).length;
    final tombol = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key as ValueKey<String>).value.startsWith('catat-menu-'),
    );
    await ketuk(tester, tombol.first);

    final sesudah = await track.ambilCatatan(DateTime(2026, 11, 30));
    expect(sesudah.length, sebelum + 1);
    final baru = sesudah.where((c) => c.menuId != null).toList();
    expect(baru.length, 1);
    expect(baru.first.sumber, 'nutriplate');
    expect(dicatat, isTrue);
    expect(teksKunci(tester, 'home-total-kalori'), isNot('1.280 / 2.300'));
  });

  testWidgets('aksi cepat memanggil callback tab', (tester) async {
    var plate = false, dokter = false, record = false;
    await siapkan(
      tester,
      onBukaNutriPlate: () => plate = true,
      onBukaDokter: () => dokter = true,
      onBukaRecord: () => record = true,
    );

    await ketuk(tester, find.byKey(const ValueKey('aksi-nutriplate')));
    await ketuk(tester, find.byKey(const ValueKey('aksi-dokter')));
    await ketuk(tester, find.byKey(const ValueKey('aksi-record')));
    expect([plate, dokter, record], [true, true, true]);
  });

  testWidgets('jadwal konsultasi: tampil jadwal terdekat atau empty state', (
    tester,
  ) async {
    await siapkan(tester);

    final ada = find.byKey(const ValueKey('konsultasi-terdekat')).evaluate();
    final kosong = find.byKey(const ValueKey('konsultasi-kosong')).evaluate();
    expect(ada.length + kosong.length, 1);
  });

  testWidgets('target belum diatur: empty state mengajak melengkapi biodata', (
    tester,
  ) async {
    final profil = InMemoryProfilRepository(
      profil: ProfilMahasiswa(
        id: 'baru',
        nama: 'Mahasiswa Baru',
        nrp: '5026241999',
        prodi: 'S1 Sistem Informasi',
      ),
      sekarang: () => sekarang,
    );
    await siapkan(tester, profil: profil);

    expect(find.text('Halo, Mahasiswa'), findsOneWidget);
    expect(find.byKey(const ValueKey('home-target-kosong')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-lengkapi-biodata')), findsOneWidget);
    expect(find.byKey(const ValueKey('home-total-kalori')), findsNothing);
  });

  testWidgets('belum ada catatan: streak kosong dan sisa = target', (
    tester,
  ) async {
    await siapkan(tester, track: InMemoryNutriTrackRepository(data: []));

    expect(find.text('Mulai streak sehatmu'), findsOneWidget);
    expect(teksKunci(tester, 'home-total-kalori'), '0 / 2.300');
    expect(find.text('Tersisa 2.300 kkal'), findsOneWidget);
  });
}
