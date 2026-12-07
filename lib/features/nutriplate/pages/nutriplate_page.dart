import 'package:flutter/material.dart';

import '../../../core/demo_session.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../data/menu_rules.dart';
import '../data/nutriplate_repository.dart';
import '../models/menu.dart';
import '../widgets/catat_menu.dart';
import '../widgets/menu_cards.dart';
import 'kelola_menu_page.dart';
import 'menu_detail_page.dart';

class NutriPlatePage extends StatefulWidget {
  final NutriPlateRepository repository;
  final DemoSession session;

  const NutriPlatePage({
    super.key,
    required this.repository,
    this.session = demoSession,
  });

  @override
  State<NutriPlatePage> createState() => _NutriPlatePageState();
}

class _NutriPlatePageState extends State<NutriPlatePage> {
  List<Menu> _menus = [];
  double _totalKalori = 0;
  bool _loading = true;
  String? _error;

  final _pencarian = TextEditingController();
  String _kategori = 'semua';
  bool _tinggiProtein = false;
  bool _bebasAlergen = false;
  bool _tampilkanBerisiko = false;
  // Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
  bool _bolehKelola = false; // tombol "Kelola menu" untuk admin / ahli gizi

  NutriPlateRepository get _repo => widget.repository;
  DemoSession get _session => widget.session;

