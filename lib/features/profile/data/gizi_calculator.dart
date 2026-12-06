// Dibuat oleh Fabian NRP <5026241087>
import '../../tracking/models/catatan_makan.dart';

// Perhitungan BMI, BMR (Mifflin-St Jeor), dan target gizi harian.
// Semua fungsi murni (tanpa Flutter) supaya mudah dites.

// Faktor aktivitas. 'sedang' = 1.375 sesuai default kolom
// mahasiswa.faktor_aktivitas dan data seed.
const faktorAktivitasPerTingkat = <String, double>{
  'ringan': 1.2,
  'sedang': 1.375,
  'aktif': 1.55,
  'sangat_aktif': 1.725,
};

const urutanTingkatAktivitas = ['ringan', 'sedang', 'aktif', 'sangat_aktif'];

const labelTingkatAktivitas = <String, String>{
  'ringan': 'Aktivitas ringan',
  'sedang': 'Aktivitas sedang',
  'aktif': 'Aktivitas aktif',
  'sangat_aktif': 'Aktivitas sangat aktif',
};

const deskripsiTingkatAktivitas = <String, String>{
  'ringan': 'Kuliah teori, banyak duduk, dan jarang berolahraga.',
  'sedang':
      'Kuliah reguler, praktikum lab departemen, dan aktif jalan kaki antar '
      'gedung kampus ITS.',
  'aktif': 'Olahraga rutin 3-5 kali seminggu atau sering beraktivitas fisik.',
  'sangat_aktif': 'Latihan berat hampir setiap hari atau kegiatan fisik padat.',
};

int hitungUsia(DateTime lahir, DateTime sekarang) {
  var usia = sekarang.year - lahir.year;
  final belumUlangTahun =
      sekarang.month < lahir.month ||
      (sekarang.month == lahir.month && sekarang.day < lahir.day);
  if (belumUlangTahun) usia--;
  return usia;
}

// BMI dibulatkan 1 desimal, sama seperti kolom mahasiswa.bmi di database.
double hitungBmi(double tinggiCm, double beratKg) {
  final meter = tinggiCm / 100;
  final bmi = beratKg / (meter * meter);
  return (bmi * 10).round() / 10;
}

enum KategoriBmi { kurang, normal, berlebih, obesitas }

KategoriBmi kategoriBmi(double bmi) {
  if (bmi < 18.5) return KategoriBmi.kurang;
  if (bmi < 25) return KategoriBmi.normal;
  if (bmi < 30) return KategoriBmi.berlebih;
  return KategoriBmi.obesitas;
}

String labelKategoriBmi(KategoriBmi kategori) => switch (kategori) {
  KategoriBmi.kurang => 'Kurang',
  KategoriBmi.normal => 'Normal (Ideal)',
  KategoriBmi.berlebih => 'Berlebih',
  KategoriBmi.obesitas => 'Obesitas',
};

// Mifflin-St Jeor. jenisKelamin: 'L' atau 'P'.
double hitungBmr({
  required String jenisKelamin,
  required double beratKg,
  required double tinggiCm,
  required int usia,
}) {
  final dasar = 10 * beratKg + 6.25 * tinggiCm - 5 * usia;
  return jenisKelamin == 'P' ? dasar - 161 : dasar + 5;
}

// Target harian = BMR x faktor aktivitas, dibulatkan ke 50 kkal terdekat
// (batas 1.200-5.000 kkal). Makro: karbo 55%, protein 15%, lemak 30%.
TargetGizi hitungTargetGizi({
  required String jenisKelamin,
  required double beratKg,
  required double tinggiCm,
  required int usia,
  required String tingkatAktivitas,
}) {
  final faktor = faktorAktivitasPerTingkat[tingkatAktivitas] ?? 1.375;
  final bmr = hitungBmr(
    jenisKelamin: jenisKelamin,
    beratKg: beratKg,
    tinggiCm: tinggiCm,
    usia: usia,
  );
  var kalori = (bmr * faktor / 50).round() * 50;
  if (kalori < 1200) kalori = 1200;
  if (kalori > 5000) kalori = 5000;
  return TargetGizi.dariKalori(kalori);
}

// Kalori dari satu makro (karbo & protein 4 kkal/g, lemak 9 kkal/g).
int kaloriDariGram(String makro, int gram) =>
    makro == 'lemak' ? gram * 9 : gram * 4;
