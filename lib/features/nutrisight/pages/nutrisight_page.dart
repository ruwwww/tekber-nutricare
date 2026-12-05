// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../../../core/app_routes.dart';
import '../../../core/design_tokens.dart';
import '../../../core/widgets/app_states.dart';
import '../../../shared/text_styles.dart';
import '../../../shared/widgets/brand_badge.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../promo/data/promo_repository.dart';
import '../../promo/pages/promo_page.dart';
import '../data/nutrisight_repository.dart';
import '../models/artikel.dart';
import '../widgets/artikel_image.dart';
import 'artikel_detail_page.dart';

// Halaman "Daftar Nutrisight" (Figma node 593:298 & 596:2024).
class NutriSightPage extends StatefulWidget {
  final NutriSightRepository repository;
  final PromoRepository promoRepository;

  // Dipanggil AppShell untuk pindah ke tab NutriPlate / Dokter.
  final VoidCallback? onBukaNutriPlate;
  final VoidCallback? onBukaDokter;

  const NutriSightPage({
    super.key,
    required this.repository,
    required this.promoRepository,
    this.onBukaNutriPlate,
    this.onBukaDokter,
  });

  @override
  State<NutriSightPage> createState() => _NutriSightPageState();
}

class _NutriSightPageState extends State<NutriSightPage> {
  final TextEditingController cariController = TextEditingController();