  double get _sisaKalori => _session.targetKalori - _totalKalori;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _pencarian.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await Future.wait([
        _repo.ambilMenus(),
        _repo.totalKaloriHariIni(),
        // Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
        _repo.bolehKelolaMenu().catchError((_) => false),
      ]);
      setState(() {
        _menus = hasil[0] as List<Menu>;
        _totalKalori = hasil[1] as double;
        _bolehKelola = hasil[2] as bool;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Gagal memuat menu: $e';
        _loading = false;
      });
    }
  }

  List<Menu> get _tersaring => saringMenus(
    _menus,
    alergiUser: _session.alergi,
    query: _pencarian.text,
    kategori: _kategori,
    tinggiProtein: _tinggiProtein,
    bebasAlergen: _bebasAlergen,
    tampilkanBerisiko: _tampilkanBerisiko,
  );

  Future<void> _bukaDetail(Menu menu) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            MenuDetailPage(menu: menu, repository: _repo, session: _session),
      ),
    );
    _muat(); // rating/sisa kalori bisa berubah setelah dari detail
  }

  // Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
  Future<void> _bukaKelolaMenu() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => KelolaMenuPage(repository: _repo)),
    );
    if (mounted) _muat(); // katalog bisa berubah setelah tambah/ubah/hapus
  }

  Future<void> _tambah(Menu menu) async {
    final berhasil = await catatMenuKeDiary(
      context,
      repository: _repo,
      menu: menu,
      porsi: 1,
      waktuMakan: waktuMakanDariJam(DateTime.now()),
      session: _session,
    );
    if (berhasil && mounted) _muat();
  }

  @override
  Widget build(BuildContext context) {
    return NutriCareTheme(
      child: Scaffold(
        appBar: const NutriCareAppBar(title: 'NutriPlate'),
        body: RefreshIndicator(onRefresh: _muat, child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const LoadingState(pesan: 'Memuat menu kantin...');
    }
    if (_error != null) {
      return ErrorState(pesan: _error!, onRetry: _muat);
    }
    if (_menus.isEmpty) {
      return const EmptyState(
        ikon: Icons.storefront_rounded,
        judul: 'Belum ada menu',
        pesan: 'Katalog kantin belum tersedia. Coba lagi nanti.',
      );
    }

    final tersaring = _tersaring;
    final rekomendasi = pilihRekomendasi(tersaring, _sisaKalori);
    final lainnya = tersaring.where((m) => m.id != rekomendasi?.id).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        NutriCareSpacing.screenMargin,
        0,
        NutriCareSpacing.screenMargin,
        NutriCareSpacing.xl,
      ),
      children: [
        _buildHeader(),
        if (_bolehKelola) ...[
          const SizedBox(height: NutriCareSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _bukaKelolaMenu,
              icon: const Icon(Icons.edit_note_rounded),
              label: const Text('Kelola menu'),
            ),
          ),
        ],
        const SizedBox(height: NutriCareSpacing.md),
        _buildBannerAlergen(),
        const SizedBox(height: NutriCareSpacing.md),
        _buildPencarian(),
        const SizedBox(height: NutriCareSpacing.sm),
        _buildChipWaktuMakan(),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tampilkan menu berisiko'),
          subtitle: const Text('Menu yang mengandung alergenmu'),
          value: _tampilkanBerisiko,
          onChanged: (v) => setState(() => _tampilkanBerisiko = v),
        ),
        if (tersaring.isEmpty)
          const EmptyState(
            ikon: Icons.search_off_rounded,
            judul: 'Tidak ada menu yang cocok',
            pesan: 'Coba kata kunci atau filter lain.',
          )
        else ...[
          if (rekomendasi != null) ...[
            Row(
              children: [
                const Icon(
                  Icons.lightbulb_outline_rounded,
                  size: 18,
                  color: NutriCareColors.forest,
                ),
                const SizedBox(width: NutriCareSpacing.xs),
                Expanded(
                  child: Text(
                    'Rekomendasi terbaik',
                    style: NutriCareText.title,
                  ),
                ),
                Text(
                  'Cocok untukmu',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.leaf,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            KartuRekomendasi(
              menu: rekomendasi,
              onTap: () => _bukaDetail(rekomendasi),
              onTambah: () => _tambah(rekomendasi),
            ),
            const SizedBox(height: NutriCareSpacing.lg),
          ],
          Row(
            children: [
              Expanded(
                child: Text('Menu kantin lainnya', style: NutriCareText.title),
              ),
              Text(
                '${lainnya.where((m) => !m.berisikoUntuk(_session.alergi)).length} '
                'pilihan aman',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          if (lainnya.isEmpty)
            const EmptyState(
              ikon: Icons.restaurant_menu_rounded,
              judul: 'Tidak ada menu lain',
              pesan: 'Semua menu yang cocok sudah tampil di rekomendasi.',
            )
          else
            for (final menu in lainnya)
              KartuMenu(
                menu: menu,
                session: _session,
                onTap: () => _bukaDetail(menu),
                onTambah: () => _tambah(menu),
              ),
        ],
      ],
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('NutriPlate', style: NutriCareText.heading2),
              Text(
                'Menu bergizi Kantin Pusat ITS · nilai gizi estimasi TKPI',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Chip(
          avatar: const Icon(
            Icons.restaurant_rounded,
            size: 18,
            color: NutriCareColors.forest,
          ),
          label: const Text('Kantin Pusat'),
          backgroundColor: NutriCareColors.surface,
          side: BorderSide.none,
        ),
      ],
    );
  }

  Widget _buildBannerAlergen() {
    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.md),
      decoration: BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.shield_outlined, color: NutriCareColors.sage),
          const SizedBox(width: NutriCareSpacing.sm),
          Expanded(
            child: Text.rich(
              TextSpan(
                style: NutriCareText.caption,
                children: [
                  const TextSpan(text: 'Menu aman untukmu: '),
                  TextSpan(
                    text: 'Alergi ${_session.daftarAlergi}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(
                    text: ' disaring otomatis. Sisa target energimu ',
                  ),
                  TextSpan(
                    text: '${formatRibuan(_sisaKalori)} kkal',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const TextSpan(text: ' hari ini.'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPencarian() {
    return TextField(
      controller: _pencarian,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Cari soto, ayam bakar, gado-gado...',
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: _pencarian.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                onPressed: () => setState(_pencarian.clear),
                icon: const Icon(Icons.close_rounded),
              ),
        filled: true,
        fillColor: NutriCareColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(NutriCareRadius.full),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildChipWaktuMakan() {
    const pilihan = [
      ('semua', 'Semua'),
      ('sarapan', 'Sarapan'),
      ('makan_siang', 'Makan siang'),
      ('makan_malam', 'Makan malam'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (nilai, label) in pilihan)
            Padding(
              padding: const EdgeInsets.only(right: NutriCareSpacing.xs),
              child: ChoiceChip(
                label: Text(label),
                selected: _kategori == nilai,
                onSelected: (_) => setState(() => _kategori = nilai),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: NutriCareSpacing.xs),
            child: FilterChip(
              label: const Text('Tinggi Protein'),
              selected: _tinggiProtein,
              onSelected: (v) => setState(() => _tinggiProtein = v),
            ),
          ),
          FilterChip(
            label: Text('Bebas Alergen (${_session.daftarAlergi})'),
            selected: _bebasAlergen,
            onSelected: (v) => setState(() => _bebasAlergen = v),
          ),
        ],
      ),
    );
  }
}
