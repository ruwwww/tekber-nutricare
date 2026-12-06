// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app_config.dart';
import '../../../core/app_routes.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../../../shared/widgets/brand_badge.dart';
import '../../../shared/widgets/pill.dart';
import '../../auth/providers/auth_provider.dart';
import '../../consultation/data/consultation_repository.dart';
import '../../consultation/data/in_memory_consultation_repository.dart';
import '../../consultation/data/supabase_consultation_repository.dart';
import '../../promo/data/in_memory_promo_repository.dart';
import '../../promo/data/promo_repository.dart';
import '../../promo/data/supabase_promo_repository.dart';
import '../../tracking/data/in_memory_nutri_track_repository.dart';
import '../../tracking/data/nutri_track_repository.dart';
import '../data/gizi_calculator.dart';
import '../data/in_memory_profil_repository.dart';
import '../data/profil_repository.dart';
import '../models/profil.dart';
import '../widgets/profil_widgets.dart';
import 'biodata_page.dart';

// Halaman Profile (desain 22-profile), dibuka dari avatar di header.
// Read: profil, BMI, target, streak, dokumen | Update: edit biodata, saklar
// pengingat | Delete: hapus chip alergi/pantangan | Create: tambah filter.
class ProfilePage extends StatefulWidget {
  final ProfilRepository? repository;
  final NutriTrackRepository? trackRepository;
  final ConsultationRepository? consultationRepository;
  final PromoRepository? promoRepository;

  // Untuk test: menggantikan logout lewat AuthProvider.
  final void Function(BuildContext context)? onKeluar;

  // Untuk test: tanggal "hari ini".
  final DateTime? hariIni;

  const ProfilePage({
    super.key,
    this.repository,
    this.trackRepository,
    this.consultationRepository,
    this.promoRepository,
    this.onKeluar,
    this.hariIni,
  });

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _DokumenMedis {
  final String judul;
  final String keterangan;
  final String? url;
  final bool ebook;

  const _DokumenMedis({
    required this.judul,
    required this.keterangan,
    this.url,
    this.ebook = false,
  });
}

class _ProfilePageState extends State<ProfilePage> {
  late final ProfilRepository _repo =
      widget.repository ?? profilRepositoryBawaan();
  late final NutriTrackRepository _track =
      widget.trackRepository ?? buatNutriTrackRepository();
  late final ConsultationRepository _konsultasi =
      widget.consultationRepository ??
      (AppConfig.useSupabase
          ? SupabaseConsultationRepository()
          : InMemoryConsultationRepository());
  late final PromoRepository _promo =
      widget.promoRepository ??
      (AppConfig.useSupabase
          ? SupabasePromoRepository()
          : InMemoryPromoRepository());

  late final DateTime _hariIni = _tanggalSaja(widget.hariIni ?? DateTime.now());

  ProfilMahasiswa? _profil;
  List<PengingatGizi> _pengingat = const [];
  List<_DokumenMedis> _dokumen = const [];
  Set<int> _hariBercatat =
      {}; // weekday (1=Senin) minggu ini yang punya catatan
  int _streak = 0;
  bool _isLoading = true;
  String? _error;

