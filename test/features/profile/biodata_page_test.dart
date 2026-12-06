// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/core/theme.dart';
import 'package:nutricare/features/profile/data/in_memory_profil_repository.dart';
import 'package:nutricare/features/profile/models/profil.dart';
import 'package:nutricare/features/profile/pages/biodata_page.dart';

final hariIni = DateTime(2026, 11, 30, 12);

InMemoryProfilRepository buatRepo({ProfilMahasiswa? profil}) =>
    InMemoryProfilRepository(profil: profil, sekarang: () => hariIni);

Future<void> siapkan(
  WidgetTester tester,
  InMemoryProfilRepository repo, {
  void Function(BuildContext context)? onSelesai,
  bool modeEdit = false,
}) async {
  // Lebar 800 seperti test lain (font Ahem di test lebih lebar); tinggi besar
  // supaya seluruh isi ListView ikut dibangun.
  tester.view.physicalSize = const Size(800, 6000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: BiodataPage(
        repository: repo,
        hariIni: hariIni,
        onSelesai: onSelesai,
        modeEdit: modeEdit,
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

void main() {
  testWidgets('menampilkan form terisi, BMI, faktor, dan estimasi target', (
    tester,
  ) async {
    await siapkan(tester, buatRepo());

    expect(find.text('Profil fisik & target gizi'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Raka Adiputra'), findsOneWidget);
    expect(find.text('14 Agustus 2004'), findsOneWidget);
    expect(find.text('22 tahun'), findsOneWidget);
    expect(find.textContaining('BMI 21,6'), findsOneWidget);
    expect(find.text('Faktor 1.375'), findsOneWidget);
    // 1610 x 1,375 = 2213,75 -> dibulatkan 2.200 kkal.
    expect(find.byKey(const ValueKey('estimasi-kalori')), findsOneWidget);
    expect(find.text('2.200'), findsOneWidget);
    expect(find.text('Kacang tanah'), findsOneWidget);
    expect(find.textContaining('NutriPlate Terproteksi'), findsOneWidget);
  });

  testWidgets('Update: simpan ditolak tanpa persetujuan, lalu berhasil', (
    tester,
  ) async {
    final repo = buatRepo();
    var selesai = false;
    await siapkan(tester, repo, onSelesai: (_) => selesai = true);

    await ketuk(tester, find.byKey(const ValueKey('tombol-simpan')));
    expect(find.text('Persetujuan data wajib dicentang'), findsOneWidget);
    expect(selesai, isFalse);
    expect((await repo.ambilProfil()).persetujuanDataAt, isNull);

    await ketuk(tester, find.byKey(const ValueKey('cek-persetujuan')));
    await ketuk(tester, find.byKey(const ValueKey('tombol-simpan')));

    expect(selesai, isTrue);
    final tersimpan = await repo.ambilProfil();
    expect(tersimpan.biodataLengkap, isTrue);
    expect(tersimpan.targetKalori, 2200);
    expect(tersimpan.namaAlergi, ['Kacang tanah']);
  });

  testWidgets('ubah aktivitas menghitung ulang faktor dan target', (
    tester,
  ) async {
    await siapkan(tester, buatRepo());

    await ketuk(tester, find.byKey(const ValueKey('ubah-aktivitas')));
    await ketuk(tester, find.byKey(const ValueKey('aktivitas-aktif')));

    expect(find.text('Faktor 1.55'), findsOneWidget);
    // 1610 x 1,55 = 2495,5 -> 2.500 kkal.
    expect(find.text('2.500'), findsOneWidget);
  });

  testWidgets('BMI dan estimasi ikut berubah saat berat diedit', (
    tester,
  ) async {
    await siapkan(tester, buatRepo());

    await tester.enterText(find.byKey(const ValueKey('field-berat')), '80');
    await tester.pumpAndSettle();
    // 80 / 1,72^2 = 27,0 -> Berlebih.
    expect(find.textContaining('BMI 27'), findsOneWidget);
    expect(find.textContaining('Berlebih'), findsWidgets);
  });

  testWidgets('alergi: pilih chip dan tambah pantangan sendiri', (
    tester,
  ) async {
    final repo = buatRepo();
    await siapkan(tester, repo);

    await ketuk(tester, find.byKey(const ValueKey('alergen-3')));
    expect(find.textContaining('Kacang tanah, Susu / laktosa'), findsOneWidget);

    await ketuk(tester, find.byKey(const ValueKey('tombol-tambah-alergi')));
    await tester.enterText(
      find.byKey(const ValueKey('field-pantangan')),
      'Gorengan',
    );
    await tester.tap(find.byKey(const ValueKey('tombol-tambah-pantangan')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pantangan-Gorengan')), findsOneWidget);

    // Hapus pantangan lewat ikon hapus pada chip.
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('pantangan-Gorengan')),
        matching: find.byTooltip('Hapus'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('pantangan-Gorengan')), findsNothing);
  });

  testWidgets('data kosong: tampil empty state dan validasi', (tester) async {
    final kosong = ProfilMahasiswa(
      id: 'baru',
      nama: 'Mahasiswa Baru',
      nrp: '5026241999',
    );
    await siapkan(tester, buatRepo(profil: kosong));

    expect(find.byKey(const ValueKey('estimasi-kosong')), findsOneWidget);
    expect(find.byKey(const ValueKey('bmi-kosong')), findsOneWidget);
    expect(find.textContaining('Belum ada alergi dipilih'), findsOneWidget);

    await ketuk(tester, find.byKey(const ValueKey('tombol-simpan')));
    expect(find.text('Isi tinggi badan'), findsOneWidget);
    expect(find.text('Isi berat badan'), findsOneWidget);
    expect(find.text('Tanggal lahir wajib diisi'), findsOneWidget);
    expect(find.text('Pilih jenis kelamin'), findsOneWidget);
  });

  testWidgets('batas tinggi dan berat divalidasi', (tester) async {
    await siapkan(tester, buatRepo());

    await tester.enterText(find.byKey(const ValueKey('field-tinggi')), '90');
    await tester.enterText(find.byKey(const ValueKey('field-berat')), '400');
    await ketuk(tester, find.byKey(const ValueKey('tombol-simpan')));
    expect(find.text('Tinggi 100-250 cm'), findsOneWidget);
    expect(find.text('Berat 20-300 kg'), findsOneWidget);
  });

  testWidgets('pengguna lama (biodata lengkap) langsung dilewati', (
    tester,
  ) async {
    final lengkap = ProfilMahasiswa(
      id: 'lama',
      nama: 'Pengguna Lama',
      nrp: '5026211000',
      tanggalLahir: DateTime(2003, 1, 1),
      jenisKelamin: 'P',
      tinggiCm: 160,
      beratKg: 52,
      persetujuanDataAt: DateTime(2026, 11, 1),
    );
    var selesai = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: BiodataPage(
          repository: buatRepo(profil: lengkap),
          hariIni: hariIni,
          onSelesai: (_) => selesai = true,
        ),
      ),
    );
    // Tanpa pumpAndSettle: layar tetap memuat sampai diganti AppShell.
    await tester.pump();
    await tester.pump();
    expect(selesai, isTrue);
  });

  testWidgets('mode edit: simpan menutup halaman dengan hasil true', (
    tester,
  ) async {
    final repo = buatRepo();
    bool? hasil;
    tester.view.physicalSize = const Size(800, 6000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  hasil = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) => BiodataPage(
                        repository: repo,
                        hariIni: hariIni,
                        modeEdit: true,
                      ),
                    ),
                  );
                },
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    expect(find.text('Edit profil'), findsWidgets);
    await ketuk(tester, find.byKey(const ValueKey('cek-persetujuan')));
    expect(find.text('Simpan perubahan'), findsOneWidget);
    await ketuk(tester, find.byKey(const ValueKey('tombol-simpan')));

    expect(hasil, isTrue);
    expect(find.byType(BiodataPage), findsNothing);
  });
}
