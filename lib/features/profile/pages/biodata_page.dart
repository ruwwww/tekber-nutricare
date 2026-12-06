// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../../../shared/widgets/pill.dart';
import '../../tracking/models/catatan_makan.dart';
import '../data/gizi_calculator.dart';
import '../data/in_memory_profil_repository.dart';
import '../data/profil_repository.dart';
import '../models/profil.dart';
import '../widgets/profil_widgets.dart';

// Halaman Biodata Mahasiswa (desain 09-lengkapi-biodata).
// Tampil setelah login/pilih peran. Baris mahasiswa sudah dibuat trigger saat
// registrasi, jadi menyimpan di sini = UPDATE data tubuh, alergi, dan pantangan.
//
// Dipakai juga sebagai halaman Edit Profil dari Profile Page ([modeEdit]).
class BiodataPage extends StatefulWidget {
  final ProfilRepository? repository;

  // true = dibuka dari Profile Page: kembali dengan pop(true) setelah simpan.
  final bool modeEdit;

  // Dipanggil setelah biodata tersimpan (mode awal). main.dart mengarahkannya
  // ke AppShell.
  final void Function(BuildContext context)? onSelesai;

  // Untuk test: tanggal "hari ini".
  final DateTime? hariIni;

  const BiodataPage({
    super.key,
    this.repository,
    this.modeEdit = false,
    this.onSelesai,
    this.hariIni,
  });

  @override
  State<BiodataPage> createState() => _BiodataPageState();
}

class _BiodataPageState extends State<BiodataPage> {
  late final ProfilRepository _repo =
      widget.repository ?? profilRepositoryBawaan();
  late final DateTime _hariIni = widget.hariIni ?? DateTime.now();

  final _formKey = GlobalKey<FormState>();
  final _namaCtrl = TextEditingController();
  final _tinggiCtrl = TextEditingController();
  final _beratCtrl = TextEditingController();

  ProfilMahasiswa? _profil;
  List<Alergen> _daftarAlergen = const [];
  DateTime? _tanggalLahir;
  String? _jenisKelamin;
  String _aktivitas = 'sedang';
  final Set<int> _alergenIds = {};
  final List<String> _pantangan = [];
  bool _setuju = false;
  bool _bukaAktivitas = false;

  bool _isLoading = true;
  bool _menyimpan = false;
  bool _dicobaSimpan = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _tinggiCtrl.dispose();
    _beratCtrl.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final hasil = await Future.wait([
        _repo.ambilProfil(),
        _repo.ambilDaftarAlergen(),
      ]);
      if (!mounted) return;
      final profil = hasil[0] as ProfilMahasiswa;

      // Pengguna lama yang biodatanya sudah lengkap langsung masuk aplikasi.
      if (!widget.modeEdit && profil.biodataLengkap) {
        _selesai();
        return;
      }

