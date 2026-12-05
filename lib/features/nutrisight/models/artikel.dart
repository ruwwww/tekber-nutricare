// Dibuat oleh Fauzan Azura NRP 5026241161
// Model artikel NutriSight, sesuai tabel `artikel` skema 2.0.
class Artikel {
  final int id;
  final String
  kategori; // kode DB: tips_kantin, protein_hemat, alergi, olahraga
  final String judul;
  final String penulis;
  final String peninjau;
  final DateTime tanggal;
  final int menitBaca;
  final bool isUnggulan;
  final String sampul; // gambar kartu daftar (path asset atau URL)
  final String gambar; // gambar utama halaman detail (path asset atau URL)
  final String? captionGambar;
  final List<RingkasanPoin> ringkasan;
  final List<String> paragraf;
  final List<MenuProtein> daftarMenu;
  final String? paragrafPiring; // bagian "Visual porsi seimbang" (opsional)
  final String? gambarPiring;

  const Artikel({
    required this.id,
    required this.kategori,
    required this.judul,
    required this.penulis,
    required this.peninjau,
    required this.tanggal,
    required this.menitBaca,
    required this.sampul,
    required this.gambar,
    this.isUnggulan = false,
    this.captionGambar,
    this.ringkasan = const [],
    this.paragraf = const [],
    this.daftarMenu = const [],
    this.paragrafPiring,
    this.gambarPiring,
  });

  String get labelKategori => kategoriArtikelLabel[kategori] ?? kategori;

  // "M Erfan Zidni" -> "ME"
  String get inisialPenulis {
    final kata = penulis.split(' ').where((k) => k.isNotEmpty).toList();
    return kata.take(2).map((k) => k[0].toUpperCase()).join();
  }

  // Dari respons Supabase:
  // artikel + penulis:profiles(nama_lengkap)
  //         + peninjau:ahli_gizi(gelar, profiles(nama_lengkap))
  //         + artikel_menu(urutan, menus(nama, harga, kalori, protein_g, stan(nama)))
  factory Artikel.fromMap(Map<String, dynamic> map) {
    final peninjauMap = map['peninjau'] as Map<String, dynamic>?;
    final namaPeninjau =
        (peninjauMap?['profiles'] as Map<String, dynamic>?)?['nama_lengkap']
            as String?;
    final gelar = peninjauMap?['gelar'] as String?;

    final menuRows =
        ((map['artikel_menu'] as List?) ?? [])
            .cast<Map<String, dynamic>>()
            .toList()
          ..sort(
            (a, b) => ((a['urutan'] as num?) ?? 0).compareTo(
              (b['urutan'] as num?) ?? 0,
            ),
          );

    final gambar = (map['gambar_url'] as String?) ?? '';

    return Artikel(
      id: (map['id'] as num).toInt(),
      kategori: map['kategori'] as String,
      judul: map['judul'] as String,
      penulis:
          (map['penulis'] as Map<String, dynamic>?)?['nama_lengkap']
              as String? ??
          'Tim NutriCare',
      peninjau: namaPeninjau == null
          ? 'Ahli Gizi NutriCare'
          : gelar == null
          ? namaPeninjau
          : '$namaPeninjau, $gelar',
      tanggal: DateTime.parse(map['terbit_at'] as String).toLocal(),
      menitBaca: ((map['menit_baca'] as num?) ?? 3).toInt(),
      isUnggulan: map['is_unggulan'] as bool? ?? false,
      sampul: gambar,
      gambar: gambar,
      ringkasan: parseRingkasanKilat(map['ringkasan_kilat'] as String?),
      paragraf: (map['isi'] as String)
          .split(RegExp(r'\n\s*\n'))
          .map((p) => p.trim())
          .where((p) => p.isNotEmpty)
          .toList(),
      daftarMenu: menuRows
          .where((row) => row['menus'] != null)
          .map(
            (row) => MenuProtein.fromMap(row['menus'] as Map<String, dynamic>),
          )
          .toList(),
    );
  }
}

const Map<String, String> kategoriArtikelLabel = {
  'tips_kantin': 'Tips makan di kantin',
  'protein_hemat': 'Protein hemat',
  'alergi': 'Alergi',
  'olahraga': 'Olahraga',
};

// `ringkasan_kilat` disimpan satu poin per baris: "Judul: isi poin".
List<RingkasanPoin> parseRingkasanKilat(String? teks) {
  if (teks == null) return const [];
  return teks
      .split('\n')
      .map((baris) => baris.trim())
      .where((baris) => baris.isNotEmpty)
      .map((baris) {
        final titikDua = baris.indexOf(':');
        if (titikDua <= 0) return RingkasanPoin('', baris);
        return RingkasanPoin(
          baris.substring(0, titikDua + 1),
          baris.substring(titikDua + 1).trim(),
        );
      })
      .toList();
}

// Satu poin di kotak "Ringkasan kilat mahasiswa".
class RingkasanPoin {
  final String judul;
  final String isi;

  const RingkasanPoin(this.judul, this.isi);
}

// Kartu perbandingan menu di dalam artikel (dari tabel `menus` + `stan`).
class MenuProtein {
  final String stan;
  final String nama;
  final int harga;
  final int proteinG;
  final int kalori;

  const MenuProtein({
    required this.stan,
    required this.nama,
    required this.harga,
    required this.proteinG,
    required this.kalori,
  });

  factory MenuProtein.fromMap(Map<String, dynamic> map) => MenuProtein(
    stan: (map['stan'] as Map<String, dynamic>?)?['nama'] as String? ?? '-',
    nama: map['nama'] as String,
    harga: (map['harga'] as num).toInt(),
    proteinG: (map['protein_g'] as num).round(),
    kalori: (map['kalori'] as num).round(),
  );

  int get biayaPerGram => proteinG == 0 ? 0 : (harga / proteinG).round();
}