  static DateTime _tanggalSaja(DateTime t) => DateTime(t.year, t.month, t.day);

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final profil = await _repo.ambilProfil();
      final pengingat = await _repo.ambilPengingat();
      final streak = await _track.hitungStreak(_hariIni);
      final minggu = await _hariCatatanMingguIni();
      final dokumen = await _ambilDokumen();
      if (!mounted) return;
      setState(() {
        _profil = profil;
        _pengingat = pengingat;
        _streak = streak;
        _hariBercatat = minggu;
        _dokumen = dokumen;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e is ProfilException
            ? e.pesan
            : 'Gagal memuat profil. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  // Hari Senin..hari ini pada minggu berjalan yang punya catatan makan.
  Future<Set<int>> _hariCatatanMingguIni() async {
    final hasil = <int>{};
    for (var i = 1; i <= _hariIni.weekday; i++) {
      final tanggal = DateTime(
        _hariIni.year,
        _hariIni.month,
        _hariIni.day - (_hariIni.weekday - i),
      );
      final catatan = await _track.ambilCatatan(tanggal);
      if (catatan.isNotEmpty) hasil.add(i);
    }
    return hasil;
  }

  // Resume diet yang sudah terbit + e-book yang sudah diklaim. Gagal memuat
  // dokumen tidak boleh membuat seluruh profil gagal tampil.
  Future<List<_DokumenMedis>> _ambilDokumen() async {
    final daftar = <_DokumenMedis>[];
    try {
      final reservasi = await _konsultasi.ambilReservasiSaya();
      for (final r in reservasi) {
        final resume = r.resume;
        if (resume == null || resume.status != 'terbit') continue;
        final url = resume.pdfUrl;
        if (url == null || url.isEmpty) continue;
        daftar.add(
          _DokumenMedis(
            judul: 'Resume Diet ${r.ahliGizi.namaLengkap}',
            keterangan:
                '${formatTanggalSingkat(r.jadwal.tanggal)} ${r.jadwal.tanggal.year} • PDF',
            url: url,
          ),
        );
      }
    } catch (_) {
      // abaikan: bagian dokumen tampil kosong.
    }
    try {
      if (await _promo.sudahKlaim()) {
        daftar.add(
          const _DokumenMedis(
            judul: 'E-Book: panduan makan sehat kantin ITS',
            keterangan: 'Klaim Promo NutriCare mahasiswa',
            ebook: true,
          ),
        );
      }
    } catch (_) {
      // abaikan: tidak ada promo aktif.
    }
    return daftar;
  }

  Future<void> _bukaEdit() async {
    final berubah = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BiodataPage(modeEdit: true, repository: _repo),
      ),
    );
    if (berubah == true && mounted) {
      setState(() => _isLoading = true);
      await _muat();
    }
  }

  Future<void> _jalankan(Future<ProfilMahasiswa> Function() aksi) async {
    try {
      final baru = await aksi();
      if (!mounted) return;
      setState(() => _profil = baru);
    } on ProfilException catch (e) {
      if (mounted) tampilkanSnackBar(context, e.pesan);
    } catch (_) {
      if (mounted) {
        tampilkanSnackBar(context, 'Gagal memperbarui data. Coba lagi.');
      }
    }
  }

  Future<void> _hapusAlergi(Alergen alergen) async {
    final ya = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Hapus alergi?',
      pesan:
          'Alergi ${alergen.nama} tidak lagi dipakai untuk menandai menu '
          'berisiko di NutriPlate.',
      labelKonfirmasi: 'Hapus',
      destruktif: true,
    );
    if (ya) await _jalankan(() => _repo.hapusAlergi(alergen.id));
  }