  List<Artikel> artikel = [];
  String? kategoriDipilih; // kode kategori DB, null = "Semua"
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadArtikel();
  }

  @override
  void dispose() {
    cariController.dispose();
    super.dispose();
  }

  Future<void> loadArtikel() async {
    try {
      final result = await widget.repository.ambilArtikel(
        kategori: kategoriDipilih,
        cari: cariController.text,
      );
      if (!mounted) return;
      setState(() {
        artikel = result;
        isLoading = false;
        error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        error = 'Gagal memuat artikel. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  void muatUlang() {
    setState(() => isLoading = true);
    loadArtikel();
  }

  void pilihKategori(String? kategori) {
    setState(() => kategoriDipilih = kategori);
    loadArtikel();
  }

  void bukaArtikel(Artikel a) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArtikelDetailPage(
          artikel: a,
          repository: widget.repository,
          onBukaNutriPlate: widget.onBukaNutriPlate,
          onBukaDokter: widget.onBukaDokter,
        ),
      ),
    );
  }

  void bukaPromo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PromoPage(
          repository: widget.promoRepository,
          onBukaDokter: widget.onBukaDokter,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.appBg,
      body: Column(
        children: [
          _buildTopBar(),
          Expanded(
            child: isLoading
                ? const LoadingState(pesan: 'Memuat artikel...')
                : error != null
                ? ErrorState(pesan: error!, onRetry: muatUlang)
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                    children: [
                      const Text(
                        'Wawasan gizi terkurasi untuk mahasiswa ITS',
                        style: TextStyle(
                          fontFamily: NutriCareText.family,
                          fontSize: 15,
                          height: 22 / 15,
                          color: NutriCareColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 24),
                      _buildPromoCard(),
                      const SizedBox(height: 24),
                      _buildSearchField(),
                      const SizedBox(height: 24),
                      _buildKategoriChips(),
                      const SizedBox(height: 24),
                      ..._buildDaftarArtikel(),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      color: Colors.white,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 20),
            child: Row(
              children: [
                const BrandBadge(),
                const SizedBox(width: 8),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ITS SURABAYA',
                      style: AppText.labelUpper.copyWith(
                        color: NutriCareColors.textSecondary,
                        height: 1,
                      ),
                    ),
                    const Text('Nutrisight', style: AppText.heading),
                  ],
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Notifikasi',
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.notifikasi),
                  icon: const Icon(
                    Icons.notifications_none_rounded,
                    size: 22,
                    color: NutriCareColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 4),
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

  Widget _buildPromoCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: NutriCareColors.forest,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Pill(
            text: 'E-BOOK GIZI LENGKAP',
            icon: Icons.menu_book_outlined,
            iconSize: 18,
            style: AppText.labelUpper,
          ),
          const SizedBox(height: 12),
          const Text(
            'Panduan makan sehat & hemat di Kantin ITS',
            style: TextStyle(
              fontFamily: NutriCareText.family,
              fontSize: 20,
              height: 27.5 / 20,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: bukaPromo,
            style: FilledButton.styleFrom(
              backgroundColor: NutriCareColors.wheat,
              foregroundColor: NutriCareColors.textPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              textStyle: AppText.button,
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Klaim e-book'),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return SizedBox(
      height: 44,
      child: TextField(
        controller: cariController,
        onChanged: (_) => loadArtikel(),
        textAlignVertical: TextAlignVertical.center,
        style: const TextStyle(
          fontFamily: NutriCareText.family,
          fontSize: 15,
          color: NutriCareColors.textPrimary,
        ),
        decoration: InputDecoration(
          hintText: 'Cari artikel gizi, tips kantin, atau alergi...',
          hintStyle: const TextStyle(
            fontFamily: NutriCareText.family,
            fontSize: 15,
            color: NutriCareColors.textSecondary,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 18,
            color: NutriCareColors.textSecondary,
          ),
          prefixIconConstraints: const BoxConstraints(minWidth: 44),
          filled: true,
          fillColor: NutriCareColors.surfaceSubtle,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: NutriCareColors.forest),
          ),
        ),
      ),
    );
  }

  Widget _buildKategoriChips() {
    final semua = <String?>[null, ...kategoriArtikelLabel.keys];
    return SizedBox(
      key: const ValueKey('kategori-chips'),
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: semua.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final kategori = semua[i];
          final aktif = kategori == kategoriDipilih;
          return Material(
            key: ValueKey('chip-${kategori ?? 'Semua'}'),
            color: aktif ? NutriCareColors.forest : Colors.white,
            shape: StadiumBorder(
              side: aktif
                  ? BorderSide.none
                  : const BorderSide(color: NutriCareColors.border),
            ),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => pilihKategori(kategori),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Text(
                  kategori == null ? 'Semua' : kategoriArtikelLabel[kategori]!,
                  style: AppText.pill.copyWith(
                    color: aktif ? Colors.white : NutriCareColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  List<Widget> _buildDaftarArtikel() {
    if (artikel.isEmpty) {
      return [
        const EmptyState(
          ikon: Icons.search_off_rounded,
          judul: 'Belum ada artikel',
          pesan: 'Coba kata kunci atau kategori lain.',
        ),
      ];
    }

    final unggulan = artikel.first;
    final lainnya = artikel.skip(1).toList();

    return [
      _buildFeaturedCard(unggulan),
      if (lainnya.isNotEmpty) ...[
        const SizedBox(height: 24),
        Row(
          children: [
            const Expanded(
              child: Text('Artikel terbaru', style: AppText.heading),
            ),
            TextButton(
              onPressed: () {
                cariController.clear();
                pilihKategori(null);
              },
              style: TextButton.styleFrom(
                foregroundColor: NutriCareColors.forest,
                textStyle: AppText.pill,
              ),
              child: const Text('Lihat semua'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (final a in lainnya) ...[
          _buildArtikelCard(a),
          const SizedBox(height: 16),
        ],
      ],
    ];
  }

  Widget _buildFeaturedCard(Artikel a) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => bukaArtikel(a),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 350 / 218.75,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ArtikelImage(a.sampul),
                  const Positioned(
                    left: 12,
                    top: 12,
                    child: Pill(
                      text: 'Tervalidasi gizi',
                      background: NutriCareColors.leaf,
                      foreground: Colors.white,
                      icon: Icons.check_circle_outline,
                      style: AppText.labelUpper,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Pill(text: a.labelKategori),
                  const SizedBox(height: 12),
                  Text(
                    a.judul,
                    style: AppText.heading.copyWith(height: 23.38 / 17),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          a.peninjau,
                          style: AppText.meta,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const Icon(
                        Icons.schedule,
                        size: 18,
                        color: NutriCareColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text('${a.menitBaca} mnt baca', style: AppText.meta),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildArtikelCard(Artikel a) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => bukaArtikel(a),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: ArtikelImage(a.sampul, width: 96, height: 96),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            a.labelKategori,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.labelUpper.copyWith(
                              color: NutriCareColors.forest,
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.check_circle_outline,
                          size: 14,
                          color: NutriCareColors.forest,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Tervalidasi',
                          style: AppText.meta.copyWith(
                            color: NutriCareColors.forest,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      a.judul,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: NutriCareText.family,
                        fontSize: 15,
                        height: 20.63 / 15,
                        fontWeight: FontWeight.w600,
                        color: NutriCareColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      a.penulis,
                      style: AppText.meta,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text('${a.menitBaca} mnt baca', style: AppText.meta),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
