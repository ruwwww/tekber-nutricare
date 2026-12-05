// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../../../core/app_routes.dart';
import '../../../core/design_tokens.dart';
import '../../../core/widgets/app_states.dart';
import '../../../shared/text_styles.dart';
import '../../../shared/widgets/brand_badge.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../data/promo_repository.dart';

// Halaman "Promo & E-Book" (Figma node 558:4027).
class PromoPage extends StatefulWidget {
  final PromoRepository repository;

  // Dipanggil untuk pindah ke tab Dokter (langkah 1 cara klaim).
  final VoidCallback? onBukaDokter;

  const PromoPage({super.key, required this.repository, this.onBukaDokter});

  @override
  State<PromoPage> createState() => _PromoPageState();
}

class _PromoPageState extends State<PromoPage> {
  bool sudahKlaim = false;
  bool sedangKlaim = false;

  @override
  void initState() {
    super.initState();
    widget.repository
        .sudahKlaim()
        .then((value) {
          if (mounted) setState(() => sudahKlaim = value);
        })
        // Status awal gagal dibaca: tombol tetap aktif, error muncul saat klaim.
        .catchError((_) {});
  }

  Future<void> klaim() async {
    setState(() => sedangKlaim = true);
    final bool berhasil;
    try {
      berhasil = await widget.repository.klaim();
    } catch (e) {
      if (!mounted) return;
      setState(() => sedangKlaim = false);
      tampilkanSnackBar(context, 'Klaim gagal: ${pesanError(e)}');
      return;
    }
    if (!mounted) return;
    setState(() {
      sedangKlaim = false;
      sudahKlaim = true;
    });

    final pilihJadwal = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: NutriCareColors.leaf,
          size: 40,
        ),
        title: Text(berhasil ? 'E-Book berhasil diklaim' : 'Sudah diklaim'),
        content: Text(
          berhasil
              ? 'E-Book "Panduan makan sehat & hemat di kantin ITS" akan aktif di NutriSight setelah reservasi konsultasi pertamamu.'
              : 'Promo ini hanya berlaku 1 kali klaim per akun.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Nanti saja'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: NutriCareColors.forest,
            ),
            child: const Text('Pilih jadwal'),
          ),
        ],
      ),
    );

    if (pilihJadwal == true && mounted) bukaDokter();
  }

  // Tutup halaman promo lalu pindah ke tab Dokter di AppShell.
  void bukaDokter() {
    final pindahTab = widget.onBukaDokter;
    if (pindahTab == null) return;
    Navigator.popUntil(context, (route) => route.isFirst);
    pindahTab();
  }

  String pesanError(Object e) => e.toString().replaceFirst('Exception: ', '');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.appBg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 52),
              children: [
                _buildHeroBanner(),
                const SizedBox(height: 20),
                _buildKolaborasi(),
                const SizedBox(height: 24),
                _buildJudulBagian(
                  'E-Book eksklusif mahasiswa',
                  NutriCareColors.leaf,
                ),
                const SizedBox(height: 12),
                _buildBukuCard(),
                const SizedBox(height: 24),
                _buildTestimoni(),
                const SizedBox(height: 24),
                _buildJudulBagian(
                  'Cara klaim gratis (Tanpa biaya)',
                  NutriCareColors.wheat,
                ),
                const SizedBox(height: 12),
                _buildCaraKlaim(),
                const SizedBox(height: 32),
                _buildTombolKlaim(),
                const SizedBox(height: 16),
                Text(
                  'NutriCare ITS • Layanan terintegrasi Satgas Kampus Sehat',
                  textAlign: TextAlign.center,
                  style: AppText.labelUpper.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.only(left: 4, right: 20),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(
                    Icons.arrow_back,
                    size: 22,
                    color: NutriCareColors.textPrimary,
                  ),
                ),
                const BrandBadge(),
                const SizedBox(width: 8),
                const Text('Promo', style: AppText.heading),
                const Spacer(),
                UserAvatar(
                  onTap: () => Navigator.pushNamed(context, AppRoutes.profil),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroBanner() {
    Widget metric(IconData icon, String nilai, String label) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Icon(icon, size: 18, color: Colors.white),
              const SizedBox(height: 2),
              FittedBox(
                child: Text(
                  nilai,
                  style: const TextStyle(
                    fontFamily: NutriCareText.family,
                    fontSize: 20,
                    height: 28 / 20,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              FittedBox(
                child: Text(
                  label,
                  style: AppText.labelUpper.copyWith(
                    color: NutriCareColors.textOnBrandMuted.withValues(
                      alpha: 0.9,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: NutriCareColors.forest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Pill(
            text: 'Program Kampus Sehat',
            icon: Icons.star_outline,
            iconSize: 18,
            style: AppText.meta,
          ),
          const SizedBox(height: 8),
          Pill(
            text: '1–15 Des 2026',
            background: Colors.white.withValues(alpha: 0.2),
            foreground: Colors.white,
            icon: Icons.calendar_today_outlined,
            iconSize: 18,
            style: AppText.meta,
          ),
          const SizedBox(height: 16),
          const Text(
            'Konsultasi gizi gratis & E-Book spesial mahasiswa ITS',
            style: TextStyle(
              fontFamily: NutriCareText.family,
              fontSize: 24,
              height: 30 / 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Inisiatif percepatan gizi sehat bebas anemia & malnutrisi untuk civitas akademika ITS Surabaya.',
            style: TextStyle(
              fontFamily: NutriCareText.family,
              fontSize: 15,
              height: 24.38 / 15,
              color: NutriCareColors.textOnBrandMuted,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              metric(Icons.redeem_outlined, '100%', 'GRATIS'),
              const SizedBox(width: 8),
              metric(Icons.menu_book_outlined, '48 hlm', 'INTERAKTIF'),
              const SizedBox(width: 8),
              metric(Icons.verified_user_outlined, 'Sp.GK', 'TERVERIFIKASI'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKolaborasi() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: NutriCareColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.handshake_outlined,
              size: 24,
              color: NutriCareColors.forest,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Kolaborasi resmi', style: AppText.heading),
                Text(
                  'Satgas Kampus Sehat & Dep. Sistem Informasi ITS',
                  style: AppText.meta,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(
            Icons.verified_outlined,
            size: 18,
            color: NutriCareColors.textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildJudulBagian(String judul, Color titik) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: titik, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(judul, style: AppText.heading)),
      ],
    );
  }

  Widget _buildBukuCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 112,
                  height: 144,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/promo/ebook_cover.jpg',
                        fit: BoxFit.cover,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Color(0xB31C2B28), Color(0x001C2B28)],
                            stops: [0, 0.5],
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Text(
                          'PDF\nINTERAKTIF',
                          style: AppText.labelUpper.copyWith(
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Panduan makan sehat & hemat di kantin ITS',
                      style: TextStyle(
                        fontFamily: NutriCareText.family,
                        fontSize: 17,
                        height: 23.38 / 17,
                        fontWeight: FontWeight.w700,
                        color: NutriCareColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _infoBuku(
                      Icons.person_outline,
                      'dr. Sari Wulandari, Sp.GK',
                    ),
                    const SizedBox(height: 4),
                    _infoBuku(
                      Icons.description_outlined,
                      '48 halaman • Format PDF (12 MB)',
                    ),
                    const SizedBox(height: 12),
                    _infoBuku(
                      Icons.restaurant_outlined,
                      'Disesuaikan menu kantin ITS',
                      warna: NutriCareColors.forest,
                      tebal: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          const Divider(height: 1, color: NutriCareColors.surfaceSubtle),
          const SizedBox(height: 20),
          const Row(
            children: [
              Icon(Icons.bar_chart, size: 18, color: NutriCareColors.leaf),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Apa saja yang kamu pelajari di dalamnya?',
                  style: TextStyle(
                    fontFamily: NutriCareText.family,
                    fontSize: 15,
                    height: 22 / 15,
                    fontWeight: FontWeight.w600,
                    color: NutriCareColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _poinBuku(
            Icons.payments_outlined,
            NutriCareColors.wheat,
            'Pilihan menu protein tinggi < Rp15.000',
            'Kurasi hidangan bergizi padat di Kantin Pusat, Kantin Asrama, & Manarul Ilmi.',
          ),
          _poinBuku(
            Icons.timer_outlined,
            NutriCareColors.surfaceSubtle,
            'Strategi sarapan cepat anak kos',
            'Trik meal-prep praktis sahur dan sarapan 7 menit tanpa kompor ribet.',
          ),
          _poinBuku(
            Icons.lightbulb_outline,
            NutriCareColors.surfaceSubtle,
            'Tips anti ngantuk kuliah pagi',
            'Pengaturan indeks glikemik karbohidrat agar fokus tetap optimal hingga sore.',
          ),
          _poinBuku(
            Icons.cleaning_services_outlined,
            NutriCareColors.surfaceWarm,
            'Daftar stan kantin higienis terverifikasi',
            'Ditinjau berkala oleh satgas sehat ITS untuk sanitasi dan keamanan pangan.',
            terakhir: true,
          ),
        ],
      ),
    );
  }

  Widget _infoBuku(
    IconData icon,
    String text, {
    Color warna = NutriCareColors.textSecondary,
    bool tebal = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: warna),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: (tebal ? AppText.pill : AppText.meta).copyWith(color: warna),
          ),
        ),
      ],
    );
  }

  Widget _poinBuku(
    IconData icon,
    Color bgIcon,
    String judul,
    String isi, {
    bool terakhir = false,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: terakhir ? 0 : 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(top: 2),
            decoration: BoxDecoration(color: bgIcon, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: NutriCareColors.textPrimary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    fontFamily: NutriCareText.family,
                    fontSize: 15,
                    height: 22 / 15,
                    fontWeight: FontWeight.w600,
                    color: NutriCareColors.textPrimary,
                  ),
                ),
                Text(isi, style: AppText.meta),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTestimoni() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Cerita mahasiswa penerima',
                  style: AppText.heading,
                ),
              ),
              Text(
                'ITS batch 1',
                style: AppText.pill.copyWith(color: NutriCareColors.forest),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: NutriCareColors.surfaceSubtle,
                backgroundImage: AssetImage(
                  'assets/images/promo/testimoni_rania.jpg',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '“Konsul pertama sama dr. Sari beneran ngebuka mata. Dikasih list menu kantin yang murah tapi tinggi protein.”',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: NutriCareText.family,
                        fontSize: 15,
                        height: 22 / 15,
                        color: NutriCareColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Rania A. • Teknik Informatika 2024',
                      style: AppText.meta,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCaraKlaim() {
    Widget langkah(int nomor, String judul, String isi) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 28,
              height: 28,
              margin: const EdgeInsets.only(top: 2),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: NutriCareColors.forest,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$nomor',
                style: const TextStyle(
                  fontFamily: NutriCareText.family,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(
                      fontFamily: NutriCareText.family,
                      fontSize: 15,
                      height: 22 / 15,
                      fontWeight: FontWeight.w600,
                      color: NutriCareColors.textPrimary,
                    ),
                  ),
                  Text(isi, style: AppText.meta),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          langkah(
            1,
            'Pilih jadwal konsultasi dokter / Ahli Gizi',
            'Ketuk tombol reservasi di bawah untuk memilih dokter mitra kampus yang tersedia.',
          ),
          langkah(
            2,
            'Konfirmasi reservasi pertama kamu',
            'Tanpa biaya pendaftaran (Subsidi penuh Kampus Sehat ITS via aplikasi NutriCare).',
          ),
          langkah(
            3,
            'E-Book otomatis aktif di Nutrisight',
            'Tautan unduh lengkap akan langsung dikirim ke profil dan email student.its.ac.id kamu.',
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: NutriCareColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 22,
                  color: NutriCareColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Promo khusus pengguna dengan akun mahasiswa aktif ITS. Berlaku untuk 1 kali klaim per akun.',
                    style: AppText.meta.copyWith(height: 21.13 / 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTombolKlaim() {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: sudahKlaim || sedangKlaim ? null : klaim,
        icon: sedangKlaim
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(
                sudahKlaim ? Icons.check_circle : Icons.redeem_outlined,
                size: 18,
              ),
        label: Text(
          sudahKlaim
              ? 'E-Book sudah diklaim'
              : 'Klaim E-Book & reservasi Ahli Gizi',
        ),
        style: FilledButton.styleFrom(
          backgroundColor: NutriCareColors.forest,
          foregroundColor: Colors.white,
          disabledBackgroundColor: NutriCareColors.sage,
          disabledForegroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          textStyle: AppText.button,
        ),
      ),
    );
  }
}
