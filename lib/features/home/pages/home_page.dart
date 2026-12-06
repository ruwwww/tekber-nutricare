// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter/material.dart';

import '../../../core/app_config.dart';
import '../../../core/app_routes.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../../../shared/widgets/brand_badge.dart';
import '../../../shared/widgets/pill.dart';
import '../../../shared/widgets/user_avatar.dart';
import '../../consultation/data/consultation_repository.dart';
import '../../consultation/data/in_memory_consultation_repository.dart';
import '../../consultation/data/supabase_consultation_repository.dart';
import '../../consultation/models/consultation_models.dart';
import '../../nutriplate/data/in_memory_nutriplate_repository.dart';
import '../../nutriplate/data/menu_rules.dart';
import '../../nutriplate/data/nutriplate_repository.dart';
import '../../nutriplate/data/supabase_nutriplate_repository.dart';
import '../../nutriplate/models/menu.dart';
import '../../nutrisight/data/in_memory_nutrisight_repository.dart';
import '../../nutrisight/data/nutrisight_repository.dart';
import '../../nutrisight/data/supabase_nutrisight_repository.dart';
import '../../nutrisight/models/artikel.dart';
import '../../profile/data/in_memory_profil_repository.dart';
import '../../profile/data/profil_repository.dart';
import '../../profile/models/profil.dart';
import '../../profile/pages/biodata_page.dart';
import '../../tracking/data/in_memory_nutri_track_repository.dart';
import '../../tracking/data/nutri_track_repository.dart';
import '../../tracking/models/catatan_makan.dart';

// Halaman Home / Beranda mahasiswa (desain 10-home). Hanya membaca (Read) dari
// repository fitur lain; satu-satunya tulis adalah tombol "+" pada rekomendasi
// menu, yang mencatat makanan ke Nutri Track.
class HomePage extends StatefulWidget {
  final ProfilRepository? profilRepository;
  final NutriTrackRepository? trackRepository;
  final NutriPlateRepository? nutriPlateRepository;
  final ConsultationRepository? consultationRepository;
  final NutriSightRepository? nutriSightRepository;

  // Dipanggil AppShell untuk pindah tab.
  final VoidCallback? onBukaNutriTrack;
  final VoidCallback? onBukaNutriPlate;
  final VoidCallback? onBukaDokter;
  final VoidCallback? onBukaRecord;
  final VoidCallback? onBukaNutriSight;

  // Dipanggil setelah menu berhasil dicatat dari rekomendasi (AppShell memuat
  // ulang Nutri Track).
  final VoidCallback? onCatatanBaru;

  // AppShell menaikkan angka ini setiap tab Home dibuka, supaya data dimuat
  // ulang (IndexedStack mempertahankan state halaman).
  final int refreshSignal;

  // Untuk test: waktu "sekarang".
  final DateTime? sekarang;

  const HomePage({
    super.key,
    this.profilRepository,
    this.trackRepository,
    this.nutriPlateRepository,
    this.consultationRepository,
    this.nutriSightRepository,
    this.onBukaNutriTrack,
    this.onBukaNutriPlate,
    this.onBukaDokter,
    this.onBukaRecord,
    this.onBukaNutriSight,
    this.onCatatanBaru,
    this.refreshSignal = 0,
    this.sekarang,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final ProfilRepository _profilRepo =
      widget.profilRepository ?? profilRepositoryBawaan();
  late final NutriTrackRepository _track =
      widget.trackRepository ?? buatNutriTrackRepository();
  late final NutriPlateRepository _plate =
      widget.nutriPlateRepository ??
      (AppConfig.useSupabase
          ? SupabaseNutriPlateRepository()
          : InMemoryNutriPlateRepository());
  late final ConsultationRepository _konsultasi =
      widget.consultationRepository ??
      (AppConfig.useSupabase
          ? SupabaseConsultationRepository()
          : InMemoryConsultationRepository());
  late final NutriSightRepository _sight =
      widget.nutriSightRepository ??
      (AppConfig.useSupabase
          ? SupabaseNutriSightRepository()
          : InMemoryNutriSightRepository());

  DateTime _sekarang = DateTime.now();
  DateTime get _hariIni =>
      DateTime(_sekarang.year, _sekarang.month, _sekarang.day);

  ProfilMahasiswa? _profil;
  TotalGizi _total = const TotalGizi(0, 0, 0, 0);
  int _streak = 0;
  List<PengingatGizi> _pengingat = const [];
  Reservasi? _konsultasiTerdekat;
  List<Menu> _menus = const [];
  Artikel? _artikel;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshSignal != widget.refreshSignal) _muat();
  }

