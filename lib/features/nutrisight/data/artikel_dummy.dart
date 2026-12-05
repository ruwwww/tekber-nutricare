// Dibuat oleh Fauzan Azura NRP 5026241161
import '../models/artikel.dart';

// Isi artikel untuk mode DATA_SOURCE=memory (tanpa database).
final List<Artikel> artikelDummy = [
  Artikel(
    id: 1,
    kategori: 'protein_hemat',
    isUnggulan: true,
    judul: 'Strategi cukupi protein tanpa boros di kantin ITS',
    penulis: 'M Erfan Zidni',
    peninjau: 'dr. Sari Wulandari, Sp.GK',
    tanggal: DateTime(2026, 11, 30),
    menitBaca: 4,
    sampul: 'assets/images/nutrisight/artikel_protein.jpg',
    gambar: 'assets/images/nutrisight/detail_hero.jpg',
    captionGambar: 'Kombinasi protein nabati (tahu tempe) dan hewani dengan porsi pas di Kantin Pusat ITS.',
    ringkasan: const [
      RingkasanPoin(
        'Target harian:',
        'Minimal 55–86 g protein/hari untuk stamina, konsentrasi kuliah penuh waktu, dan pemulihan sel tubuh.',
      ),
      RingkasanPoin(
        'Trio Termurah Kantin Pusat:',
        'Telur rebus (Rp3rb/butir = 6 g protein), Tempe/Tahu bacem (Rp2rb/potong = 4-5 g), Tongkol kuah (Rp8rb = 18-20 g).',
      ),
      RingkasanPoin(
        'Aturan Smart Mix:',
        'Gabungkan 1 protein hewani + 2 protein nabati demi gizi komplit tanpa bikin kantong jebol di akhir bulan.',
      ),
    ],
    paragraf: const [
      'Sering merasa mengantuk berat saat praktikum atau kuliah sesi jam satu siang di Menara Sains? Kamu tidak sendirian. Survei kecil mahasiswa menunjukkan bahwa 7 dari 10 piring makan siang di Kantin ITS didominasi oleh "nasi dobel" dengan gorengan tepung renyah, namun sangat minim kandungan protein berkualitas.',
      'Tubuh yang kekurangan asupan asam amino esensial akan lebih cepat mengalami lonjakan dan penurunan gula darah secara ekstrem (sugar crash). Kabar baiknya, memenuhi kebutuhan 25-30 gram protein sekali makan di kampus ITS sama sekali tidak harus menguras jatah bulanan kos. Kuncinya ada pada pemilihan stan dan kombinasi menu yang cermat.',
    ],
    daftarMenu: const [
      MenuProtein(
        stan: 'Stan 08 Bu Lin · Prasmanan',
        nama: 'Telur Rebus (2 Butir)',
        harga: 6000,
        proteinG: 12,
        kalori: 155,
      ),
      MenuProtein(
        stan: 'Stan 04 Bu Siti · Masakan Rumahan',
        nama: 'Ayam Panggang / Bakar Madu',
        harga: 18000,
        proteinG: 32,
        kalori: 310,
      ),
      MenuProtein(
        stan: 'Stan Blok D · Masakan jawa',
        nama: 'Sayur Lodeh + 2 Tahu Tempe',
        harga: 10000,
        proteinG: 14,
        kalori: 220,
      ),
    ],
    paragrafPiring: 'Ingat kaidah proporsi piring sehat sederhana: jangan biarkan nasi menggunung menutupi seluruh ruang piring. Sisakan ruang lapang untuk serat dan protein agar proses mencerna makanan tidak menguras seluruh energi tubuhmu.',
    gambarPiring: 'assets/images/nutrisight/detail_piring.jpg',
  ),
  Artikel(
    id: 2,
    kategori: 'tips_kantin',
    judul: 'Cara cerdas mengatur porsi prasmanan kantin agar tetap seimbang',
    penulis: 'Ns. Dimas Pratama, S.Kep',
    peninjau: 'dr. Sari Wulandari, Sp.GK',
    tanggal: DateTime(2026, 11, 27),
    menitBaca: 3,
    sampul: 'assets/images/nutrisight/artikel_prasmanan.jpg',
    gambar: 'assets/images/nutrisight/artikel_prasmanan.jpg',
    captionGambar: 'Prasmanan kantin: ambil sayur dulu, baru lauk dan nasi.',
    ringkasan: const [
      RingkasanPoin(
        'Urutan ambil:',
        'Sayur dulu, lalu lauk protein, terakhir nasi secukupnya.',
      ),
      RingkasanPoin(
        'Batasi gorengan:',
        'Maksimal 1 lauk goreng per piring, sisanya pilih kukus, rebus, atau bakar.',
      ),
    ],
    paragraf: const [
      'Prasmanan sering bikin kalap karena semua lauk terlihat menggoda. Trik sederhananya: isi setengah piring dengan sayur sebelum menyentuh lauk lain, sehingga ruang untuk nasi dan gorengan otomatis berkurang.',
      'Pilih satu lauk protein utama dan hindari kuah santan kental setiap hari. Selain lebih seimbang, total harga di kasir biasanya juga lebih hemat.',
    ],
  ),
  Artikel(
    id: 3,
    kategori: 'alergi',
    judul: 'Mengenali alergi laktosa & alternatif susu ramah kantong anak kos',
    penulis: 'dr. Sari Wulandari, Sp.GK',
    peninjau: 'dr. Sari Wulandari, Sp.GK',
    tanggal: DateTime(2026, 11, 24),
    menitBaca: 5,
    sampul: 'assets/images/nutrisight/artikel_laktosa.jpg',
    gambar: 'assets/images/nutrisight/artikel_laktosa.jpg',
    captionGambar:
        'Yogurt, susu kedelai, dan oat sebagai alternatif susu sapi.',
    ringkasan: const [
      RingkasanPoin(
        'Gejala umum:',
        'Kembung, mulas, atau diare 30 menit–2 jam setelah minum susu.',
      ),
      RingkasanPoin(
        'Alternatif murah:',
        'Susu kedelai, yogurt, dan keju keras biasanya lebih bisa ditoleransi.',
      ),
    ],
    paragraf: const [
      'Intoleransi laktosa terjadi saat tubuh kekurangan enzim laktase untuk mencerna gula susu. Kondisi ini berbeda dengan alergi protein susu yang melibatkan sistem imun dan bisa lebih berbahaya.',
      'Kalau kamu curiga mengalaminya, coba catat makanan dan gejala di Nutri Track selama seminggu, lalu konsultasikan hasilnya ke ahli gizi kampus.',
    ],
  ),
  Artikel(
    id: 4,
    kategori: 'olahraga',
    judul: 'Asupan pra & pasca olahraga di GOR ITS untuk energi maksimal',
    penulis: 'Raka Wijaya, S.Gz',
    peninjau: 'dr. Sari Wulandari, Sp.GK',
    tanggal: DateTime(2026, 11, 20),
    menitBaca: 4,
    sampul: 'assets/images/nutrisight/artikel_olahraga.jpg',
    gambar: 'assets/images/nutrisight/artikel_olahraga.jpg',
    captionGambar: 'Smoothie buah dan roti gandum sebagai camilan pra latihan.',
    ringkasan: const [
      RingkasanPoin(
        'Sebelum latihan:',
        'Karbohidrat ringan 1–2 jam sebelumnya, misal pisang atau roti gandum.',
      ),
      RingkasanPoin(
        'Sesudah latihan:',
        'Kombinasi protein + karbohidrat dalam 1 jam untuk pemulihan otot.',
      ),
    ],
    paragraf: const [
      'Latihan sore di GOR ITS setelah kuliah seharian butuh bahan bakar yang tepat. Perut kosong membuat performa turun, sedangkan makan berat terlalu dekat jam latihan bisa memicu kram perut.',
      'Setelah latihan, jangan lupa minum air dan pilih menu seperti nasi + ayam bakar atau telur rebus untuk membantu pemulihan otot.',
    ],
  ),
];
