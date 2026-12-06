// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/features/profile/data/gizi_calculator.dart';

void main() {
  test('usia dihitung sampai hari ulang tahun', () {
    final lahir = DateTime(2004, 8, 14);
    expect(hitungUsia(lahir, DateTime(2026, 8, 13)), 21);
    expect(hitungUsia(lahir, DateTime(2026, 8, 14)), 22);
    expect(hitungUsia(lahir, DateTime(2026, 11, 30)), 22);
  });

  test('BMI 1 desimal dan kategorinya', () {
    expect(hitungBmi(172, 64), 21.6);
    expect(kategoriBmi(21.6), KategoriBmi.normal);
    expect(kategoriBmi(17.9), KategoriBmi.kurang);
    expect(kategoriBmi(25), KategoriBmi.berlebih);
    expect(kategoriBmi(31), KategoriBmi.obesitas);
    expect(labelKategoriBmi(KategoriBmi.normal), 'Normal (Ideal)');
  });

  test('BMR Mifflin-St Jeor laki-laki dan perempuan', () {
    expect(
      hitungBmr(jenisKelamin: 'L', beratKg: 64, tinggiCm: 172, usia: 22),
      1610,
    );
    expect(
      hitungBmr(jenisKelamin: 'P', beratKg: 52, tinggiCm: 160, usia: 21),
      1254,
    );
  });

  test('target kalori = BMR x faktor, dibulatkan ke 50 kkal', () {
    final laki = hitungTargetGizi(
      jenisKelamin: 'L',
      beratKg: 64,
      tinggiCm: 172,
      usia: 22,
      tingkatAktivitas: 'sedang',
    );
    // 1610 x 1,375 = 2213,75 -> 2.200
    expect(laki.kalori, 2200);

    final aktif = hitungTargetGizi(
      jenisKelamin: 'L',
      beratKg: 64,
      tinggiCm: 172,
      usia: 22,
      tingkatAktivitas: 'aktif',
    );
    // 1610 x 1,55 = 2495,5 -> 2.500
    expect(aktif.kalori, 2500);

    final perempuan = hitungTargetGizi(
      jenisKelamin: 'P',
      beratKg: 52,
      tinggiCm: 160,
      usia: 21,
      tingkatAktivitas: 'sedang',
    );
    // 1254 x 1,375 = 1724,25 -> 1.700
    expect(perempuan.kalori, 1700);
  });

  test('target kalori dibatasi minimal 1.200 kkal', () {
    final kecil = hitungTargetGizi(
      jenisKelamin: 'P',
      beratKg: 20,
      tinggiCm: 100,
      usia: 60,
      tingkatAktivitas: 'ringan',
    );
    expect(kecil.kalori, 1200);
  });

  test('kalori dari gram makro', () {
    expect(kaloriDariGram('karbo', 316), 1264);
    expect(kaloriDariGram('protein', 86), 344);
    expect(kaloriDariGram('lemak', 77), 693);
  });

  test('faktor aktivitas sesuai default database (sedang = 1.375)', () {
    expect(faktorAktivitasPerTingkat['sedang'], 1.375);
    expect(urutanTingkatAktivitas.length, faktorAktivitasPerTingkat.length);
  });
}
