// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/features/profile/data/in_memory_profil_repository.dart';
import 'package:nutricare/features/profile/data/profil_repository.dart';
import 'package:nutricare/features/profile/models/profil.dart';

final _sekarang = DateTime(2026, 11, 30, 12);

InMemoryProfilRepository buatRepo() =>
    InMemoryProfilRepository(sekarang: () => _sekarang);

void main() {
  test('mapping dari query Supabase (mahasiswa + profiles + alergi)', () {
    final profil = ProfilMahasiswa.fromMap({
      'id': 'abc',
      'nrp': '5026211048',
      'prodi': 'S1 Sistem Informasi',
      'angkatan': 2021,
      'tanggal_lahir': '2004-08-14',
      'jenis_kelamin': 'L',
      'tinggi_cm': 172.0,
      'berat_kg': 64,
      'bmi': 21.6,
      'tingkat_aktivitas': 'sedang',
      'faktor_aktivitas': 1.375,
      'target_kalori': 2300,
      'target_karbo_g': 316,
      'target_protein_g': 86,
      'target_lemak_g': 77,
      'pengingat_aktif': true,
      'persetujuan_data_at': '2026-11-24T03:00:00+00:00',
      'data_tubuh_updated_at': '2026-11-24T03:00:00+00:00',
      'profiles': {'nama_lengkap': 'Raka Adiputra', 'foto_url': null},
      'user_alergi': [
        {
          'alergen': {'id': 1, 'nama': 'Kacang tanah'},
        },
      ],
      'user_penyakit': [
        {'nama_penyakit': 'Gorengan'},
      ],
    });

    expect(profil.nama, 'Raka Adiputra');
    expect(profil.namaDepan, 'Raka');
    expect(profil.bmi, 21.6);
    expect(profil.biodataLengkap, isTrue);
    expect(profil.target!.kalori, 2300);
    expect(profil.target!.proteinG, 86);
    expect(profil.namaAlergi, ['Kacang tanah']);
    expect(profil.pantangan, ['Gorengan']);
    expect(profil.usia(DateTime(2026, 11, 30)), 22);
  });

  test('baris mahasiswa baru (belum diisi) belum lengkap dan tanpa target', () {
    final profil = ProfilMahasiswa.fromMap({
      'id': 'baru',
      'nrp': '5026241999',
      'tingkat_aktivitas': 'sedang',
      'profiles': {'nama_lengkap': 'Mahasiswa Baru'},
      'user_alergi': [],
      'user_penyakit': [],
    });
    expect(profil.biodataLengkap, isFalse);
    expect(profil.bmi, isNull);
    expect(profil.target, isNull);
    expect(profil.alergi, isEmpty);
  });

  test('pengingat dipetakan dari pengingat_gizi', () {
    final p = PengingatGizi.fromMap({
      'jenis': 'makan_siang',
      'judul': 'Makan siang kantin ITS',
      'jam': '14:00:00',
      'is_aktif': true,
    });
    expect(p.jam, '14:00');
    expect(p.jamTampil, '14.00 WIB');
    expect(p.menit, 840);
  });

  test(
    'simpanBiodata mengisi data tubuh, target, alergi, dan persetujuan',
    () async {
      final repo = buatRepo();
      expect((await repo.ambilProfil()).biodataLengkap, isFalse);

      final hasil = await repo.simpanBiodata(
        BiodataInput(
          nama: '  Raka Adiputra ',
          tanggalLahir: DateTime(2004, 8, 14),
          jenisKelamin: 'L',
          tinggiCm: 172,
          beratKg: 64,
          tingkatAktivitas: 'sedang',
          alergenIds: const {1, 3},
          pantangan: const ['Gorengan'],
          persetujuan: true,
        ),
      );

      expect(hasil.nama, 'Raka Adiputra');
      expect(hasil.biodataLengkap, isTrue);
      expect(hasil.persetujuanDataAt, _sekarang);
      expect(hasil.targetKalori, 2200);
      expect(hasil.namaAlergi, ['Kacang tanah', 'Susu / laktosa']);
      expect(hasil.pantangan, ['Gorengan']);
      expect((await repo.ambilProfil()).bmi, 21.6);
    },
  );

  test('tambah dan hapus alergi (Create & Delete)', () async {
    final repo = buatRepo();
    var profil = await repo.tambahAlergi(4);
    expect(profil.namaAlergi, ['Kacang tanah', 'Seafood']);

    // Menambah dua kali tidak menggandakan.
    profil = await repo.tambahAlergi(4);
    expect(profil.alergi.length, 2);

    profil = await repo.hapusAlergi(1);
    expect(profil.namaAlergi, ['Seafood']);

    await expectLater(repo.tambahAlergi(99), throwsA(isA<ProfilException>()));
  });

  test('pantangan: tambah tanpa duplikat, kosong ditolak, hapus', () async {
    final repo = buatRepo();
    var profil = await repo.tambahPantangan(' Gorengan ');
    expect(profil.pantangan, ['Gorengan']);

    profil = await repo.tambahPantangan('gorengan');
    expect(profil.pantangan.length, 1);

    await expectLater(
      repo.tambahPantangan('  '),
      throwsA(isA<ProfilException>()),
    );

    profil = await repo.hapusPantangan('Gorengan');
    expect(profil.pantangan, isEmpty);
  });

  test('saklar pengingat tersimpan', () async {
    final repo = buatRepo();
    expect((await repo.ambilProfil()).pengingatAktif, isTrue);
    await repo.setPengingatAktif(false);
    expect((await repo.ambilProfil()).pengingatAktif, isFalse);
    expect((await repo.ambilPengingat()).length, 3);
  });

  test('daftar alergen Biodata sama dengan seed database', () async {
    final daftar = await buatRepo().ambilDaftarAlergen();
    expect(daftar.map((a) => a.nama), [
      'Kacang tanah',
      'Kacang pohon (mete)',
      'Susu / laktosa',
      'Seafood',
      'Gluten',
      'Telur',
    ]);
  });
}
