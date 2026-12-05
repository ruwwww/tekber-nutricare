// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../../../core/app_routes.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../shared/text_styles.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../data/nutrisight_repository.dart';
import '../models/artikel.dart';
import '../widgets/artikel_image.dart';

const List<String> _namaBulan = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

// Halaman detail artikel NutriSight (Figma node 558:3699).
class ArtikelDetailPage extends StatefulWidget {
  final Artikel artikel;
  final NutriSightRepository repository;
  final VoidCallback? onBukaNutriPlate;
  final VoidCallback? onBukaDokter;

  const ArtikelDetailPage({
    super.key,
    required this.artikel,
    required this.repository,
    this.onBukaNutriPlate,
    this.onBukaDokter,
  });

  @override
  State<ArtikelDetailPage> createState() => _ArtikelDetailPageState();
}

class _ArtikelDetailPageState extends State<ArtikelDetailPage> {
  // Diatur tombol A- / A+ untuk memperbesar teks isi artikel.
  double skalaTeks = 1.0;
  List<Artikel> terkait = [];

  Artikel get a => widget.artikel;

  @override
  void initState() {
    super.initState();
    widget.repository
        .ambilArtikelTerkait(a.id)
        .then((result) {
          if (mounted) setState(() => terkait = result);
        })
        // Artikel terkait hanya pelengkap: kalau gagal, bagiannya disembunyikan.
        .catchError((_) {});
  }

  void ubahSkala(double delta) {
    setState(() => skalaTeks = (skalaTeks + delta).clamp(0.85, 1.3));
  }

  String formatTanggal(DateTime t) =>
      '${t.day} ${_namaBulan[t.month - 1]} ${t.year}';