  Future<void> _hapusPantangan(String nama) async {
    final ya = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Hapus pantangan?',
      pesan: 'Pantangan "$nama" akan dihapus dari profilmu.',
      labelKonfirmasi: 'Hapus',
      destruktif: true,
    );
    if (ya) await _jalankan(() => _repo.hapusPantangan(nama));
  }

  Future<void> _tambahFilter() async {
    final profil = _profil;
    if (profil == null) return;
    List<Alergen> semua;
    try {
      semua = await _repo.ambilDaftarAlergen();
    } catch (_) {
      semua = const [];
    }
    if (!mounted) return;
    final sisa = semua.where((a) => !profil.alergi.contains(a)).toList();

    final pilihan = await showDialog<Object>(
      context: context,
      builder: (context) => SimpleDialog(
        backgroundColor: NutriCareColors.surface,
        title: const Text(
          'Tambah alergi / pantangan',
          style: NutriCareText.title,
        ),
        children: [
          for (final alergen in sisa)
            SimpleDialogOption(
              key: ValueKey('tambah-alergen-${alergen.id}'),
              onPressed: () => Navigator.pop(context, alergen),
              child: Text(alergen.nama, style: NutriCareText.body),
            ),
          SimpleDialogOption(
            key: const ValueKey('tambah-pantangan-lain'),
            onPressed: () => Navigator.pop(context, 'lain'),
            child: Text(
              'Pantangan lain...',
              style: NutriCareText.body.copyWith(color: NutriCareColors.forest),
            ),
          ),
        ],
      ),
    );
    if (pilihan == null || !mounted) return;

    if (pilihan is Alergen) {
      await _jalankan(() => _repo.tambahAlergi(pilihan.id));
      return;
    }
    final nama = await tampilkanDialogTambahTeks(
      context,
      judul: 'Tambah pantangan',
      petunjuk: 'Contoh: gorengan, gula',
    );
    if (nama != null) await _jalankan(() => _repo.tambahPantangan(nama));
  }

  Future<void> _ubahPengingat(bool aktif) async {
    final profil = _profil;
    if (profil == null) return;
    setState(() => _profil = profil.copyWith(pengingatAktif: aktif));
    try {
      await _repo.setPengingatAktif(aktif);
    } catch (_) {
      if (!mounted) return;
      setState(() => _profil = profil);
      tampilkanSnackBar(context, 'Gagal mengubah pengingat. Coba lagi.');
    }
  }

  Future<void> _bukaDokumen(_DokumenMedis dokumen) async {
    final url = dokumen.url;
    if (url == null) {
      tampilkanSnackBar(
        context,
        'Unduhan e-book tersedia setelah promo aktif.',
      );
      return;
    }
    final berhasil = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!berhasil && mounted) {
      tampilkanSnackBar(context, 'Dokumen tidak bisa dibuka.');
    }
  }

  Future<void> _keluar() async {
    final ya = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Keluar dari akun?',
      pesan: 'Kamu perlu masuk lagi untuk memakai NutriCare.',
      labelKonfirmasi: 'Keluar',
      destruktif: true,
    );
    if (!ya || !mounted) return;
    if (widget.onKeluar != null) {
      widget.onKeluar!(context);
      return;
    }
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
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
            if (Navigator.of(context).canPop())
              IconButton(
                tooltip: 'Kembali',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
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
                  const Text('Profile', style: NutriCareText.title),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Notifikasi',
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.notifikasi),
              icon: const Icon(Icons.notifications_none_rounded, size: 22),
            ),
          ],
        ),
      ),
    );
  }

  Widget _isi() {
    if (_isLoading) return const LoadingState(pesan: 'Memuat profil...');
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
          _kartuIdentitas(profil),
          jarak,
          _kartuParameterTubuh(profil),
          jarak,
          _kartuStreak(),
          jarak,
          _kartuFilterAlergi(profil),
          jarak,
          _kartuTarget(profil),
          jarak,
          _kartuPengingat(profil),
          jarak,
          _kartuDokumen(),
          jarak,
          _kartuPengaturan(),
          const SizedBox(height: NutriCareSpacing.md),
          Text(
            'NutriCare ITS v1.0.0',
            textAlign: TextAlign.center,
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuIdentitas(ProfilMahasiswa profil) {
    final info = [
      if (profil.prodi != null) profil.prodi!,
      if (profil.angkatan != null) 'Angkatan ${profil.angkatan}',
    ].join(' · ');
    return NutriCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FotoProfil(fotoUrl: profil.fotoUrl, ukuran: 72),
          const SizedBox(width: NutriCareSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profil.nama,
                  key: const ValueKey('profil-nama'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: NutriCareText.title,
                ),
                const SizedBox(height: NutriCareSpacing.xxs),
                Pill(
                  text: 'NRP ${profil.nrp}',
                  background: NutriCareColors.surfaceSubtle,
                  foreground: NutriCareColors.textSecondary,
                ),
                if (info.isNotEmpty) ...[
                  const SizedBox(height: NutriCareSpacing.xxs),
                  Text(info, style: NutriCareText.caption),
                ],
              ],
            ),
          ),
          IconButton.filledTonal(
            key: const ValueKey('tombol-edit-profil'),
            tooltip: 'Edit profil',
            onPressed: _bukaEdit,
            icon: const Icon(Icons.edit_outlined, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _kartuParameterTubuh(ProfilMahasiswa profil) {
    final bmi = profil.bmi;
    final dataTubuh = profil.dataTubuhUpdatedAt;
    final usia = profil.usia(_hariIni);

    if (!profil.punyaDataTubuh || bmi == null) {
      return NutriCard(
        key: const ValueKey('tubuh-kosong'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const JudulKartu('Parameter tubuh & BMI'),
            const SizedBox(height: NutriCareSpacing.xs),
            Text(
              'Data tinggi dan berat badan belum diisi, jadi BMI belum bisa '
              'dihitung.',
              style: NutriCareText.body,
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            OutlinedButton(
              onPressed: _bukaEdit,
              child: const Text('Lengkapi biodata'),
            ),
          ],
        ),
      );
    }

    final kategori = kategoriBmi(bmi);
    Widget tile(String label, String nilai, String satuan) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(NutriCareSpacing.sm),
        decoration: BoxDecoration(
          color: NutriCareColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(NutriCareRadius.input),
        ),
        child: Column(
          children: [
            Text(label, style: NutriCareText.caption),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(nilai, style: NutriCareText.heading2),
                const SizedBox(width: 4),
                Text(satuan, style: NutriCareText.caption),
              ],
            ),
          ],
        ),
      ),
    );

    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JudulKartu(
            'Parameter tubuh & BMI',
            trailing: dataTubuh == null
                ? null
                : Pill(
                    text:
                        'Update: ${formatTanggalSingkat(dataTubuh).split(' ').skip(1).join(' ')}',
                    background: NutriCareColors.surfaceSubtle,
                    foreground: NutriCareColors.textSecondary,
                  ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Row(
            children: [
              tile('Tinggi', formatAngkaTubuh(profil.tinggiCm!), 'cm'),
              const SizedBox(width: NutriCareSpacing.xs),
              tile('Berat', formatAngkaTubuh(profil.beratKg!), 'kg'),
              const SizedBox(width: NutriCareSpacing.xs),
              tile('Usia', usia == null ? '-' : '$usia', 'Thn'),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Row(
            children: [
              Text(
                formatDesimal(bmi),
                key: const ValueKey('profil-bmi'),
                style: NutriCareText.heading1,
              ),
              const SizedBox(width: NutriCareSpacing.xs),
              Text('kg/m²', style: NutriCareText.caption),
              const Spacer(),
              Flexible(
                child: Text(
                  labelKategoriBmi(kategori),
                  key: const ValueKey('profil-kategori-bmi'),
                  style: NutriCareText.label.copyWith(
                    color: NutriCareColors.leaf,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          BmiBar(bmi: bmi),
        ],
      ),
    );
  }

  Widget _kartuStreak() {
    const hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    Widget bulatan(int urutan) {
      final sudahLewat = urutan <= _hariIni.weekday;
      final tercatat = _hariBercatat.contains(urutan);
      return Expanded(
        child: Column(
          children: [
            Text(hari[urutan - 1], style: NutriCareText.caption),
            const SizedBox(height: NutriCareSpacing.xxs),
            Container(
              key: ValueKey('hari-$urutan'),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tercatat
                    ? NutriCareColors.leaf
                    : NutriCareColors.surface,
                border: Border.all(
                  color: tercatat
                      ? NutriCareColors.leaf
                      : NutriCareColors.border,
                ),
              ),
              alignment: Alignment.center,
              child: tercatat
                  ? const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: NutriCareColors.textOnBrand,
                    )
                  : Text(
                      '$urutan',
                      style: NutriCareText.caption.copyWith(
                        color: sudahLewat
                            ? NutriCareColors.textSecondary
                            : NutriCareColors.textTertiary,
                      ),
                    ),
            ),
          ],
        ),
      );
    }

    return NutriCard(
      color: NutriCareColors.surfaceWarm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_fire_department_rounded,
                color: NutriCareColors.warning,
                size: 28,
              ),
              const SizedBox(width: NutriCareSpacing.xs),
              Expanded(
                child: Text(
                  _streak > 0 ? '$_streak hari beruntun' : 'Belum ada streak',
                  key: const ValueKey('streak-hari'),
                  style: NutriCareText.heading2,
                ),
              ),
              if (_streak > 0)
                const Pill(
                  text: 'AKTIF',
                  background: NutriCareColors.surface,
                  foreground: NutriCareColors.leaf,
                ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.xxs),
          Text(
            _streak > 0
                ? 'Kamu rutin mencatat makanan. Pertahankan streak-mu!'
                : 'Catat makanan hari ini untuk memulai streak sehatmu.',
            style: NutriCareText.caption,
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Row(children: [for (var i = 1; i <= 7; i++) bulatan(i)]),
        ],
      ),
    );
  }

  Widget _kartuFilterAlergi(ProfilMahasiswa profil) {
    final kosong = profil.alergi.isEmpty && profil.pantangan.isEmpty;
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JudulKartu(
            'Filter Alergen & Pantangan',
            trailing: Icon(
              Icons.warning_amber_rounded,
              color: NutriCareColors.warning,
              size: 20,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.xxs),
          Text(
            'NutriPlate secara otomatis menyaring dan menandai menu berisiko di '
            'Kantin Pusat dan Jurusan ITS.',
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          if (kosong)
            Padding(
              padding: const EdgeInsets.only(bottom: NutriCareSpacing.xs),
              child: Text(
                'Belum ada alergi atau pantangan tercatat. Semua menu kantin '
                'akan ditampilkan.',
                key: const ValueKey('filter-kosong'),
                style: NutriCareText.body,
              ),
            ),
          Wrap(
            spacing: NutriCareSpacing.xs,
            runSpacing: NutriCareSpacing.xs,
            children: [
              for (final alergen in profil.alergi)
                InputChip(
                  key: ValueKey('chip-alergi-${alergen.id}'),
                  avatar: const Icon(
                    Icons.block_rounded,
                    size: 16,
                    color: NutriCareColors.error,
                  ),
                  label: Text('Alergi ${alergen.nama}'),
                  backgroundColor: NutriCareColors.errorBg,
                  deleteButtonTooltipMessage: 'Hapus',
                  onDeleted: () => _hapusAlergi(alergen),
                ),
              for (final nama in profil.pantangan)
                InputChip(
                  key: ValueKey('chip-pantangan-$nama'),
                  label: Text(nama),
                  backgroundColor: NutriCareColors.warningBg,
                  deleteButtonTooltipMessage: 'Hapus',
                  onDeleted: () => _hapusPantangan(nama),
                ),
              ActionChip(
                key: const ValueKey('tombol-tambah-filter'),
                avatar: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah Pantangan'),
                onPressed: _tambahFilter,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kartuTarget(ProfilMahasiswa profil) {
    final target = profil.target;
    if (target == null) {
      return NutriCard(
        key: const ValueKey('target-kosong'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const JudulKartu('Target gizi harian'),
            const SizedBox(height: NutriCareSpacing.xs),
            Text(
              'Target kalori dan makro belum dihitung. Lengkapi biodata untuk '
              'melihatnya.',
              style: NutriCareText.body,
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            OutlinedButton(
              onPressed: _bukaEdit,
              child: const Text('Lengkapi biodata'),
            ),
          ],
        ),
      );
    }

    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JudulKartu(
            'Target gizi harian',
            trailing: Text(
              'Formula Mifflin-St Jeor',
              style: NutriCareText.caption,
            ),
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
                        'Kebutuhan energi total',
                        style: NutriCareText.caption,
                      ),
                      Text(
                        formatRibuan(target.kalori),
                        key: const ValueKey('profil-target-kalori'),
                        style: NutriCareText.heading1,
                      ),
                      Text('kkal/hari', style: NutriCareText.caption),
                    ],
                  ),
                ),
                Expanded(
                  child: Text(
                    '${labelTingkatAktivitas[profil.tingkatAktivitas] ?? 'Aktivitas sedang'} '
                    '(×${faktorAktivitasPerTingkat[profil.tingkatAktivitas] ?? 1.375})',
                    textAlign: TextAlign.end,
                    style: NutriCareText.caption,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          BarMakro(
            label: 'Karbohidrat (55%)',
            nilai:
                '${target.karboG} g (${formatRibuan(kaloriDariGram('karbo', target.karboG))} kkal)',
            fraksi: 0.55,
            warna: NutriCareColors.warning,
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          BarMakro(
            label: 'Protein (15%)',
            nilai:
                '${target.proteinG} g (${formatRibuan(kaloriDariGram('protein', target.proteinG))} kkal)',
            fraksi: 0.15,
            warna: NutriCareColors.leaf,
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          BarMakro(
            label: 'Lemak Sehat (30%)',
            nilai:
                '${target.lemakG} g (${formatRibuan(kaloriDariGram('lemak', target.lemakG))} kkal)',
            fraksi: 0.30,
            warna: NutriCareColors.forest,
          ),
        ],
      ),
    );
  }

  IconData _ikonPengingat(String jenis) => switch (jenis) {
    'sarapan' => Icons.wb_sunny_outlined,
    'makan_siang' => Icons.restaurant_rounded,
    _ => Icons.nightlight_outlined,
  };

  Widget _kartuPengingat(ProfilMahasiswa profil) {
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.notifications_active_outlined, size: 22),
              const SizedBox(width: NutriCareSpacing.xs),
              const Expanded(
                child: Text(
                  'Jadwal pengingat gizi',
                  style: NutriCareText.label,
                ),
              ),
              Switch(
                key: const ValueKey('switch-pengingat'),
                value: profil.pengingatAktif,
                activeThumbColor: NutriCareColors.textOnBrand,
                activeTrackColor: NutriCareColors.forest,
                onChanged: _ubahPengingat,
              ),
            ],
          ),
          Text(
            profil.pengingatAktif
                ? 'Notifikasi lokal untuk konsistensi log makan dan hidrasi '
                      'harian mahasiswa.'
                : 'Pengingat dimatikan. Beranda tidak akan menampilkan '
                      'pengingat gizi.',
            key: const ValueKey('info-pengingat'),
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          if (_pengingat.isEmpty)
            Text(
              'Belum ada jadwal pengingat.',
              key: const ValueKey('pengingat-kosong'),
              style: NutriCareText.body,
            )
          else
            Opacity(
              opacity: profil.pengingatAktif ? 1 : 0.5,
              child: Column(
                children: [
                  for (final p in _pengingat)
                    Container(
                      margin: const EdgeInsets.only(
                        bottom: NutriCareSpacing.xs,
                      ),
                      padding: const EdgeInsets.all(NutriCareSpacing.sm),
                      decoration: BoxDecoration(
                        color: NutriCareColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(
                          NutriCareRadius.input,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(_ikonPengingat(p.jenis), size: 20),
                          const SizedBox(width: NutriCareSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.judul, style: NutriCareText.label),
                                Text(
                                  deskripsiPengingat(p.jenis),
                                  style: NutriCareText.caption.copyWith(
                                    color: NutriCareColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: NutriCareSpacing.xs),
                          Pill(
                            text: p.jamTampil,
                            background: NutriCareColors.surface,
                            foreground: NutriCareColors.textPrimary,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _kartuDokumen() {
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JudulKartu(
            'Dokumen medis & E-Book',
            trailing: Text(
              '${_dokumen.length} berkas',
              style: NutriCareText.caption,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          if (_dokumen.isEmpty)
            Text(
              'Belum ada dokumen. Resume diet muncul setelah konsultasi '
              'selesai dan diterbitkan ahli gizi.',
              key: const ValueKey('dokumen-kosong'),
              style: NutriCareText.body,
            )
          else
            for (final d in _dokumen)
              Container(
                margin: const EdgeInsets.only(bottom: NutriCareSpacing.xs),
                padding: const EdgeInsets.all(NutriCareSpacing.sm),
                decoration: BoxDecoration(
                  color: NutriCareColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(NutriCareRadius.input),
                ),
                child: Row(
                  children: [
                    Icon(
                      d.ebook
                          ? Icons.menu_book_rounded
                          : Icons.medical_information_outlined,
                      color: NutriCareColors.forest,
                    ),
                    const SizedBox(width: NutriCareSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(d.judul, style: NutriCareText.label),
                          Text(
                            d.keterangan,
                            style: NutriCareText.caption.copyWith(
                              color: NutriCareColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Unduh',
                      onPressed: () => _bukaDokumen(d),
                      icon: const Icon(Icons.download_rounded),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _kartuPengaturan() {
    Widget baris(IconData ikon, String teks, String pesan) => InkWell(
      onTap: () => tampilkanSnackBar(context, pesan),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: NutriCareSpacing.sm),
        child: Row(
          children: [
            Icon(ikon, size: 20),
            const SizedBox(width: NutriCareSpacing.sm),
            Expanded(child: Text(teks, style: NutriCareText.body)),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );

    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PENGATURAN & KEPATUHAN KAMPUS',
            style: NutriCareText.overline.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
          baris(
            Icons.account_balance_outlined,
            'Integrasi akun myITS portal',
            'Integrasi myITS portal belum tersedia di versi ini.',
          ),
          baris(
            Icons.help_outline_rounded,
            'Pusat bantuan NutriCare mahasiswa',
            'Pusat bantuan belum tersedia di versi ini.',
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('tombol-keluar'),
              onPressed: _keluar,
              style: OutlinedButton.styleFrom(
                foregroundColor: NutriCareColors.error,
                backgroundColor: NutriCareColors.errorBg,
                side: const BorderSide(color: NutriCareColors.errorBg),
              ),
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar dari akun ITS'),
            ),
          ),
        ],
      ),
    );
  }
}
