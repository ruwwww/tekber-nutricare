// Dibuat oleh Fabian NRP <5026241087>
import '../../../core/app_config.dart';
import '../models/profil.dart';
import 'profil_repository.dart';
import 'supabase_profil_repository.dart';

// Alergen sama dengan supabase/seed.sql (tampil_di_biodata = true).
const alergenBawaan = <Alergen>[
  Alergen(id: 1, nama: 'Kacang tanah'),
  Alergen(id: 2, nama: 'Kacang pohon (mete)'),
  Alergen(id: 3, nama: 'Susu / laktosa'),
  Alergen(id: 4, nama: 'Seafood'),
  Alergen(id: 5, nama: 'Gluten'),
  Alergen(id: 6, nama: 'Telur'),
];

// Implementasi default tanpa database (DATA_SOURCE=memory). Data awal mengikuti
// desain: Raka Adiputra, 172 cm / 64 kg, alergi Kacang tanah, target 2.300 kkal.
// Persetujuan data belum diberikan, jadi layar Biodata tampil setelah login.
class InMemoryProfilRepository implements ProfilRepository {
  ProfilMahasiswa _profil;
  final List<Alergen> _alergen;
  final List<PengingatGizi> _pengingat;
  final DateTime Function() _sekarang;

  InMemoryProfilRepository({
    ProfilMahasiswa? profil,
    List<Alergen>? alergen,
    List<PengingatGizi>? pengingat,
    DateTime Function()? sekarang,
  }) : _profil = profil ?? _contohProfil(),
       _alergen = alergen ?? alergenBawaan,
       _pengingat = pengingat ?? _contohPengingat(),
       _sekarang = sekarang ?? DateTime.now;

  static ProfilMahasiswa _contohProfil() => ProfilMahasiswa(
    id: 'demo-raka',
    nama: 'Raka Adiputra',
    nrp: '5026211048',
    prodi: 'S1 Sistem Informasi',
    angkatan: 2021,
    tanggalLahir: DateTime(2004, 8, 14),
    jenisKelamin: 'L',
    tinggiCm: 172,
    beratKg: 64,
    tingkatAktivitas: 'sedang',
    targetKalori: 2300,
    targetKarboG: 316,
    targetProteinG: 86,
    targetLemakG: 77,
    pengingatAktif: true,
    dataTubuhUpdatedAt: DateTime(2026, 11, 24),
    alergi: const [Alergen(id: 1, nama: 'Kacang tanah')],
  );

  static List<PengingatGizi> _contohPengingat() => const [
    PengingatGizi(
      jenis: 'sarapan',
      judul: 'Sarapan & energi pagi',
      jam: '10:00',
      aktif: true,
    ),
    PengingatGizi(
      jenis: 'makan_siang',
      judul: 'Makan siang kantin ITS',
      jam: '14:00',
      aktif: true,
    ),
    PengingatGizi(
      jenis: 'evaluasi_malam',
      judul: 'Evaluasi capaian gizi malam',
      jam: '20:00',
      aktif: true,
    ),
  ];

  @override
  Future<ProfilMahasiswa> ambilProfil() async => _profil;

  @override
  Future<List<Alergen>> ambilDaftarAlergen() async => List.of(_alergen);

  @override
  Future<ProfilMahasiswa> simpanBiodata(BiodataInput input) async {
    final sekarang = _sekarang();
    final target = input.hitungTarget(sekarang);
    _profil = _profil.copyWith(
      nama: input.nama.trim(),
      tanggalLahir: input.tanggalLahir,
      jenisKelamin: input.jenisKelamin,
      tinggiCm: input.tinggiCm,
      beratKg: input.beratKg,
      tingkatAktivitas: input.tingkatAktivitas,
      targetKalori: target.kalori,
      targetKarboG: target.karboG,
      targetProteinG: target.proteinG,
      targetLemakG: target.lemakG,
      persetujuanDataAt: input.persetujuan ? sekarang : null,
      dataTubuhUpdatedAt: sekarang,
      alergi: _alergen.where((a) => input.alergenIds.contains(a.id)).toList(),
      pantangan: List.of(input.pantangan),
    );
    return _profil;
  }

  @override
  Future<ProfilMahasiswa> tambahAlergi(int alergenId) async {
    final alergen = _alergen.where((a) => a.id == alergenId).toList();
    if (alergen.isEmpty) {
      throw const ProfilException('Alergen tidak ditemukan.');
    }
    if (!_profil.alergi.contains(alergen.first)) {
      _profil = _profil.copyWith(alergi: [..._profil.alergi, alergen.first]);
    }
    return _profil;
  }

  @override
  Future<ProfilMahasiswa> hapusAlergi(int alergenId) async {
    _profil = _profil.copyWith(
      alergi: _profil.alergi.where((a) => a.id != alergenId).toList(),
    );
    return _profil;
  }

  @override
  Future<ProfilMahasiswa> tambahPantangan(String nama) async {
    final bersih = nama.trim();
    if (bersih.isEmpty) {
      throw const ProfilException('Nama pantangan tidak boleh kosong.');
    }
    final sudahAda = _profil.pantangan.any(
      (p) => p.toLowerCase() == bersih.toLowerCase(),
    );
    if (!sudahAda) {
      _profil = _profil.copyWith(pantangan: [..._profil.pantangan, bersih]);
    }
    return _profil;
  }

  @override
  Future<ProfilMahasiswa> hapusPantangan(String nama) async {
    _profil = _profil.copyWith(
      pantangan: _profil.pantangan.where((p) => p != nama).toList(),
    );
    return _profil;
  }

  @override
  Future<List<PengingatGizi>> ambilPengingat() async => List.of(_pengingat);

  @override
  Future<void> setPengingatAktif(bool aktif) async {
    _profil = _profil.copyWith(pengingatAktif: aktif);
  }
}

// Satu instance bersama untuk mode memory, supaya perubahan di Biodata/Profil
// langsung terlihat di Home. Test memakai [resetProfilMemoryBersama].
InMemoryProfilRepository _memoryBersama = InMemoryProfilRepository();

void resetProfilMemoryBersama() {
  _memoryBersama = InMemoryProfilRepository();
}

// Pilih sumber data sesuai DATA_SOURCE (memory / supabase).
ProfilRepository profilRepositoryBawaan() =>
    AppConfig.useSupabase ? SupabaseProfilRepository() : _memoryBersama;