  // Tutup halaman artikel lalu pindah ke tab lain di AppShell.
  void kembaliLalu(VoidCallback? pindahTab, String halaman) {
    if (pindahTab == null) {
      Navigator.pushNamed(context, '/$halaman');
      return;
    }
    Navigator.popUntil(context, (route) => route.isFirst);
    pindahTab();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.appBg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 52),
              children: [
                _buildMeta(),
                const SizedBox(height: 12),
                _buildHeroImage(),
                if (a.ringkasan.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _buildRingkasan(),
                ],
                const SizedBox(height: 24),
                for (final p in a.paragraf) ...[
                  Text(p, style: _bodyStyle),
                  const SizedBox(height: 16),
                ],
                if (a.daftarMenu.isNotEmpty) _buildDaftarMenu(),
                if (a.paragrafPiring != null) _buildPorsiSeimbang(),
                const SizedBox(height: 8),
                _buildDisclaimer(),
                const SizedBox(height: 32),
                _buildNutriPlateCta(),
                const SizedBox(height: 16),
                _buildKonsultasiCta(),
                if (terkait.isNotEmpty) ...[
                  const SizedBox(height: 32),
                  _buildArtikelTerkait(),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  TextStyle get _bodyStyle => TextStyle(
    fontFamily: NutriCareText.family,
    fontSize: 15 * skalaTeks,
    height: 24.38 / 15,
    color: NutriCareColors.textPrimary,
  );

  Widget _buildHeader() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 20),
            child: Row(
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Kembali'),
                  style: TextButton.styleFrom(
                    foregroundColor: NutriCareColors.forest,
                    textStyle: AppText.button,
                    minimumSize: const Size(44, 44),
                  ),
                ),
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

  Widget _buildMeta() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Pill(
          text: '${a.labelKategori.toUpperCase()} · MAHASISWA ITS',
          icon: Icons.restaurant_outlined,
          style: AppText.labelUpper,
        ),
        const SizedBox(height: 4),
        const Pill(
          text: 'Tervalidasi Gizi',
          background: NutriCareColors.surfaceSubtle,
          foreground: NutriCareColors.textSecondary,
          icon: Icons.verified_outlined,
          style: AppText.meta,
        ),
        const SizedBox(height: 12),
        Text(
          a.judul,
          style: const TextStyle(
            fontFamily: NutriCareText.family,
            fontSize: 24,
            height: 30 / 24,
            fontWeight: FontWeight.w700,
            color: NutriCareColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: NutriCareColors.surfaceSubtle,
              child: Text(a.inisialPenulis, style: AppText.heading),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: 'Ditulis oleh ',
                      children: [
                        TextSpan(
                          text: a.penulis,
                          style: const TextStyle(
                            fontFamily: NutriCareText.family,
                            fontWeight: FontWeight.w700,
                            color: NutriCareColors.forest,
                          ),
                        ),
                      ],
                    ),
                    overflow: TextOverflow.ellipsis,
                    style: AppText.pill.copyWith(
                      color: NutriCareColors.textPrimary,
                    ),
                  ),
                  Text(
                    'Ditinjau ${a.peninjau} · ${formatTanggal(a.tanggal)}',
                    style: AppText.meta.copyWith(height: 16.25 / 13),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildFontScaler(),
          ],
        ),
      ],
    );
  }

  Widget _buildFontScaler() {
    Widget tombol(String label, String tooltip, double delta, Color warna) {
      return Tooltip(
        message: tooltip,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => ubahSkala(delta),
          child: SizedBox(
            width: 28,
            height: 28,
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: NutriCareText.family,
                  fontSize: delta < 0 ? 13 : 14,
                  fontWeight: FontWeight.w700,
                  color: warna,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          tombol('A-', 'Kecilkan teks', -0.1, NutriCareColors.textSecondary),
          tombol('A+', 'Besarkan teks', 0.1, NutriCareColors.forest),
        ],
      ),
    );
  }

  Widget _buildHeroImage() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          AspectRatio(aspectRatio: 350 / 196.88, child: ArtikelImage(a.gambar)),
          if (a.captionGambar != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: NutriCareColors.border.withValues(alpha: 0.4),
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.photo_camera_outlined,
                      size: 18,
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      a.captionGambar!,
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

  Widget _buildRingkasan() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceWarm,
        border: Border.all(color: NutriCareColors.wheat),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: const BoxDecoration(
                  color: NutriCareColors.wheat,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.bolt,
                  size: 18,
                  color: NutriCareColors.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Ringkasan kilat mahasiswa',
                  style: TextStyle(
                    fontFamily: NutriCareText.family,
                    fontSize: 17,
                    height: 24 / 17,
                    fontWeight: FontWeight.w700,
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          for (final poin in a.ringkasan) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.check_circle,
                    size: 18,
                    color: NutriCareColors.forest,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: poin.judul,
                      style: const TextStyle(
                        fontFamily: NutriCareText.family,
                        fontWeight: FontWeight.w600,
                      ),
                      children: [
                        TextSpan(
                          text: ' ${poin.isi}',
                          style: const TextStyle(
                            fontFamily: NutriCareText.family,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    style: TextStyle(
                      fontFamily: NutriCareText.family,
                      fontSize: 13 * skalaTeks,
                      height: 18 / 13,
                      color: NutriCareColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubJudul(IconData icon, String judul) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Icon(icon, size: 18, color: NutriCareColors.forest),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            judul,
            style: const TextStyle(
              fontFamily: NutriCareText.family,
              fontSize: 20,
              height: 28 / 20,
              fontWeight: FontWeight.w700,
              color: NutriCareColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDaftarMenu() {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSubJudul(
            Icons.restaurant_menu,
            'Daftar menu protein hemat di Kantin Pusat ITS',
          ),
          const SizedBox(height: 4),
          const Text(
            'Data harga dan takaran per porsi validasi survei lapangan minggu ini:',
            style: AppText.meta,
          ),
          const SizedBox(height: 16),
          for (final menu in a.daftarMenu) ...[
            _buildMenuCard(menu),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget _buildMenuCard(MenuProtein menu) {
    Widget statBox(String label, String nilai, Color warna) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          decoration: BoxDecoration(
            color: NutriCareColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Text(
                label,
                textAlign: TextAlign.center,
                style: AppText.labelUpper.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
              ),
              Text(
                nilai,
                textAlign: TextAlign.center,
                style: AppText.pill.copyWith(
                  fontWeight: FontWeight.w700,
                  color: warna,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: NutriCareColors.border.withValues(alpha: 0.5),
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(
                      text: menu.stan,
                      background: NutriCareColors.surfaceSubtle,
                      foreground: NutriCareColors.forest,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      style: AppText.pill.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      menu.nama,
                      style: const TextStyle(
                        fontFamily: NutriCareText.family,
                        fontSize: 17,
                        height: 24 / 17,
                        fontWeight: FontWeight.w700,
                        color: NutriCareColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                formatRupiah(menu.harga),
                style: const TextStyle(
                  fontFamily: NutriCareText.family,
                  fontSize: 17,
                  height: 24 / 17,
                  fontWeight: FontWeight.w700,
                  color: NutriCareColors.forest,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.only(top: 8),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: NutriCareColors.border.withValues(alpha: 0.3),
                ),
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  statBox(
                    'PROTEIN',
                    '${menu.proteinG} gram',
                    NutriCareColors.leaf,
                  ),
                  const SizedBox(width: 8),
                  statBox(
                    'KALORI',
                    '${menu.kalori} kkal',
                    NutriCareColors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  statBox(
                    'BIAYA/G PROT',
                    '${formatRupiah(menu.biayaPerGram)}/g',
                    NutriCareColors.forest,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPorsiSeimbang() {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSubJudul(
            Icons.pie_chart_outline,
            'Visual porsi seimbang versi anak kampus',
          ),
          const SizedBox(height: 12),
          Text(a.paragrafPiring!, style: _bodyStyle),
          if (a.gambarPiring != null) ...[
            const SizedBox(height: 16),
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(
                  color: NutriCareColors.border.withValues(alpha: 0.4),
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 348 / 195.75,
                    child: ArtikelImage(a.gambarPiring!),
                  ),
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 18,
                          color: NutriCareColors.forest,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Komposisi Piring: 1/2 Sayur/Serat, 1/4 Karbohidrat, 1/4 Lauk Protein',
                            style: TextStyle(
                              fontFamily: NutriCareText.family,
                              fontSize: 13,
                              height: 18 / 13,
                              fontWeight: FontWeight.w600,
                              color: NutriCareColors.forest,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDisclaimer() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceSubtle,
        border: Border.all(
          color: NutriCareColors.border.withValues(alpha: 0.6),
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.health_and_safety_outlined,
              size: 18,
              color: NutriCareColors.textSecondary,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: 'Disclaimer Medis:',
                style: TextStyle(
                  fontFamily: NutriCareText.family,
                  fontWeight: FontWeight.w600,
                  color: NutriCareColors.textPrimary,
                ),
                children: [
                  TextSpan(
                    text: ' Artikel ini disusun semata-mata untuk tujuan edukasi pola makan sehat mahasiswa dan bukan merupakan saran diagnosis medis individual. Konsultasikan kondisi intoleransi alergi atau kebutuhan kalori spesifikmu langsung ke tenaga medis / Ahli Gizi ITS.',
                    style: TextStyle(
                      fontFamily: NutriCareText.family,
                      fontWeight: FontWeight.w500,
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                ],
              ),
              style: TextStyle(
                fontFamily: NutriCareText.family,
                fontSize: 13,
                height: 21.13 / 13,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNutriPlateCta() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: NutriCareColors.forest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.storefront_outlined, size: 24, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cari menu ini di NutriPlate kantin',
                  style: TextStyle(
                    fontFamily: NutriCareText.family,
                    fontSize: 17,
                    height: 24 / 17,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Ingin langsung tahu stan mana saja yang menyajikan lauk berprotein tinggi saat ini? Cek ketersediaan dan kalkulasi otomatis gizinya.',
            style: TextStyle(
              fontFamily: NutriCareText.family,
              fontSize: 13,
              height: 21.13 / 13,
              fontWeight: FontWeight.w500,
              color: NutriCareColors.textOnBrandMuted,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () =>
                  kembaliLalu(widget.onBukaNutriPlate, 'nutriplate'),
              icon: const Icon(Icons.restaurant, size: 18),
              label: const Text('Buka NutriPlate Kantin ITS'),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: NutriCareColors.forest,
                padding: const EdgeInsets.symmetric(vertical: 12),
                textStyle: AppText.button,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKonsultasiCta() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(
          color: NutriCareColors.border.withValues(alpha: 0.6),
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'KONSULTASI KAMPUS',
            style: AppText.labelUpper.copyWith(color: NutriCareColors.leaf),
          ),
          const Text(
            'Jadwal Sesi Ahli Gizi Kampus',
            style: TextStyle(
              fontFamily: NutriCareText.family,
              fontSize: 13,
              height: 18 / 13,
              fontWeight: FontWeight.w700,
              color: NutriCareColors.textPrimary,
            ),
          ),
          const Text(
            'Tanya jawab langsung bersama dr. Sari (Gratis)',
            style: AppText.meta,
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => kembaliLalu(widget.onBukaDokter, 'dokter'),
            style: FilledButton.styleFrom(
              backgroundColor: NutriCareColors.forest,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              minimumSize: const Size(110, 36),
              textStyle: AppText.meta,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Reservasi',
                  style: TextStyle(
                    fontFamily: NutriCareText.family,
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.arrow_forward, size: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildArtikelTerkait() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Artikel terkait',
                style: TextStyle(
                  fontFamily: NutriCareText.family,
                  fontSize: 17,
                  height: 24 / 17,
                  fontWeight: FontWeight.w700,
                  color: NutriCareColors.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.maybePop(context),
              style: TextButton.styleFrom(
                foregroundColor: NutriCareColors.forest,
                textStyle: AppText.pill,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Lihat semua'),
                  Icon(Icons.chevron_right, size: 18),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 200,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            itemCount: terkait.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _buildKartuTerkait(terkait[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildKartuTerkait(Artikel t) {
    return SizedBox(
      width: 220,
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: NutriCareColors.border.withValues(alpha: 0.5),
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => ArtikelDetailPage(
                artikel: t,
                repository: widget.repository,
                onBukaNutriPlate: widget.onBukaNutriPlate,
                onBukaDokter: widget.onBukaDokter,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 96,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: ArtikelImage(t.sampul),
                      ),
                      Positioned(
                        left: 8,
                        top: 8,
                        right: 8,
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Pill(
                            text: t.labelKategori.toUpperCase(),
                            background: Colors.white,
                            foreground: NutriCareColors.forest,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            style: AppText.pill.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.judul,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: NutriCareText.family,
                    fontSize: 13,
                    height: 18 / 13,
                    fontWeight: FontWeight.w700,
                    color: NutriCareColors.textPrimary,
                  ),
                ),
                const Spacer(),
                Text('${t.menitBaca} menit baca', style: AppText.meta),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
