// Dibuat oleh Fauzan Azura NRP 5026241161
import '../models/artikel.dart';

// Kontrak data NutriSight. UI hanya bergantung pada interface ini,
// tidak pernah memanggil Supabase langsung.
abstract interface class NutriSightRepository {
  // Artikel aktif, unggulan lebih dulu lalu yang terbaru.
  // `kategori` = kode DB (lihat kategoriArtikelLabel), null = semua.
  Future<List<Artikel>> ambilArtikel({String? kategori, String cari = ''});

  // Artikel lain untuk bagian "Artikel terkait" di halaman detail.
  Future<List<Artikel>> ambilArtikelTerkait(int artikelId);
}
