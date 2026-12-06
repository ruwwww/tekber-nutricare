// Dibuat oleh Fabian NRP <5026241087>
import '../models/profil.dart';

// Kontrak data Biodata, Profile Page, dan Home (tabel profiles, mahasiswa,
// alergen, user_alergi, user_penyakit, pengingat_gizi). UI hanya bergantung
// pada interface ini, tidak pernah memanggil Supabase langsung.
//
// CRUD: Create/Update (simpanBiodata), Read (ambilProfil), Update (saklar
// pengingat), Delete (hapusAlergi / hapusPantangan).
abstract interface class ProfilRepository {
  Future<ProfilMahasiswa> ambilProfil();

  // Alergen yang tampil di form Biodata (alergen.tampil_di_biodata = true).
  Future<List<Alergen>> ambilDaftarAlergen();

  // Mengisi/memperbarui biodata: profiles.nama_lengkap, kolom mahasiswa, target
  // gizi, serta mengganti seluruh user_alergi dan user_penyakit.
  // Baris mahasiswa sudah dibuat trigger saat registrasi, jadi ini UPDATE.
  Future<ProfilMahasiswa> simpanBiodata(BiodataInput input);

  Future<ProfilMahasiswa> tambahAlergi(int alergenId);

  Future<ProfilMahasiswa> hapusAlergi(int alergenId);

  Future<ProfilMahasiswa> tambahPantangan(String nama);

  Future<ProfilMahasiswa> hapusPantangan(String nama);

  Future<List<PengingatGizi>> ambilPengingat();

  // Saklar utama pengingat gizi (mahasiswa.pengingat_aktif).
  Future<void> setPengingatAktif(bool aktif);
}

class ProfilException implements Exception {
  final String pesan;
  const ProfilException(this.pesan);

  @override
  String toString() => pesan;
}
