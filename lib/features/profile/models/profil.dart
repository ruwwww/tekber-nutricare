// Dibuat oleh Fabian NRP <5026241087>
import '../../tracking/models/catatan_makan.dart';
import '../data/gizi_calculator.dart';

const _namaBulanPanjang = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

// 14 Agustus 2004
String formatTanggalLahir(DateTime tanggal) =>
    '${tanggal.day} ${_namaBulanPanjang[tanggal.month - 1]} ${tanggal.year}';

// Baris tabel `alergen` (alergi yang bisa dipilih mahasiswa).
class Alergen {
  final int id;
  final String nama;

  const Alergen({required this.id, required this.nama});

  factory Alergen.fromMap(Map<String, dynamic> map) =>
      Alergen(id: (map['id'] as num).toInt(), nama: map['nama'] as String);

  @override
  bool operator ==(Object other) => other is Alergen && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

// Baris tabel `pengingat_gizi`. jenis: sarapan / makan_siang / evaluasi_malam.
class PengingatGizi {
  final String jenis;
  final String judul;
  final String jam; // "10:00"
  final bool aktif;

  const PengingatGizi({
    required this.jenis,
    required this.judul,
    required this.jam,
    required this.aktif,
  });

  factory PengingatGizi.fromMap(Map<String, dynamic> map) => PengingatGizi(
    jenis: map['jenis'] as String,
    judul: map['judul'] as String,
    jam: (map['jam'] as String).substring(0, 5),
    aktif: (map['is_aktif'] as bool?) ?? true,
  );

  String get jamTampil => '${jam.replaceAll(':', '.')} WIB';

  // Menit sejak tengah malam, untuk mencari pengingat berikutnya.
  int get menit {
    final bagian = jam.split(':');
    return int.parse(bagian[0]) * 60 + int.parse(bagian[1]);
  }
}

// Keterangan singkat per jenis pengingat (teks dari desain 22-profile).
String deskripsiPengingat(String jenis) => switch (jenis) {
  'sarapan' => 'Sebelum kuliah pagi jam pertama',
  'makan_siang' => 'Rekomendasi gizi menu kantin',
  'evaluasi_malam' => 'Cek streak harian dan sisa kalori',
  _ => '',
};

// Gabungan profiles + mahasiswa + user_alergi + user_penyakit.
class ProfilMahasiswa {
  final String id;
  final String nama;
  final String nrp;
  final String? prodi;
  final int? angkatan;
  final String? fotoUrl;
  final DateTime? tanggalLahir;
  final String? jenisKelamin; // 'L' / 'P'
  final double? tinggiCm;
  final double? beratKg;
  final String tingkatAktivitas;
  final int? targetKalori;
  final int? targetKarboG;
  final int? targetProteinG;
  final int? targetLemakG;
  final bool pengingatAktif;
  final DateTime? persetujuanDataAt;
  final DateTime? dataTubuhUpdatedAt;
  final List<Alergen> alergi;
  final List<String> pantangan;

  const ProfilMahasiswa({
    required this.id,
    required this.nama,
    required this.nrp,
    this.prodi,
    this.angkatan,
    this.fotoUrl,
    this.tanggalLahir,
    this.jenisKelamin,
    this.tinggiCm,
    this.beratKg,
    this.tingkatAktivitas = 'sedang',
    this.targetKalori,
    this.targetKarboG,
    this.targetProteinG,
    this.targetLemakG,
    this.pengingatAktif = true,
    this.persetujuanDataAt,
    this.dataTubuhUpdatedAt,
    this.alergi = const [],
    this.pantangan = const [],
  });

  String get namaDepan => nama.trim().split(' ').first;

  List<String> get namaAlergi => alergi.map((a) => a.nama).toList();

  // BMI sama dengan kolom generated mahasiswa.bmi.
  double? get bmi => (tinggiCm == null || beratKg == null)
      ? null
      : hitungBmi(tinggiCm!, beratKg!);

  int? usia(DateTime sekarang) =>
      tanggalLahir == null ? null : hitungUsia(tanggalLahir!, sekarang);

  bool get punyaDataTubuh => tinggiCm != null && beratKg != null;

  // Biodata dianggap lengkap bila data tubuh terisi dan persetujuan diberikan.
  bool get biodataLengkap =>
      tanggalLahir != null &&
      jenisKelamin != null &&
      punyaDataTubuh &&
      persetujuanDataAt != null;

  // null bila target belum pernah dihitung.
  TargetGizi? get target {
    final kalori = targetKalori;
    if (kalori == null || kalori <= 0) return null;
    final cadangan = TargetGizi.dariKalori(kalori);
    return TargetGizi(
      kalori: kalori,
      karboG: targetKarboG ?? cadangan.karboG,
      proteinG: targetProteinG ?? cadangan.proteinG,
      lemakG: targetLemakG ?? cadangan.lemakG,
    );
  }

