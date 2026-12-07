import 'package:flutter/material.dart';

import '../../../core/foto.dart';
import '../../../core/demo_session.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../data/nutriplate_repository.dart';
import '../models/menu.dart';
import '../widgets/catat_menu.dart';

class MenuDetailPage extends StatefulWidget {
  final Menu menu;
  final NutriPlateRepository repository;
  final DemoSession session;

  const MenuDetailPage({
    super.key,
    required this.menu,
    required this.repository,
    this.session = demoSession,
  });

  @override
  State<MenuDetailPage> createState() => _MenuDetailPageState();
}

class _MenuDetailPageState extends State<MenuDetailPage> {
  int _porsi = 1;
  late String _waktuMakan = waktuMakanDariJam(DateTime.now());
  final Set<int> _opsiTerpilih = {};

  List<MenuReview> _ulasan = [];
  bool _loadingUlasan = true;
  String? _errorUlasan;
  double _sisaKalori = 0;

  Menu get _menu => widget.menu;
  DemoSession get _session => widget.session;

  List<MenuAlergen> get _alergenCocok => _menu.alergenCocok(_session.alergi);

  MenuReview? get _ulasanSaya {
    for (final u in _ulasan) {
      if (u.milikSaya) return u;
    }
    return null;
  }

  double get _ratingRataRata => _ulasan.isEmpty
      ? 0
      : _ulasan.fold(0, (sum, u) => sum + u.rating) / _ulasan.length;

  @override
  void initState() {
    super.initState();
    _muatUlasan();
    _muatSisaKalori();
  }

  Future<void> _muatUlasan() async {
    setState(() {
      _loadingUlasan = true;
      _errorUlasan = null;
    });
    try {
      final hasil = await widget.repository.ambilUlasan(_menu.id);
      setState(() {
        _ulasan = hasil;
        _loadingUlasan = false;
      });
    } catch (e) {
      setState(() {
        _errorUlasan = 'Gagal memuat ulasan: $e';
        _loadingUlasan = false;
      });
    }
  }

  Future<void> _muatSisaKalori() async {
    try {
      final total = await widget.repository.totalKaloriHariIni();
      if (mounted) {
        setState(() => _sisaKalori = _session.targetKalori - total);
      }
    } catch (_) {
      // Sisa kalori bersifat pelengkap; biarkan 0 bila gagal.
    }
  }

  Future<void> _catat() async {
    final opsi = _menu.opsiPesan
        .where((o) => _opsiTerpilih.contains(o.id))
        .map((o) => o.label)
        .join('; ');
    final berhasil = await catatMenuKeDiary(
      context,
      repository: widget.repository,
      menu: _menu,
      porsi: _porsi.toDouble(),
      waktuMakan: _waktuMakan,
      catatan: opsi.isEmpty ? null : opsi,
      session: _session,
    );
    if (berhasil) _muatSisaKalori();
  }

