// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/features/nutrisight/models/artikel.dart';

// Tes mapping Artikel dari Map yang bentuknya sama dengan respons Supabase
// skema 2.0. Tidak menghubungi database.
void main() {
  test('Artikel.fromMap: penulis, peninjau, ringkasan kilat, isi, menu', () {
    final artikel = Artikel.fromMap({
      'id': 7,
      'judul': 'Strategi cukupi protein',
      'kategori': 'protein_hemat',
      'ringkasan': 'Ringkas',
      'ringkasan_kilat':
          'Target harian: Minimal 55 g protein\nTanpa judul poin ini',
      'isi': 'Paragraf satu.\n\nParagraf dua.\n',
      'gambar_url': 'https://contoh.test/protein.jpg',
      'is_unggulan': true,
      'menit_baca': 4,
      'terbit_at': '2026-11-30T03:00:00+00:00',
      'penulis': {'nama_lengkap': 'M Erfan Zidni'},
      'peninjau': {
        'gelar': 'Sp.GK',
        'profiles': {'nama_lengkap': 'dr. Sari Wulandari'},
      },
      'artikel_menu': [
        {
          'urutan': 2,
          'menus': {
            'nama': 'Ayam Bakar Madu',
            'harga': 18000,
            'kalori': 310.0,
            'protein_g': 32.0,
            'stan': {'nama': 'Stan 04 Bu Siti'},
          },
        },
        {
          'urutan': 1,
          'menus': {
            'nama': 'Telur Rebus',
            'harga': 6000,
            'kalori': 155.0,
            'protein_g': 12.0,
            'stan': {'nama': 'Stan 08 Bu Lin'},
          },
        },
      ],
    });

    expect(artikel.labelKategori, 'Protein hemat');
    expect(artikel.penulis, 'M Erfan Zidni');
    expect(artikel.peninjau, 'dr. Sari Wulandari, Sp.GK');
    expect(artikel.isUnggulan, isTrue);
    expect(artikel.sampul, 'https://contoh.test/protein.jpg');
    expect(artikel.paragraf, ['Paragraf satu.', 'Paragraf dua.']);
    expect(artikel.ringkasan.first.judul, 'Target harian:');
    expect(artikel.ringkasan.first.isi, 'Minimal 55 g protein');
    expect(artikel.ringkasan.last.judul, '');
    expect(artikel.daftarMenu.map((m) => m.nama), [
      'Telur Rebus',
      'Ayam Bakar Madu',
    ]);
    expect(artikel.daftarMenu.first.biayaPerGram, 500);
  });

  test('Artikel.fromMap: peninjau & penulis kosong tetap aman', () {
    final artikel = Artikel.fromMap({
      'id': 8,
      'judul': 'Tanpa relasi',
      'kategori': 'olahraga',
      'isi': 'Isi',
      'terbit_at': '2026-12-01T00:00:00Z',
    });

    expect(artikel.penulis, 'Tim NutriCare');
    expect(artikel.peninjau, 'Ahli Gizi NutriCare');
    expect(artikel.ringkasan, isEmpty);
    expect(artikel.daftarMenu, isEmpty);
    expect(artikel.sampul, '');
  });
}
