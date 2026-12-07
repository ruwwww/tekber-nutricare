import '../models/consultation_models.dart';

// Data contoh konsultasi (backlog §5). Semua tanggal RELATIF terhadap hari ini.

const ahliSari = AhliGizi(
  id: 'demo-sari',
  nama: 'dr. Sari Wulandari',
  gelar: 'Sp.GK',
  bidangUtama: 'Klinis & dietetik',
  instansi: 'RS Pendidikan Unair / Mitra gizi ITS',
  pengalamanTahun: 8,
  rating: 4.9,
  jumlahSesiSelesai: 84,
  keahlian: [
    'Manajemen berat badan',
    'Gizi alergi',
    'Pola makan mahasiswa',
  ],
);

const ahliDimas = AhliGizi(
  id: 'demo-dimas',
  nama: 'Dimas Pratama',
  gelar: 'S.Gz, M.Gizi',
  bidangUtama: 'Sports & budget nutrition',
  instansi: 'Nutritionist sports & wellness ITS',
  pengalamanTahun: 5,
  rating: 4.8,
  jumlahSesiSelesai: 56,
  keahlian: ['Gizi olahraga', 'Pola makan hemat & padat gizi'],
);

List<AhliGizi> seedAhliGizi() => [ahliSari, ahliDimas];

DateTime _hari(DateTime sekarang, int tambahHari) {
  final dasar = DateTime(sekarang.year, sekarang.month, sekarang.day);
  return dasar.add(Duration(days: tambahHari));
}

JadwalSlot _slot(
  int id,
  AhliGizi ahli,
  DateTime tanggal,
  int sesi,
  String mulai,
  String selesai,
  String platform,
) => JadwalSlot(
  id: id,
  ahliGiziId: ahli.id,
  tanggal: tanggal,
  sesi: sesi,
  jamMulai: mulai,
  jamSelesai: selesai,
  platform: platform,
);

// Sesi: 1 = 09.00–09.45, 2 = 13.00–13.45, 3 = 16.00–16.45.
List<JadwalSlot> seedJadwal(DateTime sekarang) {
  final kemarin = _hari(sekarang, -1);
  final hariIni = _hari(sekarang, 0);
  final besok = _hari(sekarang, 1);
  final lusa = _hari(sekarang, 2);
  return [
    _slot(1, ahliSari, kemarin, 1, '09:00:00', '09:45:00', 'google_meet'),
    for (final (i, tgl) in [hariIni, besok, lusa].indexed) ...[
      _slot(10 + i * 3, ahliSari, tgl, 1, '09:00:00', '09:45:00',
          'google_meet'),
      _slot(11 + i * 3, ahliSari, tgl, 2, '13:00:00', '13:45:00',
          'google_meet'),
      _slot(12 + i * 3, ahliSari, tgl, 3, '16:00:00', '16:45:00',
          'google_meet'),
    ],
    // Dimas: 2 sesi tersedia besok (sesi 1 & 3), lusa 3 sesi.
    _slot(20, ahliDimas, besok, 1, '09:00:00', '09:45:00', 'zoom'),
    _slot(21, ahliDimas, besok, 3, '16:00:00', '16:45:00', 'zoom'),
    _slot(22, ahliDimas, lusa, 1, '09:00:00', '09:45:00', 'zoom'),
    _slot(23, ahliDimas, lusa, 2, '13:00:00', '13:45:00', 'zoom'),
    _slot(24, ahliDimas, lusa, 3, '16:00:00', '16:45:00', 'zoom'),
  ];
}

// Reservasi awal: (id, mahasiswaId, jadwalId, status).
// - Raka: 1 selesai (kemarin, dengan resume terbit) + 1 terkonfirmasi (besok).
// - Mahasiswa lain: sesi 2 hari ini milik Sari -> slot tampil "Penuh".
List<Map<String, dynamic>> seedReservasi() => [
  {
    'id': 1,
    'mahasiswa_id': 'demo-raka',
    'jadwal_id': 1,
    'status': 'selesai',
    'topik': 'evaluasi defisit protein & alergi kacang',
    'link_meeting': null,
  },
  {
    'id': 2,
    'mahasiswa_id': 'demo-raka',
    'jadwal_id': 13,
    'status': 'terkonfirmasi',
    'topik': null,
    'link_meeting': 'https://meet.google.com/nutricare-raka-sari',
  },
  {
    'id': 3,
    'mahasiswa_id': 'demo-lain',
    'jadwal_id': 11,
    'status': 'terkonfirmasi',
    'topik': null,
    'link_meeting': null,
  },
];

ResumeKonsultasi seedResume() => const ResumeKonsultasi(
  id: 1,
  evaluasiFoodDiary:
      'Pola makan condong defisit protein (rata-rata 44 g/hari dari target 86 g). '
      'Konsumsi karbohidrat kantin berlebih. Alergi kacang tanah tervalidasi aktif.',
  rencanaDiet:
      'Tingkatkan lauk protein terjangkau di Kantin Pusat: Telur rebus 2 butir '
      '(Stan Bu Lin) saat sarapan, dada ayam / tongkol kuah saat makan siang.\n'
      'Aktifkan filter alergen kacang di NutriPlate dan hindari stan bumbu kacang pekat.',
  targetAirMl: 2200,
  evaluasiLanjutanHari: 14,
  status: 'terbit',
  pdfUrl: 'https://wcftlyslgkyqhmdbijfu.supabase.co/storage/v1/object/public/resume-konsultasi/Resume-Diet-Raka-Nov26.pdf',
);