  Future<void> _tulisUlasan() async {
    final milikSaya = _ulasanSaya;
    final ratingAwal = milikSaya?.rating ?? 5;
    final controller = TextEditingController(text: milikSaya?.ulasan ?? '');
    var rating = ratingAwal;

    final terkirim = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return NutriCareTheme(
          child: StatefulBuilder(
            builder: (context, setSheetState) => Padding(
              padding: EdgeInsets.fromLTRB(
                NutriCareSpacing.lg,
                NutriCareSpacing.lg,
                NutriCareSpacing.lg,
                NutriCareSpacing.lg + MediaQuery.of(context).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milikSaya == null ? 'Tulis ulasan' : 'Ubah ulasan',
                    style: NutriCareText.title,
                  ),
                  const SizedBox(height: NutriCareSpacing.sm),
                  Row(
                    children: [
                      for (var i = 1; i <= 5; i++)
                        IconButton(
                          tooltip: 'Beri rating $i',
                          onPressed: () => setSheetState(() => rating = i),
                          icon: Icon(
                            i <= rating
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            color: NutriCareColors.warning,
                            size: 32,
                          ),
                        ),
                    ],
                  ),
                  TextField(
                    controller: controller,
                    maxLines: 3,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'Ceritakan pengalamanmu (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: NutriCareSpacing.sm),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Kirim ulasan'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (terkirim != true || !mounted) return;

    try {
      await widget.repository.kirimUlasan(
        menuId: _menu.id,
        rating: rating,
        ulasan: controller.text,
      );
      if (!mounted) return;
      tampilkanSnackBar(
        context,
        milikSaya == null ? 'Ulasan terkirim.' : 'Ulasan diperbarui.',
      );
      _muatUlasan();
    } catch (e) {
      if (mounted) tampilkanSnackBar(context, 'Gagal mengirim ulasan: $e');
    }
    // Controller tidak di-dispose manual: sheet masih beranimasi keluar.
  }

  void _lihatSemuaUlasan() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => NutriCareTheme(
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          maxChildSize: 0.9,
          builder: (context, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(NutriCareSpacing.md),
                child: Text(
                  'Ulasan anak ITS (${_ulasan.length})',
                  style: NutriCareText.title,
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: scrollController,
                  itemCount: _ulasan.length,
                  itemBuilder: (context, i) => KartuUlasan(ulasan: _ulasan[i]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NutriCareTheme(
      child: Scaffold(
        appBar: const NutriCareAppBar(title: 'Detail menu'),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(
            NutriCareSpacing.screenMargin,
            0,
            NutriCareSpacing.screenMargin,
            NutriCareSpacing.xl,
          ),
          children: [
            Chip(
              avatar: const Icon(Icons.storefront_rounded, size: 18),
              label: Text(_menu.stan.lokasiKantin),
              backgroundColor: NutriCareColors.surface,
              side: BorderSide.none,
            ),
            const SizedBox(height: NutriCareSpacing.xs),
            _buildHero(),
            const SizedBox(height: NutriCareSpacing.md),
            _buildJudulHarga(),
            if (_alergenCocok.isNotEmpty) ...[
              const SizedBox(height: NutriCareSpacing.md),
              _buildPeringatanAlergen(),
            ],
            const SizedBox(height: NutriCareSpacing.md),
            _buildNilaiGizi(),
            const SizedBox(height: NutriCareSpacing.md),
            _buildKomposisi(),
            const SizedBox(height: NutriCareSpacing.md),
            _buildUlasan(),
          ],
        ),
        bottomNavigationBar: _buildBarBawah(),
      ),
    );
  }

  Widget _buildHero() {
    final buka = _menu.stan.isBuka(DateTime.now());
    return FotoPlaceholder(
      aset: fotoMenu(_menu.nama),
      tinggi: 260,
      overlay: Container(
        padding: const EdgeInsets.all(NutriCareSpacing.sm),
        // Gelapkan bagian bawah supaya teks putih terbaca di atas foto.
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.center,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Color(0xB3000000)],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _BadgeHero(
                  teks: buka ? 'Buka' : 'Tutup',
                  ikon: buka ? Icons.circle : Icons.do_not_disturb_on_rounded,
                  warnaIkon: buka
                      ? NutriCareColors.leaf
                      : NutriCareColors.error,
                ),
                const Spacer(),
                _BadgeHero(teks: 'Stan No. ${_menu.stan.nomorStan}'),
              ],
            ),
            const Spacer(),
            Text(
              '${_menu.stan.lokasiKantin} · Stan ${_menu.stan.nama}',
              style: NutriCareText.caption.copyWith(
                color: NutriCareColors.textOnBrand,
              ),
            ),
            const SizedBox(height: NutriCareSpacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _BadgeHero(
                  teks: formatDesimal(_ratingRataRata),
                  ikon: Icons.star_rounded,
                  warnaIkon: NutriCareColors.warning,
                ),
                const SizedBox(width: NutriCareSpacing.xs),
                Expanded(
                  child: Text(
                    '(${_ulasan.length} ulasan mahasiswa)',
                    style: NutriCareText.caption.copyWith(
                      color: NutriCareColors.textOnBrand,
                    ),
                  ),
                ),
                _BadgeHero(teks: '${_menu.sumberGizi}\nKEMENKES'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildJudulHarga() {
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(_menu.nama, style: NutriCareText.heading2)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Harga mahasiswa',
                    style: NutriCareText.caption.copyWith(
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                  Text(
                    formatRupiah(_menu.harga),
                    style: NutriCareText.heading2.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (_menu.deskripsi.isNotEmpty)
            Text(
              _menu.deskripsi,
              style: NutriCareText.body.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
          const SizedBox(height: NutriCareSpacing.sm),
          _buildKesesuaian(),
        ],
      ),
    );
  }

  Widget _buildKesesuaian() {
    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.sm),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(NutriCareRadius.input),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            backgroundColor: NutriCareColors.forest,
            child: Icon(
              Icons.lightbulb_outline_rounded,
              color: NutriCareColors.textOnBrand,
            ),
          ),
          const SizedBox(width: NutriCareSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Cocok untukmu', style: NutriCareText.button),
                Text(
                  'Menyerap ${formatRibuan(_menu.kalori)} kkal dari sisa kuota '
                  'kalorimu hari ini (${formatRibuan(_sisaKalori)} kkal tersisa).',
                  style: NutriCareText.caption.copyWith(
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

  Widget _buildPeringatanAlergen() {
    return NutriCard(
      color: NutriCareColors.warningBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: NutriCareColors.warning,
              ),
              const SizedBox(width: NutriCareSpacing.xs),
              Expanded(
                child: Text(
                  'Peringatan Alergen Otomatis',
                  style: NutriCareText.button,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: NutriCareSpacing.sm,
                  vertical: NutriCareSpacing.xxs,
                ),
                decoration: BoxDecoration(
                  color: NutriCareColors.surface,
                  borderRadius: BorderRadius.circular(NutriCareRadius.full),
                ),
                child: Text(
                  'Penting',
                  style: NutriCareText.caption.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          Text(
            'Hidangan ini mengandung '
            '${_alergenCocok.map((a) => a.nama).join(', ')} '
            '${_alergenCocok.first.keterangan}.',
            style: NutriCareText.caption,
          ),
          if (_menu.opsiPesan.isNotEmpty) ...[
            const SizedBox(height: NutriCareSpacing.md),
            Text(
              'OPSI PESAN KE ${_menu.stan.namaPenjual.toUpperCase()}:',
              style: NutriCareText.overline.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
            const SizedBox(height: NutriCareSpacing.xs),
            Wrap(
              spacing: NutriCareSpacing.xs,
              runSpacing: NutriCareSpacing.xs,
              children: [
                for (final opsi in _menu.opsiPesan)
                  FilterChip(
                    label: Text(opsi.label),
                    selected: _opsiTerpilih.contains(opsi.id),
                    onSelected: (v) => setState(() {
                      if (v) {
                        _opsiTerpilih.add(opsi.id);
                      } else {
                        _opsiTerpilih.remove(opsi.id);
                      }
                    }),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNilaiGizi() {
    final akg = _menu.persenAkg(_session.targetKalori).round();
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'STANDAR GIZI KAMPUS',
                      style: NutriCareText.overline.copyWith(
                        color: NutriCareColors.textSecondary,
                      ),
                    ),
                    Text('Informasi nilai gizi', style: NutriCareText.title),
                  ],
                ),
              ),
              Text('Per porsi ${_menu.porsi}', style: NutriCareText.caption),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(NutriCareSpacing.md),
            decoration: BoxDecoration(
              color: NutriCareColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(NutriCareRadius.input),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total energi porsi',
                        style: NutriCareText.caption.copyWith(
                          color: NutriCareColors.textSecondary,
                        ),
                      ),
                      Text.rich(
                        TextSpan(
                          text: formatRibuan(_menu.kalori),
                          style: NutriCareText.display,
                          children: [
                            TextSpan(
                              text: ' kkal',
                              style: NutriCareText.title.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '$akg% AKG harian mahasiswa',
                        style: NutriCareText.caption,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (_menu.isTinggiProtein)
                      Text(
                        'Tinggi Protein',
                        style: NutriCareText.caption.copyWith(
                          color: NutriCareColors.leaf,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Text(
                      'Kebutuhan harian\n'
                      '${formatRibuan(_session.targetKalori)} kkal',
                      textAlign: TextAlign.end,
                      style: NutriCareText.overline.copyWith(
                        color: NutriCareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Row(
            children: [
              _Makro(
                label: 'Protein',
                gram: _menu.proteinG,
                persen: _menu.kalori <= 0
                    ? 0
                    : (_menu.proteinG * 4 / _menu.kalori * 100).round(),
                warna: NutriCareColors.leaf,
              ),
              _Makro(
                label: 'Karbo',
                gram: _menu.karboG,
                persen: _menu.kalori <= 0
                    ? 0
                    : (_menu.karboG * 4 / _menu.kalori * 100).round(),
                warna: NutriCareColors.warning,
              ),
              _Makro(
                label: 'Lemak',
                gram: _menu.lemakG,
                persen: _menu.kalori <= 0
                    ? 0
                    : (_menu.lemakG * 9 / _menu.kalori * 100).round(),
                warna: NutriCareColors.leaf,
              ),
            ],
          ),
          if (_menu.seratG != null) ...[
            const SizedBox(height: NutriCareSpacing.sm),
            Container(
              padding: const EdgeInsets.all(NutriCareSpacing.sm),
              decoration: BoxDecoration(
                color: NutriCareColors.successBg,
                borderRadius: BorderRadius.circular(NutriCareRadius.input),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.eco_rounded,
                    size: 18,
                    color: NutriCareColors.leaf,
                  ),
                  const SizedBox(width: NutriCareSpacing.xs),
                  Expanded(
                    child: Text(
                      'Serat pangan alami',
                      style: NutriCareText.caption,
                    ),
                  ),
                  Text(
                    '${formatDesimal(_menu.seratG!)} gram (Tinggi)',
                    style: NutriCareText.caption.copyWith(
                      color: NutriCareColors.leaf,
                      fontWeight: FontWeight.w700,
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

  Widget _buildKomposisi() {
    // Klaim "Higienis Grade A" & "Audit sanitasi ITS Medical Center"
    // dihapus sesuai D-20/K3.
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Komposisi & higienitas', style: NutriCareText.title),
          const SizedBox(height: NutriCareSpacing.sm),
          for (final bahan in _menu.komposisi)
            Padding(
              padding: const EdgeInsets.only(bottom: NutriCareSpacing.xs),
              child: Row(
                children: [
                  const Icon(
                    Icons.circle,
                    size: 8,
                    color: NutriCareColors.leaf,
                  ),
                  const SizedBox(width: NutriCareSpacing.sm),
                  Expanded(child: Text(bahan, style: NutriCareText.caption)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUlasan() {
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Ulasan anak ITS', style: NutriCareText.title),
              ),
              TextButton(
                onPressed: _ulasan.isEmpty ? null : _lihatSemuaUlasan,
                child: const Text('Lihat semua'),
              ),
            ],
          ),
          if (_loadingUlasan)
            const LoadingState(pesan: 'Memuat ulasan...')
          else if (_errorUlasan != null)
            ErrorState(pesan: _errorUlasan!, onRetry: _muatUlasan)
          else if (_ulasan.isEmpty)
            const EmptyState(
              ikon: Icons.rate_review_outlined,
              judul: 'Belum ada ulasan',
              pesan: 'Jadilah yang pertama menilai menu ini.',
            )
          else
            KartuUlasan(ulasan: _ulasan.first),
          const SizedBox(height: NutriCareSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _tulisUlasan,
              icon: const Icon(Icons.rate_review_outlined),
              label: Text(
                _ulasanSaya == null ? 'Tulis ulasan' : 'Ubah ulasan saya',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarBawah() {
    return Material(
      color: NutriCareColors.surface,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(NutriCareSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(NutriCareSpacing.xxs),
                decoration: BoxDecoration(
                  color: NutriCareColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(NutriCareRadius.full),
                ),
                child: Row(
                  children: [
                    for (final entry in waktuMakanLabel.entries)
                      Expanded(
                        child: Material(
                          color: _waktuMakan == entry.key
                              ? NutriCareColors.forest
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(
                            NutriCareRadius.full,
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              NutriCareRadius.full,
                            ),
                            onTap: () =>
                                setState(() => _waktuMakan = entry.key),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: NutriCareSpacing.sm,
                                horizontal: NutriCareSpacing.xxs,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  entry.value,
                                  style: NutriCareText.caption.copyWith(
                                    color: _waktuMakan == entry.key
                                        ? NutriCareColors.textOnBrand
                                        : NutriCareColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: NutriCareSpacing.sm),
              Row(
                children: [
                  _TombolStepper(
                    ikon: Icons.remove_rounded,
                    label: 'Kurangi porsi',
                    onPressed: _porsi > 1
                        ? () => setState(() => _porsi--)
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text('$_porsi', style: NutriCareText.title),
                  ),
                  _TombolStepper(
                    ikon: Icons.add_rounded,
                    label: 'Tambah porsi',
                    onPressed: () => setState(() => _porsi++),
                  ),
                  const SizedBox(width: NutriCareSpacing.sm),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _catat,
                      icon: const Icon(Icons.playlist_add_rounded),
                      label: Column(
                        children: [
                          const Text('Catat ke Nutri Track'),
                          Text(
                            '${formatRibuan(_menu.kaloriUntuk(_porsi.toDouble()))} kkal',
                            style: NutriCareText.caption.copyWith(
                              color: NutriCareColors.textOnBrandMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BadgeHero extends StatelessWidget {
  final String teks;
  final IconData? ikon;
  final Color? warnaIkon;

  const _BadgeHero({required this.teks, this.ikon, this.warnaIkon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: NutriCareSpacing.sm,
        vertical: NutriCareSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.full),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (ikon != null) ...[
            Icon(ikon, size: 12, color: warnaIkon),
            const SizedBox(width: 4),
          ],
          Text(teks, style: NutriCareText.caption.copyWith(fontSize: 12)),
        ],
      ),
    );
  }
}

class _Makro extends StatelessWidget {
  final String label;
  final double gram;
  final int persen;
  final Color warna;

  const _Makro({
    required this.label,
    required this.gram,
    required this.persen,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: const EdgeInsets.all(NutriCareSpacing.xs),
        decoration: BoxDecoration(
          color: NutriCareColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(NutriCareRadius.input),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text.rich(
              TextSpan(
                text: label,
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
                children: [
                  TextSpan(
                    text: ' $persen%',
                    style: NutriCareText.overline.copyWith(color: warna),
                  ),
                ],
              ),
            ),
            Text(
              '${formatDesimal(gram)} g',
              style: NutriCareText.title.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: NutriCareSpacing.xxs),
            LinearProgressIndicator(
              value: (persen / 100).clamp(0, 1),
              color: warna,
              backgroundColor: NutriCareColors.disabledBg,
              minHeight: 6,
              borderRadius: BorderRadius.circular(NutriCareRadius.full),
            ),
          ],
        ),
      ),
    );
  }
}

class _TombolStepper extends StatelessWidget {
  final IconData ikon;
  final String label;
  final VoidCallback? onPressed;

  const _TombolStepper({
    required this.ikon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: IconButton.outlined(
        tooltip: label,
        onPressed: onPressed,
        icon: Icon(ikon),
      ),
    );
  }
}

class KartuUlasan extends StatelessWidget {
  final MenuReview ulasan;

  const KartuUlasan({super.key, required this.ulasan});

  @override
  Widget build(BuildContext context) {
    final hari = DateTime.now().difference(ulasan.createdAt).inDays;
    final waktu = hari <= 0
        ? 'Hari ini'
        : hari == 1
        ? 'Kemarin'
        : formatTanggalSingkat(ulasan.createdAt);
    return Container(
      margin: const EdgeInsets.only(bottom: NutriCareSpacing.sm),
      padding: const EdgeInsets.all(NutriCareSpacing.sm),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(NutriCareRadius.input),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: NutriCareColors.mist,
                backgroundImage: fotoPengulas(ulasan.namaTampil) == null
                    ? null
                    : AssetImage(fotoPengulas(ulasan.namaTampil)!),
                child: fotoPengulas(ulasan.namaTampil) != null
                    ? null
                    : const Icon(
                        Icons.person_rounded,
                        size: 18,
                        color: NutriCareColors.forest,
                      ),
              ),
              const SizedBox(width: NutriCareSpacing.xs),
              Expanded(
                child: Text(
                  ulasan.namaTampil,
                  style: NutriCareText.caption.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(waktu, style: NutriCareText.overline),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.xxs),
          RatingBintang(rating: ulasan.rating),
          if (ulasan.ulasan?.isNotEmpty ?? false) ...[
            const SizedBox(height: NutriCareSpacing.xxs),
            Text('"${ulasan.ulasan}"', style: NutriCareText.caption),
          ],
        ],
      ),
    );
  }
}
