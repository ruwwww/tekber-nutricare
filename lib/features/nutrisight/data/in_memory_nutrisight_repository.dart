// Dibuat oleh Fauzan Azura NRP 5026241161
import '../models/artikel.dart';
import 'artikel_dummy.dart';
import 'nutrisight_repository.dart';

// Implementasi default tanpa database (DATA_SOURCE=memory).
// `delay`/`gagal` disediakan untuk mengetes state loading & error di UI.
class InMemoryNutriSightRepository implements NutriSightRepository {
  final Duration delay;
  bool gagal;

  InMemoryNutriSightRepository({
    this.delay = Duration.zero,
    this.gagal = false,
  });

  Future<void> _tunggu() async {
    if (delay > Duration.zero) await Future.delayed(delay);
    if (gagal) throw Exception('Mode gagal diaktifkan (simulasi).');
  }

  @override
  Future<List<Artikel>> ambilArtikel({
    String? kategori,
    String cari = '',
  }) async {
    await _tunggu();
    final keyword = cari.trim().toLowerCase();
    final hasil = artikelDummy.where((a) {
      final cocokKategori = kategori == null || a.kategori == kategori;
      final cocokCari =
          keyword.isEmpty ||
          a.judul.toLowerCase().contains(keyword) ||
          a.labelKategori.toLowerCase().contains(keyword);
      return cocokKategori && cocokCari;
    }).toList();
    hasil.sort((a, b) {
      if (a.isUnggulan != b.isUnggulan) return a.isUnggulan ? -1 : 1;
      return b.tanggal.compareTo(a.tanggal);
    });
    return hasil;
  }

  @override
  Future<List<Artikel>> ambilArtikelTerkait(int artikelId) async {
    await _tunggu();
    return artikelDummy.where((a) => a.id != artikelId).toList();
  }
}