      setState(() {
        _profil = profil;
        _daftarAlergen = hasil[1] as List<Alergen>;
        _namaCtrl.text = profil.nama;
        _tinggiCtrl.text = profil.tinggiCm == null
            ? ''
            : formatAngkaTubuh(profil.tinggiCm!);
        _beratCtrl.text = profil.beratKg == null
            ? ''
            : formatAngkaTubuh(profil.beratKg!);
        _tanggalLahir = profil.tanggalLahir;
        _jenisKelamin = profil.jenisKelamin;
        _aktivitas = urutanTingkatAktivitas.contains(profil.tingkatAktivitas)
            ? profil.tingkatAktivitas
            : 'sedang';
        _alergenIds
          ..clear()
          ..addAll(profil.alergi.map((a) => a.id));
        _pantangan
          ..clear()
          ..addAll(profil.pantangan);
        _setuju = profil.persetujuanDataAt != null;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = e is ProfilException
            ? e.pesan
            : 'Gagal memuat biodata. Periksa koneksi lalu coba lagi.';
      });
    }
  }

  void _selesai() {
    if (widget.modeEdit) {
      Navigator.of(context).pop(true);
    } else if (widget.onSelesai != null) {
      widget.onSelesai!(context);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  double? _angka(String teks) =>
      double.tryParse(teks.trim().replaceAll(',', '.'));

  String? _validasiNama(String? nilai) =>
      (nilai == null || nilai.trim().isEmpty)
      ? 'Nama lengkap wajib diisi'
      : null;

  String? _validasiTinggi(String? nilai) {
    final angka = _angka(nilai ?? '');
    if (angka == null) return 'Isi tinggi badan';
    if (angka < 100 || angka > 250) return 'Tinggi 100-250 cm';
    return null;
  }

  String? _validasiBerat(String? nilai) {
    final angka = _angka(nilai ?? '');
    if (angka == null) return 'Isi berat badan';
    if (angka < 20 || angka > 300) return 'Berat 20-300 kg';
    return null;
  }

  // Estimasi target harian dari isi form; null bila data belum lengkap/valid.
  TargetGizi? get _targetEstimasi {
    final tinggi = _angka(_tinggiCtrl.text);
    final berat = _angka(_beratCtrl.text);
    final lahir = _tanggalLahir;
    final jk = _jenisKelamin;
    if (tinggi == null || berat == null || lahir == null || jk == null) {
      return null;
    }
    if (tinggi < 100 || tinggi > 250 || berat < 20 || berat > 300) return null;
    return hitungTargetGizi(
      jenisKelamin: jk,
      beratKg: berat,
      tinggiCm: tinggi,
      usia: hitungUsia(lahir, _hariIni),
      tingkatAktivitas: _aktivitas,
    );
  }

  double? get _bmi {
    final tinggi = _angka(_tinggiCtrl.text);
    final berat = _angka(_beratCtrl.text);
    if (tinggi == null || berat == null || tinggi < 100 || berat < 20) {
      return null;
    }
    return hitungBmi(tinggi, berat);
  }

  Future<void> _pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: _tanggalLahir ?? DateTime(_hariIni.year - 20, 1, 1),
      firstDate: DateTime(1970),
      lastDate: _hariIni,
    );
    if (hasil != null) setState(() => _tanggalLahir = hasil);
  }

  Future<void> _tambahPantangan() async {
    final nama = await tampilkanDialogTambahTeks(
      context,
      judul: 'Tambah alergi / pantangan',
      petunjuk: 'Contoh: Udang, gorengan, gula',
    );
    if (nama == null) return;
    final sudahAda = _pantangan.any(
      (p) => p.toLowerCase() == nama.toLowerCase(),
    );
    if (!sudahAda) setState(() => _pantangan.add(nama));
  }

  Future<void> _simpan() async {
    setState(() => _dicobaSimpan = true);
    final formValid = _formKey.currentState?.validate() ?? false;
    final lahir = _tanggalLahir;
    final jk = _jenisKelamin;
    if (!formValid || lahir == null || jk == null || !_setuju) {
      tampilkanSnackBar(
        context,
        'Lengkapi data yang masih kosong terlebih dahulu.',
      );
      return;
    }

    setState(() => _menyimpan = true);
    try {
      await _repo.simpanBiodata(
        BiodataInput(
          nama: _namaCtrl.text.trim(),
          tanggalLahir: lahir,
          jenisKelamin: jk,
          tinggiCm: _angka(_tinggiCtrl.text)!,
          beratKg: _angka(_beratCtrl.text)!,
          tingkatAktivitas: _aktivitas,
          alergenIds: Set.of(_alergenIds),
          pantangan: List.of(_pantangan),
          persetujuan: _setuju,
        ),
      );
      if (!mounted) return;
      _selesai();
    } on ProfilException catch (e) {
      if (mounted) tampilkanSnackBar(context, e.pesan);
    } catch (_) {
      if (mounted) {
        tampilkanSnackBar(
          context,
          'Gagal menyimpan biodata. Coba lagi beberapa saat lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  InputDecoration _dekorasi({String? label, String? suffix, IconData? ikon}) {
    OutlineInputBorder garis(Color warna) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(NutriCareRadius.input),
      borderSide: BorderSide(color: warna),
    );
    return InputDecoration(
      labelText: label,
      suffixText: suffix,
      prefixIcon: ikon == null ? null : Icon(ikon, size: 20),
      filled: true,
      fillColor: NutriCareColors.surfaceSubtle,
      enabledBorder: garis(NutriCareColors.border),
      focusedBorder: garis(NutriCareColors.borderFocus),
      errorBorder: garis(NutriCareColors.error),
      focusedErrorBorder: garis(NutriCareColors.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.appBg,
      appBar: widget.modeEdit
          ? AppBar(
              backgroundColor: NutriCareColors.appBg,
              title: const Text('Edit profil', style: NutriCareText.title),
            )
          : null,
      body: SafeArea(child: _isi()),
    );
  }

  Widget _isi() {
    if (_isLoading) return const LoadingState(pesan: 'Memuat biodata...');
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

    const jarak = SizedBox(height: NutriCareSpacing.md);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(NutriCareSpacing.screenMargin),
        children: [
          _header(),
          jarak,
          _kartuFoto(),
          jarak,
          _kartuIdentitas(),
          jarak,
          _kartuParameterFisik(),
          jarak,
          _kartuAktivitas(),
          jarak,
          _kartuAlergi(),
          jarak,
          _kartuEstimasi(),
          jarak,
          _persetujuan(),
          jarak,
          _tombolSimpan(),
          const SizedBox(height: NutriCareSpacing.sm),
          Text(
            'Profil dapat diperbarui kapan saja di menu akun & preferensi.',
            textAlign: TextAlign.center,
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(
              Icons.eco_outlined,
              size: 16,
              color: NutriCareColors.leaf,
            ),
            const SizedBox(width: 6),
            Text(
              widget.modeEdit ? 'Edit Profil' : 'Lengkapi Biodata',
              style: NutriCareText.label.copyWith(color: NutriCareColors.leaf),
            ),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.xs),
        const Text('Profil fisik & target gizi', style: NutriCareText.heading1),
        const SizedBox(height: NutriCareSpacing.xs),
        Text(
          'Data tubuhmu digunakan untuk menghitung BMI, target kalori harian, '
          'serta filter otomatis alergen di kantin kampus ITS.',
          style: NutriCareText.body.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _kartuFoto() {
    final profil = _profil!;
    return NutriCard(
      child: Row(
        children: [
          FotoProfil(
            fotoUrl: profil.fotoUrl,
            ukuran: 72,
            lencana: GestureDetector(
              key: const ValueKey('tombol-foto'),
              onTap: () => tampilkanSnackBar(
                context,
                'Unggah foto profil belum tersedia di versi ini.',
              ),
              child: const CircleAvatar(
                radius: 12,
                backgroundColor: NutriCareColors.forest,
                child: Icon(
                  Icons.photo_camera_rounded,
                  size: 14,
                  color: NutriCareColors.textOnBrand,
                ),
              ),
            ),
          ),
          const SizedBox(width: NutriCareSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profil.nama,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: NutriCareText.title,
                ),
                Text(
                  'Mahasiswa ${profil.prodi ?? 'ITS'}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: NutriCareText.caption,
                ),
                Text(
                  'Foto profil (opsional, maks 2MB)',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuIdentitas() {
    final usia = _tanggalLahir == null
        ? null
        : hitungUsia(_tanggalLahir!, _hariIni);
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JudulKartu('Nama lengkap & status'),
          const SizedBox(height: NutriCareSpacing.xs),
          TextFormField(
            key: const ValueKey('field-nama'),
            controller: _namaCtrl,
            validator: _validasiNama,
            textCapitalization: TextCapitalization.words,
            decoration: _dekorasi(ikon: Icons.school_outlined),
          ),
          const SizedBox(height: NutriCareSpacing.md),
          JudulKartu(
            'Tanggal lahir',
            trailing: usia == null
                ? null
                : Pill(
                    text: '$usia tahun',
                    background: NutriCareColors.surfaceSubtle,
                    foreground: NutriCareColors.textSecondary,
                  ),
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          InkWell(
            key: const ValueKey('field-tanggal-lahir'),
            borderRadius: BorderRadius.circular(NutriCareRadius.input),
            onTap: _pilihTanggal,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: NutriCareSpacing.md,
                vertical: NutriCareSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: NutriCareColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(NutriCareRadius.input),
                border: Border.all(
                  color: _dicobaSimpan && _tanggalLahir == null
                      ? NutriCareColors.error
                      : NutriCareColors.border,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _tanggalLahir == null
                          ? 'Pilih tanggal lahir'
                          : formatTanggalLahir(_tanggalLahir!),
                      style: NutriCareText.body.copyWith(
                        color: _tanggalLahir == null
                            ? NutriCareColors.textTertiary
                            : NutriCareColors.textPrimary,
                      ),
                    ),
                  ),
                  const Icon(Icons.calendar_today_outlined, size: 18),
                ],
              ),
            ),
          ),
          if (_dicobaSimpan && _tanggalLahir == null)
            _pesanError('Tanggal lahir wajib diisi'),
          const SizedBox(height: NutriCareSpacing.md),
          const JudulKartu('Jenis kelamin'),
          const SizedBox(height: NutriCareSpacing.xs),
          Row(
            children: [
              Expanded(
                child: _tombolJenisKelamin(
                  'L',
                  'Laki-laki',
                  Icons.male_rounded,
                ),
              ),
              const SizedBox(width: NutriCareSpacing.sm),
              Expanded(
                child: _tombolJenisKelamin(
                  'P',
                  'Perempuan',
                  Icons.female_rounded,
                ),
              ),
            ],
          ),
          if (_dicobaSimpan && _jenisKelamin == null)
            _pesanError('Pilih jenis kelamin'),
        ],
      ),
    );
  }

  Widget _pesanError(String teks) => Padding(
    padding: const EdgeInsets.only(top: NutriCareSpacing.xxs),
    child: Text(
      teks,
      style: NutriCareText.caption.copyWith(color: NutriCareColors.error),
    ),
  );

  Widget _tombolJenisKelamin(String kode, String label, IconData ikon) {
    final terpilih = _jenisKelamin == kode;
    return InkWell(
      key: ValueKey('jk-$kode'),
      borderRadius: BorderRadius.circular(NutriCareRadius.full),
      onTap: () => setState(() => _jenisKelamin = kode),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: terpilih
              ? NutriCareColors.forest
              : NutriCareColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(NutriCareRadius.full),
          border: Border.all(
            color: terpilih ? NutriCareColors.forest : NutriCareColors.border,
          ),
        ),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              ikon,
              size: 18,
              color: terpilih
                  ? NutriCareColors.textOnBrand
                  : NutriCareColors.textPrimary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: NutriCareText.label.copyWith(
                  color: terpilih
                      ? NutriCareColors.textOnBrand
                      : NutriCareColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartuParameterFisik() {
    final bmi = _bmi;
    final kategori = bmi == null ? null : kategoriBmi(bmi);
    final warna = switch (kategori) {
      KategoriBmi.normal => NutriCareColors.success,
      KategoriBmi.kurang => NutriCareColors.info,
      KategoriBmi.berlebih => NutriCareColors.warning,
      KategoriBmi.obesitas => NutriCareColors.error,
      null => NutriCareColors.textSecondary,
    };
    final warnaLatar = switch (kategori) {
      KategoriBmi.normal => NutriCareColors.successBg,
      KategoriBmi.kurang => NutriCareColors.infoBg,
      KategoriBmi.berlebih => NutriCareColors.warningBg,
      KategoriBmi.obesitas => NutriCareColors.errorBg,
      null => NutriCareColors.surfaceSubtle,
    };

    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JudulKartu(
            'Parameter fisik',
            trailing: bmi == null
                ? null
                : Pill(
                    key: const ValueKey('pill-bmi'),
                    text:
                        'BMI ${formatDesimal(bmi)} · ${labelKategoriBmi(kategori!)}',
                    background: warnaLatar,
                    foreground: warna,
                  ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  key: const ValueKey('field-tinggi'),
                  controller: _tinggiCtrl,
                  validator: _validasiTinggi,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _dekorasi(label: 'Tinggi badan', suffix: 'cm'),
                ),
              ),
              const SizedBox(width: NutriCareSpacing.sm),
              Expanded(
                child: TextFormField(
                  key: const ValueKey('field-berat'),
                  controller: _beratCtrl,
                  validator: _validasiBerat,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _dekorasi(label: 'Berat badan', suffix: 'kg'),
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.md),
          if (bmi != null) ...[
            BmiBar(bmi: bmi),
            const SizedBox(height: NutriCareSpacing.xs),
            Text(
              'Kurang < 18,5 · Ideal 18,5-24,9 · Berlebih 25-29,9 · Obesitas ≥ 30',
              style: NutriCareText.caption.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
          ] else
            Text(
              'Isi tinggi dan berat badan untuk melihat BMI.',
              key: const ValueKey('bmi-kosong'),
              style: NutriCareText.caption.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _kartuAktivitas() {
    final faktor = faktorAktivitasPerTingkat[_aktivitas]!;
    final lain = urutanTingkatAktivitas.where((k) => k != _aktivitas).toList();
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          JudulKartu(
            'Aktivitas harian kampus',
            trailing: Text(
              'Faktor $faktor',
              key: const ValueKey('faktor-aktivitas'),
              style: NutriCareText.label.copyWith(color: NutriCareColors.leaf),
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          _tileAktivitas(_aktivitas, terpilih: true),
          const SizedBox(height: NutriCareSpacing.xs),
          InkWell(
            key: const ValueKey('ubah-aktivitas'),
            onTap: () => setState(() => _bukaAktivitas = !_bukaAktivitas),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: NutriCareSpacing.xs,
              ),
              child: Row(
                children: [
                  const Icon(Icons.tune_rounded, size: 18),
                  const SizedBox(width: NutriCareSpacing.xs),
                  Expanded(
                    child: Text(
                      'Ubah tingkat aktivitas',
                      style: NutriCareText.caption,
                    ),
                  ),
                  Icon(
                    _bukaAktivitas
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                  ),
                ],
              ),
            ),
          ),
          if (_bukaAktivitas)
            for (final kode in lain) ...[
              const SizedBox(height: NutriCareSpacing.xs),
              _tileAktivitas(kode, terpilih: false),
            ],
        ],
      ),
    );
  }

  Widget _tileAktivitas(String kode, {required bool terpilih}) {
    return InkWell(
      key: ValueKey('aktivitas-$kode'),
      borderRadius: BorderRadius.circular(NutriCareRadius.input),
      onTap: terpilih
          ? null
          : () => setState(() {
              _aktivitas = kode;
              _bukaAktivitas = false;
            }),
      child: Container(
        padding: const EdgeInsets.all(NutriCareSpacing.sm),
        decoration: BoxDecoration(
          color: NutriCareColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(NutriCareRadius.input),
          border: Border.all(
            color: terpilih ? NutriCareColors.forest : NutriCareColors.border,
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.directions_walk_rounded, size: 22),
            const SizedBox(width: NutriCareSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    labelTingkatAktivitas[kode]!,
                    style: NutriCareText.label,
                  ),
                  Text(
                    deskripsiTingkatAktivitas[kode]!,
                    style: NutriCareText.caption.copyWith(
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (terpilih)
              const Icon(
                Icons.check_circle_rounded,
                color: NutriCareColors.forest,
              ),
          ],
        ),
      ),
    );
  }

  Widget _kartuAlergi() {
    final namaTerpilih = _daftarAlergen
        .where((a) => _alergenIds.contains(a.id))
        .map((a) => a.nama)
        .toList();
    final adaPilihan = namaTerpilih.isNotEmpty || _pantangan.isNotEmpty;

    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JudulKartu(
            'Alergi & Pantangan Makanan',
            trailing: Icon(Icons.shield_outlined, size: 20),
          ),
          const SizedBox(height: NutriCareSpacing.xxs),
          Text(
            'Pilih untuk proteksi menu otomatis di kantin',
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Wrap(
            spacing: NutriCareSpacing.xs,
            runSpacing: NutriCareSpacing.xs,
            children: [
              for (final alergen in _daftarAlergen)
                FilterChip(
                  key: ValueKey('alergen-${alergen.id}'),
                  label: Text(alergen.nama),
                  selected: _alergenIds.contains(alergen.id),
                  selectedColor: NutriCareColors.wheat,
                  onSelected: (pilih) => setState(() {
                    if (pilih) {
                      _alergenIds.add(alergen.id);
                    } else {
                      _alergenIds.remove(alergen.id);
                    }
                  }),
                ),
              for (final nama in _pantangan)
                InputChip(
                  key: ValueKey('pantangan-$nama'),
                  label: Text(nama),
                  backgroundColor: NutriCareColors.wheat,
                  deleteButtonTooltipMessage: 'Hapus',
                  onDeleted: () => setState(() => _pantangan.remove(nama)),
                ),
              ActionChip(
                key: const ValueKey('tombol-tambah-alergi'),
                avatar: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Tambah Alergi'),
                onPressed: _tambahPantangan,
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Container(
            key: const ValueKey('info-alergi'),
            width: double.infinity,
            padding: const EdgeInsets.all(NutriCareSpacing.sm),
            decoration: BoxDecoration(
              color: adaPilihan
                  ? NutriCareColors.successBg
                  : NutriCareColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(NutriCareRadius.input),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  adaPilihan
                      ? Icons.restaurant_menu_rounded
                      : Icons.info_outline_rounded,
                  size: 18,
                  color: adaPilihan
                      ? NutriCareColors.success
                      : NutriCareColors.textSecondary,
                ),
                const SizedBox(width: NutriCareSpacing.xs),
                Expanded(
                  child: Text(
                    adaPilihan
                        ? (namaTerpilih.isEmpty
                              ? 'Pantangan tercatat: ${_pantangan.join(', ')}.'
                              : 'NutriPlate Terproteksi: menu yang mengandung '
                                    '${namaTerpilih.join(', ')} otomatis '
                                    'ditandai badge peringatan merah.')
                        : 'Belum ada alergi dipilih. Semua menu kantin akan '
                              'ditampilkan tanpa peringatan alergen.',
                    style: NutriCareText.caption,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuEstimasi() {
    final target = _targetEstimasi;
    if (target == null) {
      return NutriCard(
        key: const ValueKey('estimasi-kosong'),
        color: NutriCareColors.surfaceWarm,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.calculate_outlined,
              color: NutriCareColors.warning,
            ),
            const SizedBox(width: NutriCareSpacing.sm),
            Expanded(
              child: Text(
                'Lengkapi tanggal lahir, jenis kelamin, tinggi, dan berat '
                'badan untuk melihat estimasi target nutrisi harianmu.',
                style: NutriCareText.body,
              ),
            ),
          ],
        ),
      );
    }

    Widget tileMakan(String label, int persen, int gram, String makro) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.all(NutriCareSpacing.sm),
          decoration: BoxDecoration(
            color: NutriCareColors.surface,
            borderRadius: BorderRadius.circular(NutriCareRadius.input),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('$label $persen%', style: NutriCareText.caption),
              Text('$gram g', style: NutriCareText.title),
              Text(
                '${formatRibuan(kaloriDariGram(makro, gram))} kkal',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return NutriCard(
      color: NutriCareColors.surfaceWarm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const JudulKartu(
            'Estimasi target nutrisi harian',
            trailing: Pill(
              text: 'PERSONAL',
              background: NutriCareColors.surface,
              foreground: NutriCareColors.textSecondary,
            ),
          ),
          Text(
            'Formula BMR Mifflin-St Jeor × aktivitas',
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(NutriCareSpacing.md),
            decoration: BoxDecoration(
              color: NutriCareColors.surface,
              borderRadius: BorderRadius.circular(NutriCareRadius.input),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kebutuhan kalori',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      formatRibuan(target.kalori),
                      key: const ValueKey('estimasi-kalori'),
                      style: NutriCareText.heading1,
                    ),
                    const SizedBox(width: NutriCareSpacing.xs),
                    Text('kkal / hari', style: NutriCareText.caption),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          const JudulKartu('Distribusi makronutrien'),
          const SizedBox(height: NutriCareSpacing.xs),
          const DistribusiMakro(),
          const SizedBox(height: NutriCareSpacing.sm),
          Row(
            children: [
              tileMakan('Karbo', 55, target.karboG, 'karbo'),
              const SizedBox(width: NutriCareSpacing.xs),
              tileMakan('Protein', 15, target.proteinG, 'protein'),
              const SizedBox(width: NutriCareSpacing.xs),
              tileMakan('Lemak', 30, target.lemakG, 'lemak'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _persetujuan() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Checkbox(
              key: const ValueKey('cek-persetujuan'),
              value: _setuju,
              activeColor: NutriCareColors.forest,
              onChanged: (nilai) => setState(() => _setuju = nilai ?? false),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Saya menyetujui data kesehatan ini digunakan untuk '
                  'kalkulasi nutrisi personalisasi dan ditinjau secara etis '
                  'oleh Ahli Gizi saat sesi konsultasi klinis kampus.',
                  style: NutriCareText.caption,
                ),
              ),
            ),
          ],
        ),
        if (_dicobaSimpan && !_setuju)
          _pesanError('Persetujuan data wajib dicentang'),
      ],
    );
  }

  Widget _tombolSimpan() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton(
        key: const ValueKey('tombol-simpan'),
        onPressed: _menyimpan ? null : _simpan,
        child: _menyimpan
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: NutriCareColors.textOnBrand,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      widget.modeEdit
                          ? 'Simpan perubahan'
                          : 'Simpan & mulai jelajahi NutriCare',
                      overflow: TextOverflow.ellipsis,
                      style: NutriCareText.button.copyWith(
                        color: NutriCareColors.textOnBrand,
                      ),
                    ),
                  ),
                  const SizedBox(width: NutriCareSpacing.xs),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
      ),
    );
  }
}
