// Foto contoh dari desain Figma NutriCare (gambar ilustrasi buatan AI).
// Dicocokkan dari nama; yang tidak cocok tetap memakai placeholder.
String? _cari(String nama, Map<String, String> daftar) {
  final kecil = nama.toLowerCase();
  for (final e in daftar.entries) {
    if (kecil.contains(e.key)) return 'assets/images/foto/${e.value}.jpg';
  }
  return null;
}

String? fotoMenu(String nama) => _cari(nama, const {
  'ayam bakar': 'ayam_bakar',
  'soto': 'soto',
  'pecel': 'pecel',
  'bandeng': 'bandeng',
  'gado': 'gado_gado',
});

String? fotoAhliGizi(String nama) =>
    _cari(nama, const {'sari wulandari': 'ahli_sari', 'dimas': 'ahli_dimas'});

// Hanya ulasan contoh pada desain yang punya foto.
String? fotoPengulas(String nama) =>
    _cari(nama, const {'rian (teknik informatika': 'ulasan_rian'});