  // Bagian pendukung (konsultasi, menu, artikel) boleh gagal tanpa membuat
  // seluruh Home gagal tampil.
  Future<T?> _opsional<T>(Future<T> Function() ambil) async {
    try {
      return await ambil();
    } catch (_) {
      return null;
    }
  }

  Future<void> _muat() async {
    final sekarang = widget.sekarang ?? DateTime.now();
    final hariIni = DateTime(sekarang.year, sekarang.month, sekarang.day);
    try {
      final profil = await _profilRepo.ambilProfil();
      final hasil = await Future.wait([
        _track.ambilCatatan(hariIni),
        _track.hitungStreak(hariIni),
      ]);
      final pengingat =
          await _opsional(_profilRepo.ambilPengingat) ?? <PengingatGizi>[];
      final reservasi =
          await _opsional(_konsultasi.ambilReservasiSaya) ?? <Reservasi>[];
      final menus = await _opsional(_plate.ambilMenus) ?? <Menu>[];
      final daftarArtikel =
          await _opsional(() => _sight.ambilArtikel()) ?? <Artikel>[];
      if (!mounted) return;

      final mendatang =
          reservasi
              .where((r) => r.isAktif && !r.jadwal.mulai.isBefore(sekarang))
              .toList()
            ..sort((a, b) => a.jadwal.mulai.compareTo(b.jadwal.mulai));

      setState(() {
        _sekarang = sekarang;
        _profil = profil;
        _total = TotalGizi.dari(hasil[0] as List<CatatanMakan>);
        _streak = hasil[1] as int;
        _pengingat = pengingat;
        _konsultasiTerdekat = mendatang.isEmpty ? null : mendatang.first;
        _menus = menus;
        _artikel = daftarArtikel.isEmpty ? null : daftarArtikel.first;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e is ProfilException || e is NutriTrackException
            ? e.toString()
            : 'Gagal memuat beranda. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  Future<void> _bukaCalorieScan() async {
    await Navigator.pushNamed(context, AppRoutes.calorieScan);
    if (mounted) _muat();
  }

  Future<void> _bukaBiodata() async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BiodataPage(modeEdit: true, repository: _profilRepo),
      ),
    );
    if (berubah == true && mounted) _muat();
  }