  // Mapping dari query:
  // mahasiswa.select('*, profiles(nama_lengkap, foto_url),
  //   user_alergi(alergen(id, nama)), user_penyakit(nama_penyakit)')
  factory ProfilMahasiswa.fromMap(Map<String, dynamic> map) {
    final profilRaw = map['profiles'];
    final profil = profilRaw is Map
        ? Map<String, dynamic>.from(profilRaw)
        : <String, dynamic>{};

    final alergi = (map['user_alergi'] as List<dynamic>? ?? const [])
        .map((baris) {
          final alergen = (baris as Map)['alergen'];
          return alergen is Map
              ? Alergen.fromMap(Map<String, dynamic>.from(alergen))
              : null;
        })
        .whereType<Alergen>()
        .toList();

    final pantangan = (map['user_penyakit'] as List<dynamic>? ?? const [])
        .map((baris) => (baris as Map)['nama_penyakit'] as String)
        .toList();

    DateTime? tanggal(Object? nilai) =>
        nilai is String ? DateTime.parse(nilai) : null;

    return ProfilMahasiswa(
      id: map['id'] as String,
      nama: (profil['nama_lengkap'] as String?) ?? '',
      nrp: (map['nrp'] as String?) ?? '',
      prodi: map['prodi'] as String?,
      angkatan: (map['angkatan'] as num?)?.toInt(),
      fotoUrl: profil['foto_url'] as String?,
      tanggalLahir: tanggal(map['tanggal_lahir']),
      jenisKelamin: map['jenis_kelamin'] as String?,
      tinggiCm: (map['tinggi_cm'] as num?)?.toDouble(),
      beratKg: (map['berat_kg'] as num?)?.toDouble(),
      tingkatAktivitas: (map['tingkat_aktivitas'] as String?) ?? 'sedang',
      targetKalori: (map['target_kalori'] as num?)?.toInt(),
      targetKarboG: (map['target_karbo_g'] as num?)?.toInt(),
      targetProteinG: (map['target_protein_g'] as num?)?.toInt(),
      targetLemakG: (map['target_lemak_g'] as num?)?.toInt(),
      pengingatAktif: (map['pengingat_aktif'] as bool?) ?? true,
      persetujuanDataAt: tanggal(map['persetujuan_data_at']),
      dataTubuhUpdatedAt: tanggal(map['data_tubuh_updated_at']),
      alergi: alergi,
      pantangan: pantangan,
    );
  }

  ProfilMahasiswa copyWith({
    String? nama,
    DateTime? tanggalLahir,
    String? jenisKelamin,
    double? tinggiCm,
    double? beratKg,
    String? tingkatAktivitas,
    int? targetKalori,
    int? targetKarboG,
    int? targetProteinG,
    int? targetLemakG,
    bool? pengingatAktif,
    DateTime? persetujuanDataAt,
    DateTime? dataTubuhUpdatedAt,
    List<Alergen>? alergi,
    List<String>? pantangan,
  }) => ProfilMahasiswa(
    id: id,
    nama: nama ?? this.nama,
    nrp: nrp,
    prodi: prodi,
    angkatan: angkatan,
    fotoUrl: fotoUrl,
    tanggalLahir: tanggalLahir ?? this.tanggalLahir,
    jenisKelamin: jenisKelamin ?? this.jenisKelamin,
    tinggiCm: tinggiCm ?? this.tinggiCm,
    beratKg: beratKg ?? this.beratKg,
    tingkatAktivitas: tingkatAktivitas ?? this.tingkatAktivitas,
    targetKalori: targetKalori ?? this.targetKalori,
    targetKarboG: targetKarboG ?? this.targetKarboG,
    targetProteinG: targetProteinG ?? this.targetProteinG,
    targetLemakG: targetLemakG ?? this.targetLemakG,
    pengingatAktif: pengingatAktif ?? this.pengingatAktif,
    persetujuanDataAt: persetujuanDataAt ?? this.persetujuanDataAt,
    dataTubuhUpdatedAt: dataTubuhUpdatedAt ?? this.dataTubuhUpdatedAt,
    alergi: alergi ?? this.alergi,
    pantangan: pantangan ?? this.pantangan,
  );
}

// Isi form Biodata yang dikirim ke repository (Create/Update).
class BiodataInput {
  final String nama;
  final DateTime tanggalLahir;
  final String jenisKelamin;
  final double tinggiCm;
  final double beratKg;
  final String tingkatAktivitas;
  final Set<int> alergenIds;
  final List<String> pantangan;
  final bool persetujuan;

  const BiodataInput({
    required this.nama,
    required this.tanggalLahir,
    required this.jenisKelamin,
    required this.tinggiCm,
    required this.beratKg,
    required this.tingkatAktivitas,
    this.alergenIds = const {},
    this.pantangan = const [],
    this.persetujuan = false,
  });

  TargetGizi hitungTarget(DateTime sekarang) => hitungTargetGizi(
    jenisKelamin: jenisKelamin,
    beratKg: beratKg,
    tinggiCm: tinggiCm,
    usia: hitungUsia(tanggalLahir, sekarang),
    tingkatAktivitas: tingkatAktivitas,
  );
}
