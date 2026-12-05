// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/demo_session.dart';
import '../../../core/format.dart';
import '../../../core/supabase_config.dart';
import 'promo_repository.dart';

// Implementasi Promo E-Book untuk Supabase skema 2.0 (tabel promo & klaim_ebook).
class SupabasePromoRepository implements PromoRepository {
  final SupabaseClient _client;
  final DemoSession session;

  SupabasePromoRepository({SupabaseClient? client, this.session = demoSession})
    : _client = client ?? supabase;

  String get _userId => _client.auth.currentUser?.id ?? session.userId;

  // Promo aktif yang sedang berjalan hari ini.
  Future<int> _promoAktifId() async {
    final hariIni = formatTanggalDb(DateTime.now());
    final data = await _client
        .from('promo')
        .select('id')
        .eq('is_active', true)
        .lte('mulai', hariIni)
        .gte('selesai', hariIni)
        .order('mulai', ascending: false)
        .limit(1);
    if (data.isEmpty) throw Exception('Belum ada promo e-book yang aktif.');
    return (data.first['id'] as num).toInt();
  }

  @override
  Future<bool> sudahKlaim() async {
    final promoId = await _promoAktifId();
    final data = await _client
        .from('klaim_ebook')
        .select('id')
        .eq('mahasiswa_id', _userId)
        .eq('promo_id', promoId)
        .limit(1);
    return data.isNotEmpty;
  }

  @override
  Future<bool> klaim() async {
    final promoId = await _promoAktifId();
    try {
      await _client.from('klaim_ebook').insert({
        'mahasiswa_id': _userId,
        'promo_id': promoId,
      });
      return true;
    } on PostgrestException catch (e) {
      // 23505 = unique violation (uq_klaim): sudah pernah klaim.
      if (e.code == '23505') return false;
      rethrow;
    }
  }
}
