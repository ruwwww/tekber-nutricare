// Dibuat oleh Fabian NRP <5026241087>
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/format.dart';
import '../../../core/supabase_config.dart';
import '../models/profil.dart';
import 'profil_repository.dart';

// Implementasi Biodata / Profil untuk Supabase skema 2.0
// (profiles, mahasiswa, alergen, user_alergi, user_penyakit, pengingat_gizi).
// Semua tabel dilindungi RLS: hanya baris milik auth.uid() yang bisa diubah.
class SupabaseProfilRepository implements ProfilRepository {
  final SupabaseClient _client;

  SupabaseProfilRepository({SupabaseClient? client})
    : _client = client ?? supabase;

  static const _kolom =
      '*, profiles(nama_lengkap, foto_url), '
      'user_alergi(alergen(id, nama)), user_penyakit(nama_penyakit)';

  String get _uid {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const ProfilException('Sesi habis. Silakan masuk lagi.');
    }
    return id;
  }

  Never _gagal(PostgrestException e) =>
      throw ProfilException('Gagal memproses data: ${e.message}');

  @override
  Future<ProfilMahasiswa> ambilProfil() async {
    try {
      final row = await _client
          .from('mahasiswa')
          .select(_kolom)
          .eq('id', _uid)
          .single();
      return ProfilMahasiswa.fromMap(row);
    } on PostgrestException catch (e) {
      _gagal(e);
    }
  }

  @override
  Future<List<Alergen>> ambilDaftarAlergen() async {
    try {
      final data = await _client
          .from('alergen')
          .select('id, nama')
          .eq('tampil_di_biodata', true)
          .order('id', ascending: true);
      return data.map(Alergen.fromMap).toList();
    } on PostgrestException catch (e) {
      _gagal(e);
    }
  }

  @override
  Future<ProfilMahasiswa> simpanBiodata(BiodataInput input) async {
    final uid = _uid;
    final sekarang = DateTime.now();
    final target = input.hitungTarget(sekarang);
    final stempel = sekarang.toUtc().toIso8601String();
    try {
      await _client
          .from('profiles')
          .update({'nama_lengkap': input.nama.trim()})
          .eq('id', uid);

      // bmi adalah kolom generated: jangan dikirim.
      await _client
          .from('mahasiswa')
          .update({
            'tanggal_lahir': formatTanggalDb(input.tanggalLahir),
            'jenis_kelamin': input.jenisKelamin,
            'tinggi_cm': input.tinggiCm,
            'berat_kg': input.beratKg,
            'tingkat_aktivitas': input.tingkatAktivitas,
            'faktor_aktivitas': _faktor(input.tingkatAktivitas),
            'target_kalori': target.kalori,
            'target_karbo_g': target.karboG,
            'target_protein_g': target.proteinG,
            'target_lemak_g': target.lemakG,
            if (input.persetujuan) 'persetujuan_data_at': stempel,
            'data_tubuh_updated_at': stempel,
          })
          .eq('id', uid);

      // Ganti seluruh alergi & pantangan dengan pilihan di form.
      await _client.from('user_alergi').delete().eq('mahasiswa_id', uid);
      if (input.alergenIds.isNotEmpty) {
        await _client.from('user_alergi').insert([
          for (final id in input.alergenIds)
            {'mahasiswa_id': uid, 'alergen_id': id},
        ]);
      }

      await _client.from('user_penyakit').delete().eq('mahasiswa_id', uid);
      if (input.pantangan.isNotEmpty) {
        await _client.from('user_penyakit').insert([
          for (final nama in input.pantangan)
            {'mahasiswa_id': uid, 'nama_penyakit': nama},
        ]);
      }
    } on PostgrestException catch (e) {
      _gagal(e);
    }
    return ambilProfil();
  }

  // Nilai sama dengan faktorAktivitasPerTingkat di gizi_calculator.dart.
  double _faktor(String tingkat) => switch (tingkat) {
    'ringan' => 1.2,
    'aktif' => 1.55,
    'sangat_aktif' => 1.725,
    _ => 1.375,
  };

  @override
  Future<ProfilMahasiswa> tambahAlergi(int alergenId) async {
    try {
      await _client.from('user_alergi').upsert({
        'mahasiswa_id': _uid,
        'alergen_id': alergenId,
      }, onConflict: 'mahasiswa_id,alergen_id');
    } on PostgrestException catch (e) {
      _gagal(e);
    }
    return ambilProfil();
  }

  @override
  Future<ProfilMahasiswa> hapusAlergi(int alergenId) async {
    try {
      await _client
          .from('user_alergi')
          .delete()
          .eq('mahasiswa_id', _uid)
          .eq('alergen_id', alergenId);
    } on PostgrestException catch (e) {
      _gagal(e);
    }
    return ambilProfil();
  }

  @override
  Future<ProfilMahasiswa> tambahPantangan(String nama) async {
    final bersih = nama.trim();
    if (bersih.isEmpty) {
      throw const ProfilException('Nama pantangan tidak boleh kosong.');
    }
    try {
      await _client.from('user_penyakit').upsert({
        'mahasiswa_id': _uid,
        'nama_penyakit': bersih,
      }, onConflict: 'mahasiswa_id,nama_penyakit');
    } on PostgrestException catch (e) {
      _gagal(e);
    }
    return ambilProfil();
  }

  @override
  Future<ProfilMahasiswa> hapusPantangan(String nama) async {
    try {
      await _client
          .from('user_penyakit')
          .delete()
          .eq('mahasiswa_id', _uid)
          .eq('nama_penyakit', nama);
    } on PostgrestException catch (e) {
      _gagal(e);
    }
    return ambilProfil();
  }

  @override
  Future<List<PengingatGizi>> ambilPengingat() async {
    try {
      final data = await _client
          .from('pengingat_gizi')
          .select()
          .eq('mahasiswa_id', _uid)
          .order('jam', ascending: true);
      return data.map(PengingatGizi.fromMap).toList();
    } on PostgrestException catch (e) {
      _gagal(e);
    }
  }

  @override
  Future<void> setPengingatAktif(bool aktif) async {
    try {
      await _client
          .from('mahasiswa')
          .update({'pengingat_aktif': aktif})
          .eq('id', _uid);
    } on PostgrestException catch (e) {
      _gagal(e);
    }
  }
}