  Future<void> _catatMenu(Menu menu) async {
    final jam =
        '${_sekarang.hour.toString().padLeft(2, '0')}:${_sekarang.minute.toString().padLeft(2, '0')}';
    try {
      await _track.tambahCatatan(
        CatatanMakan(
          tanggal: _hariIni,
          jam: jam,
          waktuMakan: waktuMakanDariJam(_sekarang),
          sumber: 'nutriplate',
          menuId: menu.id,
          namaMakanan: menu.nama,
          kalori: menu.kalori,
          karboG: menu.karboG,
          proteinG: menu.proteinG,
          lemakG: menu.lemakG,
          namaStan: menu.stan.nama,
        ),
      );
      widget.onCatatanBaru?.call();
      if (!mounted) return;
      tampilkanSnackBar(context, '${menu.nama} dicatat ke Nutri Track.');
      _muat();
    } catch (e) {
      if (!mounted) return;
      tampilkanSnackBar(
        context,
        e is NutriTrackException ? e.pesan : 'Gagal mencatat menu. Coba lagi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.appBg,
      body: Column(
        children: [
          _header(),
          Expanded(child: _isi()),
        ],
      ),
    );
  }

  Widget _header() {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: NutriCareSpacing.screenMargin,
          vertical: NutriCareSpacing.xs,
        ),
        child: Row(
          children: [
            const BrandBadge(),
            const SizedBox(width: NutriCareSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ITS SURABAYA',
                    style: NutriCareText.overline.copyWith(
                      color: NutriCareColors.textSecondary,
                      height: 1,
                    ),
                  ),
                  const Text('Home', style: NutriCareText.title),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.notifikasi),
              icon: const Icon(Icons.notifications_none_rounded, size: 22),
            ),
            const SizedBox(width: NutriCareSpacing.xxs),
            UserAvatar(
              onTap: () => Navigator.pushNamed(context, AppRoutes.profil),
            ),
          ],
        ),
      ),
    );
  }

  Widget _isi() {
    if (_isLoading) return const LoadingState(pesan: 'Memuat beranda...');
    if (_error != null) {
      return ErrorState(
        pesan: _error!,
        onRetry: () {
          setState(() {
            _isLoading = true;
            _error = null;
          });
          _muat();
        },
      );
    }

    final profil = _profil!;
    const jarak = SizedBox(height: NutriCareSpacing.md);
    return RefreshIndicator(
      color: NutriCareColors.forest,
      onRefresh: _muat,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          NutriCareSpacing.screenMargin,
          NutriCareSpacing.xs,
          NutriCareSpacing.screenMargin,
          NutriCareSpacing.xxl,
        ),
        children: [
          _sapaan(profil),
          jarak,
          _kartuStreak(),
          jarak,
          _kartuRingkasan(profil),
          const SizedBox(height: NutriCareSpacing.lg),
          const Text('Aksi cepat', style: NutriCareText.title),
          const SizedBox(height: NutriCareSpacing.sm),
          _aksiCepat(),
          ..._bagianPengingat(profil),
          const SizedBox(height: NutriCareSpacing.lg),
          _bagianKonsultasi(),
          const SizedBox(height: NutriCareSpacing.lg),
          _bagianRekomendasi(profil),
          const SizedBox(height: NutriCareSpacing.lg),
          _kartuPromo(),
          ..._bagianArtikel(),
        ],
      ),
    );
  }

  String get _tanggalHeader {
    final singkat = formatTanggalSingkat(_hariIni).split(' ').skip(1).join(' ');
    return '${namaHari(_hariIni)}, $singkat ${_hariIni.year}';
  }

  Widget _sapaan(ProfilMahasiswa profil) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: NutriCareColors.leaf,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              _tanggalHeader,
              key: const ValueKey('home-tanggal'),
              style: NutriCareText.caption.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.xxs),
        Text(
          'Halo, ${profil.namaDepan}',
          key: const ValueKey('home-sapaan'),
          style: NutriCareText.display,
        ),
        Text(
          'Mahasiswa ${profil.prodi ?? 'ITS'} • Kampus ITS Sukolilo',
          style: NutriCareText.caption.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _kartuStreak() {
    return NutriCard(
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: NutriCareColors.wheat,
              borderRadius: BorderRadius.circular(NutriCareRadius.input),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: NutriCareColors.warning,
            ),
          ),
          const SizedBox(width: NutriCareSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _streak > 0
                      ? '$_streak hari streak sehat'
                      : 'Mulai streak sehatmu',
                  key: const ValueKey('home-streak'),
                  style: NutriCareText.title,
                ),
                Text(
                  _streak > 0
                      ? 'Catat makananmu setiap hari untuk menjaga streak.'
                      : 'Catat makanan hari ini untuk memulai streak.',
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

  Widget _kartuRingkasan(ProfilMahasiswa profil) {
    final target = profil.target;
    if (target == null) {
      return NutriCard(
        key: const ValueKey('home-target-kosong'),
        color: NutriCareColors.surfaceWarm,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Target kalori belum diatur',
              style: NutriCareText.title,
            ),
            const SizedBox(height: NutriCareSpacing.xxs),
            Text(
              'Lengkapi biodata (tinggi, berat, dan aktivitas) supaya NutriCare '
              'bisa menghitung target gizi harianmu.',
              style: NutriCareText.body,
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            FilledButton(
              key: const ValueKey('home-lengkapi-biodata'),
              onPressed: _bukaBiodata,
              child: const Text('Lengkapi biodata'),
            ),
          ],
        ),
      );
    }

    final konsumsi = _total.kalori;
    final sisa = target.kalori - konsumsi;
    var fraksi = target.kalori <= 0 ? 0.0 : konsumsi / target.kalori;
    final persen = (fraksi * 100).round();
    if (fraksi > 1) fraksi = 1;

    Widget miniMakro(String label, double nilai, int sasaran) {
      var f = sasaran <= 0 ? 0.0 : nilai / sasaran;
      final persenMakro = (f * 100).round();
      if (f > 1) f = 1;
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(NutriCareSpacing.sm),
          decoration: BoxDecoration(
            color: NutriCareColors.textOnBrand.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(NutriCareRadius.input),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$label $persenMakro%',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textOnBrandMuted,
                ),
              ),
              const SizedBox(height: NutriCareSpacing.xxs),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: f,
                  minHeight: 4,
                  color: NutriCareColors.wheat,
                  backgroundColor: NutriCareColors.textOnBrand.withValues(
                    alpha: 0.15,
                  ),
                ),
              ),
              const SizedBox(height: NutriCareSpacing.xxs),
              Text(
                '${nilai.round()}/$sasaran g',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textOnBrand,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.md),
      decoration: BoxDecoration(
        color: NutriCareColors.surfaceBrand,
        borderRadius: BorderRadius.circular(NutriCareRadius.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'RINGKASAN NUTRISI HARIAN',
                  style: NutriCareText.overline.copyWith(
                    color: NutriCareColors.wheat,
                  ),
                ),
              ),
              Pill(
                key: const ValueKey('home-sisa-kalori'),
                text: sisa >= 0
                    ? 'Tersisa ${formatRibuan(sisa)} kkal'
                    : 'Lebih ${formatRibuan(-sisa)} kkal',
                background: sisa >= 0
                    ? NutriCareColors.sage
                    : NutriCareColors.warning,
                foreground: NutriCareColors.textOnBrand,
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.xxs),
          Text(
            'Target kalori hari ini',
            style: NutriCareText.title.copyWith(
              color: NutriCareColors.textOnBrand,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Row(
            children: [
              SizedBox(
                width: 84,
                height: 84,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 84,
                      height: 84,
                      child: CircularProgressIndicator(
                        value: fraksi,
                        strokeWidth: 8,
                        color: NutriCareColors.wheat,
                        backgroundColor: NutriCareColors.textOnBrand.withValues(
                          alpha: 0.15,
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '$persen%',
                          key: const ValueKey('home-persen'),
                          style: NutriCareText.title.copyWith(
                            color: NutriCareColors.textOnBrand,
                          ),
                        ),
                        Text(
                          'Tercapai',
                          style: NutriCareText.caption.copyWith(
                            color: NutriCareColors.textOnBrandMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: NutriCareSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: formatRibuan(konsumsi),
                            style: NutriCareText.heading1.copyWith(
                              color: NutriCareColors.textOnBrand,
                            ),
                          ),
                          TextSpan(
                            text: ' / ${formatRibuan(target.kalori)}',
                            style: NutriCareText.body.copyWith(
                              color: NutriCareColors.textOnBrandMuted,
                            ),
                          ),
                        ],
                      ),
                      key: const ValueKey('home-total-kalori'),
                    ),
                    Text(
                      'Kilokalori (kkal) terkonsumsi',
                      style: NutriCareText.caption.copyWith(
                        color: NutriCareColors.textOnBrandMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.md),
          Row(
            children: [
              miniMakro('Karbo', _total.karboG, target.karboG),
              const SizedBox(width: NutriCareSpacing.xs),
              miniMakro('Protein', _total.proteinG, target.proteinG),
              const SizedBox(width: NutriCareSpacing.xs),
              miniMakro('Lemak', _total.lemakG, target.lemakG),
            ],
          ),
        ],
      ),
    );
  }

  Widget _aksiCepat() {
    Widget aksi(Key key, IconData ikon, String label, VoidCallback? onTap) {
      return Expanded(
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(NutriCareRadius.input),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: NutriCareSpacing.xxs),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: NutriCareColors.surface,
                    borderRadius: BorderRadius.circular(NutriCareRadius.input),
                  ),
                  child: Icon(ikon, color: NutriCareColors.forest),
                ),
                const SizedBox(height: NutriCareSpacing.xs),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: NutriCareText.caption,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        aksi(
          const ValueKey('aksi-calorie-scan'),
          Icons.photo_camera_outlined,
          'Calorie Scan',
          _bukaCalorieScan,
        ),
        aksi(
          const ValueKey('aksi-nutriplate'),
          Icons.restaurant_menu_rounded,
          'NutriPlate',
          widget.onBukaNutriPlate,
        ),
        aksi(
          const ValueKey('aksi-dokter'),
          Icons.medical_services_outlined,
          'Dokter',
          widget.onBukaDokter,
        ),
        aksi(
          const ValueKey('aksi-record'),
          Icons.assignment_outlined,
          'Consultation Record',
          widget.onBukaRecord,
        ),
      ],
    );
  }

  // Pengingat yang relevan sekarang: yang baru lewat (maksimal 2 jam), kalau
  // tidak ada yang berikutnya, kalau tidak ada yang terakhir. Tidak tampil bila
  // saklar pengingat di Profile dimatikan.
  PengingatGizi? _pengingatSekarang(ProfilMahasiswa profil) {
    if (!profil.pengingatAktif) return null;
    final aktif = _pengingat.where((p) => p.aktif).toList()
      ..sort((a, b) => a.menit.compareTo(b.menit));
    if (aktif.isEmpty) return null;
    final menitIni = _sekarang.hour * 60 + _sekarang.minute;
    final lewat = aktif.where((p) => p.menit <= menitIni).toList();
    final akan = aktif.where((p) => p.menit > menitIni).toList();
    if (lewat.isNotEmpty && menitIni - lewat.last.menit <= 120) {
      return lewat.last;
    }
    if (akan.isNotEmpty) return akan.first;
    return lewat.isNotEmpty ? lewat.last : aktif.first;
  }

  List<Widget> _bagianPengingat(ProfilMahasiswa profil) {
    final p = _pengingatSekarang(profil);
    final target = profil.target;
    if (p == null) return const [];

    final sisa = target == null ? null : target.kalori - _total.kalori;
    final pesan = switch (p.jenis) {
      'sarapan' =>
        'Waktunya sarapan! Isi energimu sebelum kuliah supaya tetap fokus.',
      'makan_siang' =>
        sisa == null
            ? 'Waktunya makan siang! Pilih menu bergizi di kantin ITS.'
            : 'Waktunya makan siang! Sisa ${formatRibuan(sisa < 0 ? 0 : sisa)} kkal hari ini. Pilih lauk berprotein supaya tetap fokus praktikum sore.',
      'evaluasi_malam' =>
        target == null
            ? 'Waktunya evaluasi! Cek catatan makanmu hari ini.'
            : 'Waktunya evaluasi! Kamu sudah mengonsumsi ${formatRibuan(_total.kalori)} dari ${formatRibuan(target.kalori)} kkal hari ini.',
      _ => p.judul,
    };
    final label = switch (p.jenis) {
      'sarapan' => 'PENGINGAT GIZI PAGI',
      'makan_siang' => 'PENGINGAT GIZI SIANG',
      _ => 'PENGINGAT GIZI MALAM',
    };

    return [
      const SizedBox(height: NutriCareSpacing.lg),
      NutriCard(
        key: const ValueKey('kartu-pengingat'),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: NutriCareColors.wheat,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_active_outlined,
                color: NutriCareColors.warning,
              ),
            ),
            const SizedBox(width: NutriCareSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label,
                          style: NutriCareText.overline.copyWith(
                            color: NutriCareColors.textSecondary,
                          ),
                        ),
                      ),
                      Pill(
                        text: p.jamTampil,
                        background: NutriCareColors.surfaceSubtle,
                        foreground: NutriCareColors.textSecondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: NutriCareSpacing.xxs),
                  Text(pesan, style: NutriCareText.body),
                  const SizedBox(height: NutriCareSpacing.sm),
                  FilledButton(
                    key: const ValueKey('pengingat-catat'),
                    onPressed: widget.onBukaNutriTrack,
                    child: const Text('Catat sekarang'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ];
  }

  String _labelHari(DateTime tanggal) {
    final selisih = DateTime(
      tanggal.year,
      tanggal.month,
      tanggal.day,
    ).difference(_hariIni).inDays;
    if (selisih == 0) return 'Hari ini';
    if (selisih == 1) return 'Besok';
    return formatTanggalSingkat(tanggal);
  }

  Widget _bagianKonsultasi() {
    final r = _konsultasiTerdekat;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Jadwal konsultasi terdekat',
                style: NutriCareText.title,
              ),
            ),
            TextButton(
              key: const ValueKey('konsultasi-semua'),
              onPressed: widget.onBukaRecord,
              child: const Text('Semua'),
            ),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.xs),
        if (r == null)
          NutriCard(
            key: const ValueKey('konsultasi-kosong'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belum ada jadwal konsultasi. Buat jadwal dengan ahli gizi '
                  'untuk mengevaluasi catatan makanmu.',
                  style: NutriCareText.body,
                ),
                const SizedBox(height: NutriCareSpacing.sm),
                OutlinedButton(
                  onPressed: widget.onBukaDokter,
                  child: const Text('Buat jadwal'),
                ),
              ],
            ),
          )
        else
          NutriCard(
            key: const ValueKey('konsultasi-terdekat'),
            child: InkWell(
              onTap: widget.onBukaRecord,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: NutriCareColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(
                        NutriCareRadius.input,
                      ),
                    ),
                    child: const Icon(
                      Icons.medical_information_outlined,
                      color: NutriCareColors.forest,
                    ),
                  ),
                  const SizedBox(width: NutriCareSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.ahliGizi.namaLengkap,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NutriCareText.label,
                        ),
                        Text(
                          '${_labelHari(r.jadwal.tanggal)}, ${formatJamDb(r.jadwal.jamMulai)} WIB • Sesi ${r.jadwal.sesi}',
                          style: NutriCareText.caption.copyWith(
                            color: NutriCareColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: NutriCareSpacing.xs),
                  Pill(
                    text: labelStatusReservasi(r.status),
                    background: NutriCareColors.successBg,
                    foreground: NutriCareColors.success,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _bagianRekomendasi(ProfilMahasiswa profil) {
    final target = profil.target;
    final sisa = target == null ? 0.0 : target.kalori - _total.kalori;

    // Menu beralergen pengguna disembunyikan (aturan K1 NutriPlate).
    final aman = saringMenus(_menus, alergiUser: profil.namaAlergi);
    final cocok = aman.where((m) => m.kalori <= sisa).toList()
      ..sort((a, b) => b.proteinG.compareTo(a.proteinG));
    final tampil = cocok.take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text('Rekomendasi NutriPlate', style: NutriCareText.title),
            ),
            if (tampil.isNotEmpty)
              Pill(
                text: '${tampil.length} menu cocok',
                background: NutriCareColors.surface,
                foreground: NutriCareColors.textSecondary,
              ),
          ],
        ),
        Text(
          'Cocok untuk sisa kalorimu di Kantin Pusat ITS',
          style: NutriCareText.caption.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
        const SizedBox(height: NutriCareSpacing.xs),
        if (tampil.isEmpty)
          NutriCard(
            key: const ValueKey('rekomendasi-kosong'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  target == null
                      ? 'Rekomendasi muncul setelah target kalori diatur.'
                      : 'Belum ada menu yang cocok dengan sisa kalori dan '
                            'alergimu hari ini.',
                  style: NutriCareText.body,
                ),
                const SizedBox(height: NutriCareSpacing.sm),
                OutlinedButton(
                  onPressed: widget.onBukaNutriPlate,
                  child: const Text('Lihat semua menu'),
                ),
              ],
            ),
          )
        else
          for (final menu in tampil)
            Padding(
              padding: const EdgeInsets.only(bottom: NutriCareSpacing.sm),
              child: _kartuMenu(menu),
            ),
      ],
    );
  }

  Widget _kartuMenu(Menu menu) {
    return NutriCard(
      key: ValueKey('rekomendasi-${menu.id}'),
      padding: const EdgeInsets.all(NutriCareSpacing.sm),
      child: Row(
        children: [
          const SizedBox(
            width: 88,
            height: 88,
            child: FotoPlaceholder(tinggi: 88, lebar: 88),
          ),
          const SizedBox(width: NutriCareSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  menu.nama,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: NutriCareText.label,
                ),
                Text(formatRupiah(menu.harga), style: NutriCareText.caption),
                Text(
                  '${formatRibuan(menu.kalori)} kkal • ${formatRibuan(menu.proteinG)} g protein',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.leaf,
                  ),
                ),
                Text(
                  'Stan ${menu.stan.nomorStan} • ${menu.stan.lokasiKantin}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton.filled(
            key: ValueKey('catat-menu-${menu.id}'),
            tooltip: 'Catat ke Nutri Track',
            onPressed: () => _catatMenu(menu),
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }

  Widget _kartuPromo() {
    return NutriCard(
      key: const ValueKey('kartu-promo'),
      color: NutriCareColors.surfaceWarm,
      child: Row(
        children: [
          const Icon(
            Icons.menu_book_rounded,
            size: 40,
            color: NutriCareColors.forest,
          ),
          const SizedBox(width: NutriCareSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Pill(
                  text: 'SPESIAL MAHASISWA',
                  background: NutriCareColors.leaf,
                  foreground: NutriCareColors.textOnBrand,
                ),
                const SizedBox(height: NutriCareSpacing.xxs),
                const Text(
                  'E-Book panduan gizi mahasiswa',
                  style: NutriCareText.label,
                ),
                Text(
                  'Tips makan sehat hemat di lingkungan kampus',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
                const SizedBox(height: NutriCareSpacing.xs),
                FilledButton(
                  key: const ValueKey('promo-lihat'),
                  onPressed: widget.onBukaNutriSight,
                  child: const Text('Lihat Promo'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _bagianArtikel() {
    final artikel = _artikel;
    if (artikel == null) return const [];
    return [
      const SizedBox(height: NutriCareSpacing.lg),
      Row(
        children: [
          const Expanded(
            child: Text('Artikel gizi terkini', style: NutriCareText.title),
          ),
          TextButton(
            key: const ValueKey('artikel-lainnya'),
            onPressed: widget.onBukaNutriSight,
            child: const Text('Baca lainnya'),
          ),
        ],
      ),
      const SizedBox(height: NutriCareSpacing.xs),
      NutriCard(
        key: const ValueKey('kartu-artikel'),
        child: InkWell(
          onTap: widget.onBukaNutriSight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                artikel.labelKategori.toUpperCase(),
                style: NutriCareText.overline.copyWith(
                  color: NutriCareColors.info,
                ),
              ),
              const SizedBox(height: NutriCareSpacing.xxs),
              Text(artikel.judul, style: NutriCareText.heading2),
              if (artikel.paragraf.isNotEmpty) ...[
                const SizedBox(height: NutriCareSpacing.xs),
                Text(
                  artikel.paragraf.first,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: NutriCareText.body.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: NutriCareSpacing.sm),
              Row(
                children: [
                  const Icon(Icons.schedule_rounded, size: 16),
                  const SizedBox(width: 4),
                  Text(
                    '${artikel.menitBaca} menit baca',
                    style: NutriCareText.caption,
                  ),
                  const Spacer(),
                  Text(
                    'Buka artikel',
                    style: NutriCareText.label.copyWith(
                      color: NutriCareColors.forest,
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    ];
  }
}
