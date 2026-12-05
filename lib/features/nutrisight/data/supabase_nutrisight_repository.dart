// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_config.dart';
import '../models/artikel.dart';
import 'nutrisight_repository.dart';

// Implementasi NutriSight untuk Supabase skema 2.0 (tabel artikel & artikel_menu).
class SupabaseNutriSightRepository implements NutriSightRepository {
  final SupabaseClient _client;

  SupabaseNutriSightRepository({SupabaseClient? client})
    : _client = client ?? supabase;

  static const _kolom =
      '*, penulis:profiles(nama_lengkap), '
      'peninjau:ahli_gizi(gelar, profiles(nama_lengkap)), '
      'artikel_menu(urutan, menus(nama, harga, kalori, protein_g, stan(nama)))';

  @override
  Future<List<Artikel>> ambilArtikel({
    String? kategori,
    String cari = '',
  }) async {
    var query = _client.from('artikel').select(_kolom).eq('is_active', true);
    if (kategori != null) query = query.eq('kategori', kategori);
    if (cari.trim().isNotEmpty) {
      query = query.ilike('judul', '%${cari.trim()}%');
    }

    final data = await query
        .order('is_unggulan', ascending: false)
        .order('terbit_at', ascending: false);
    return data.map(Artikel.fromMap).toList();
  }

  @override
  Future<List<Artikel>> ambilArtikelTerkait(int artikelId) async {
    final data = await _client
        .from('artikel')
        .select(_kolom)
        .eq('is_active', true)
        .neq('id', artikelId)
        .order('terbit_at', ascending: false)
        .limit(5);
    return data.map(Artikel.fromMap).toList();
  }
}
