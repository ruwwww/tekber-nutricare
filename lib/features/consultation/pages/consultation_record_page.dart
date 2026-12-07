import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/foto.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../data/consultation_repository.dart';
import '../models/consultation_models.dart';
import '../widgets/slot_picker.dart';
import 'dokter_page.dart';

enum _FilterRecord { semua, reservasi, selesai, reschedule, dibatalkan }

class ConsultationRecordPage extends StatefulWidget {
  final ConsultationRepository repository;

  const ConsultationRecordPage({super.key, required this.repository});

  @override
  State<ConsultationRecordPage> createState() => _ConsultationRecordPageState();
}

class _ConsultationRecordPageState extends State<ConsultationRecordPage> {
  List<Reservasi> _reservasi = [];
  bool _loading = true;
  String? _error;
  _FilterRecord _filter = _FilterRecord.semua;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await widget.repository.ambilReservasiSaya();
      setState(() {
        _reservasi = hasil;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Gagal memuat riwayat konsultasi: $e';
        _loading = false;
      });
    }
  }

  List<Reservasi> get _tersaring => _reservasi.where((r) {
    return switch (_filter) {
      _FilterRecord.semua => true, // termasuk ditolak (dengan alasan)
      _FilterRecord.reservasi => r.isAktif,
      _FilterRecord.selesai => r.status == StatusReservasi.selesai,
      _FilterRecord.reschedule => r.status == StatusReservasi.reschedule,
      _FilterRecord.dibatalkan => r.status == StatusReservasi.dibatalkan,
    };
  }).toList();

  Future<void> _bukaUrl(String url, String gagalPesan) async {
    final uri = Uri.tryParse(url);
    if (uri == null || !(await canLaunchUrl(uri))) {
      if (mounted) tampilkanSnackBar(context, gagalPesan);
      return;
    }
    final sukses = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!sukses && mounted) tampilkanSnackBar(context, gagalPesan);
  }

  Future<void> _batalkan(Reservasi r) async {
    final alasan = TextEditingController();
    final setuju = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Batalkan reservasi?',
      pesan:
          'Sesi ${labelStatusReservasi(r.status)} dengan ${r.ahliGizi.namaLengkap} '
          'pada ${formatTanggalPanjang(r.jadwal.tanggal)} '
          '${r.jadwal.rentangJam} akan dibatalkan. Riwayat tetap tersimpan '
          'dan slot menjadi tersedia lagi.',
      labelKonfirmasi: 'Batalkan reservasi',
      destruktif: true,
      isiTambahan: TextField(
        controller: alasan,
        maxLines: 2,
        decoration: const InputDecoration(
          labelText: 'Alasan (opsional)',
          border: OutlineInputBorder(),
        ),
      ),
    );
    if (!setuju || !mounted) return;
    try {
      await widget.repository.batalkan(
        reservasiId: r.id,
        alasan: alasan.text.trim(),
      );
      if (!mounted) return;
      tampilkanSnackBar(context, 'Reservasi dibatalkan. Slot bebas lagi.');
      _muat();
    } catch (e) {
      if (mounted) tampilkanSnackBar(context, 'Gagal membatalkan: $e');
    }
    // Controller tidak di-dispose manual: dialog masih beranimasi keluar.
  }

  Future<void> _reschedule(Reservasi r) async {
    if (!r.bisaReschedule(DateTime.now())) {
      tampilkanSnackBar(
        context,
        'Reschedule hanya bisa dilakukan paling lambat H-1 sebelum sesi.',
      );
      return;
    }

    JadwalSlot? slotBaru;
    final alasan = TextEditingController();
    var menyimpan = false;

    final selesai = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => NutriCareTheme(
        child: StatefulBuilder(
          builder: (context, setSheetState) => Padding(
            padding: EdgeInsets.fromLTRB(
              NutriCareSpacing.lg,
              NutriCareSpacing.lg,
              NutriCareSpacing.lg,
              NutriCareSpacing.lg + MediaQuery.of(context).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Reschedule Jadwal', style: NutriCareText.title),
                  Text(
                    r.ahliGizi.namaLengkap,
                    style: NutriCareText.caption.copyWith(
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: NutriCareSpacing.sm),
                  SlotPicker(
                    repository: widget.repository,
                    ahliGizi: r.ahliGizi,
                    jadwalIdDikecualikan: r.jadwalId,
                    onSlotDipilih: (slot) =>
                        setSheetState(() => slotBaru = slot),
                  ),
                  TextField(
                    controller: alasan,
                    decoration: const InputDecoration(
                      labelText: 'Alasan reschedule (opsional)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: NutriCareSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: slotBaru == null || menyimpan
                          ? null
                          : () async {
                              setSheetState(() => menyimpan = true);
                              try {
                                await widget.repository.reschedule(
                                  reservasiId: r.id,
                                  jadwalIdBaru: slotBaru!.id,
                                  alasan: alasan.text.trim(),
                                );
                                if (context.mounted) {
                                  Navigator.pop(context, true);
                                }
                              } on SlotPenuhException catch (e) {
                                if (context.mounted) {
                                  tampilkanSnackBar(context, e.pesan);
                                }
                                setSheetState(() {
                                  menyimpan = false;
                                  slotBaru = null;
                                });
                              } catch (e) {
                                if (context.mounted) {
                                  tampilkanSnackBar(
                                    context,
                                    'Gagal reschedule: $e',
                                  );
                                }
                                setSheetState(() => menyimpan = false);
                              }
                            },
                      child: const Text('Simpan jadwal baru'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    // Controller tidak di-dispose manual: sheet masih beranimasi keluar.
    if (selesai == true && mounted) {
      tampilkanSnackBar(
        context,
        'Reschedule berhasil. Slot lama tersedia lagi.',
      );
      _muat();
    }
  }

  void _keDokter() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => DokterPage(repository: widget.repository),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return NutriCareTheme(
      child: Scaffold(
        appBar: const NutriCareAppBar(title: 'Consultation Record'),
        body: RefreshIndicator(onRefresh: _muat, child: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        NutriCareSpacing.screenMargin,
        0,
        NutriCareSpacing.screenMargin,
        NutriCareSpacing.xl,
      ),
      children: [
        Text(
          'Pantau status reservasi, tautan sesi Meet, dan resume diet '
          'rekomendasi Ahli Gizi Kampus ITS',
          style: NutriCareText.caption.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
        const SizedBox(height: NutriCareSpacing.md),
        SegmentedKonsultasi(
          riwayatAktif: true,
          onPilihAhliGizi: _keDokter,
          onRiwayat: () {},
        ),
        const SizedBox(height: NutriCareSpacing.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final (filter, label) in [
                (_FilterRecord.semua, 'Semua'),
                (_FilterRecord.reservasi, 'Reservasi (Aktif)'),
                (_FilterRecord.selesai, 'Selesai'),
                (_FilterRecord.reschedule, 'Reschedule'),
                (_FilterRecord.dibatalkan, 'Dibatalkan'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: NutriCareSpacing.xs),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: NutriCareSpacing.sm),
        if (_loading)
          const LoadingState(pesan: 'Memuat riwayat konsultasi...')
        else if (_error != null)
          ErrorState(pesan: _error!, onRetry: _muat)
        else if (_reservasi.isEmpty)
          EmptyState(
            ikon: Icons.event_note_rounded,
            judul: 'Belum ada konsultasi',
            pesan: 'Kamu belum punya reservasi maupun riwayat konsultasi.',
            labelAksi: '+ Reservasi Ahli Gizi Kampus',
            onAksi: _keDokter,
          )
        else if (_tersaring.isEmpty)
          const EmptyState(
            ikon: Icons.filter_alt_off_rounded,
            judul: 'Tidak ada data pada filter ini',
            pesan: 'Coba pilih status lain.',
          )
        else
          ..._buildDaftar(),
        const SizedBox(height: NutriCareSpacing.md),
        _buildCtaBaru(),
        const SizedBox(height: NutriCareSpacing.sm),
        Text(
          'NutriCare memfasilitasi konsultasi gizi preventif & pola makan '
          'sehat civitas akademika ITS. Untuk kondisi darurat medis, '
          'kunjungi Medical Center ITS.',
          textAlign: TextAlign.center,
          style: NutriCareText.caption.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
      ],
    );
  }

  List<Widget> _buildDaftar() {
    final aktif = _tersaring.where((r) => r.isAktif).toList();
    final riwayat = _tersaring.where((r) => !r.isAktif).toList();
    final selesai = _reservasi
        .where((r) => r.status == StatusReservasi.selesai)
        .length;

    return [
      for (final r in aktif)
        _KartuAktif(
          reservasi: r,
          onBukaMeet: () => _bukaUrl(
            r.linkMeeting!,
            'Tautan Meet tidak bisa dibuka di perangkat ini.',
          ),
          onReschedule: () => _reschedule(r),
          onBatalkan: () => _batalkan(r),
        ),
      if (riwayat.isNotEmpty) ...[
        Row(
          children: [
            Expanded(
              child: Text(
                'Riwayat & catatan konsultasi',
                style: NutriCareText.heading2,
              ),
            ),
            Text(
              '$selesai Sesi selesai',
              style: NutriCareText.caption.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.sm),
        for (final r in riwayat)
          _KartuRiwayat(
            reservasi: r,
            onUnduh: (url) => _bukaUrl(url, 'PDF resume tidak bisa dibuka.'),
          ),
      ],
    ];
  }

  Widget _buildCtaBaru() {
    return NutriCard(
      child: Column(
        children: [
          Row(
            children: [
              const Icon(
                Icons.support_agent_rounded,
                size: 32,
                color: NutriCareColors.forest,
              ),
              const SizedBox(width: NutriCareSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Perlu jadwal konsultasi Baru?',
                      style: NutriCareText.title,
                    ),
                    Text(
                      'Konsultasikan target gizi, persiapan lab, '
                      'atau alergi makanan kantin',
                      style: NutriCareText.caption.copyWith(
                        color: NutriCareColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _keDokter,
              icon: const Icon(Icons.add_circle_outline_rounded),
              label: const Text('+ Reservasi Ahli Gizi Kampus'),
            ),
          ),
        ],
      ),
    );
  }
}

class _KartuAktif extends StatelessWidget {
  final Reservasi reservasi;
  final VoidCallback onBukaMeet;
  final VoidCallback onReschedule;
  final VoidCallback onBatalkan;

  const _KartuAktif({
    required this.reservasi,
    required this.onBukaMeet,
    required this.onReschedule,
    required this.onBatalkan,
  });

  @override
  Widget build(BuildContext context) {
    final r = reservasi;
    final kini = DateTime.now();
    final hariIni = DateTime(kini.year, kini.month, kini.day);
    final selisih = r.jadwal.tanggal.difference(hariIni).inDays;
    final awalanTanggal = switch (selisih) {
      0 => 'Hari ini',
      1 => 'Besok',
      _ => null,
    };
    final tanggal = awalanTanggal == null
        ? formatTanggalPanjang(r.jadwal.tanggal)
        : '$awalanTanggal, ${formatTanggalPanjang(r.jadwal.tanggal)}';
    final bisaReschedule = r.bisaReschedule(kini);

    return Padding(
      padding: const EdgeInsets.only(bottom: NutriCareSpacing.md),
      child: NutriCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Icon(
                        Icons.circle,
                        size: 10,
                        color: r.status == StatusReservasi.terkonfirmasi
                            ? NutriCareColors.leaf
                            : NutriCareColors.warning,
                      ),
                      const SizedBox(width: NutriCareSpacing.xs),
                      Flexible(
                        child: Text(
                          '${labelStatusReservasi(r.status)} · '
                          'Sesi ${r.jadwal.sesi}',
                          style: NutriCareText.caption.copyWith(
                            color: NutriCareColors.leaf,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.schedule_rounded,
                  size: 16,
                  color: NutriCareColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  '${r.jadwal.durasiMenit} Menit',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            Row(
              children: [
                FotoPlaceholder(
                  aset: fotoAhliGizi(r.ahliGizi.namaLengkap),
                  ikon: Icons.medical_services_rounded,
                  lebar: 56,
                  tinggi: 56,
                ),
                const SizedBox(width: NutriCareSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.ahliGizi.namaLengkap, style: NutriCareText.title),
                      Text(
                        r.ahliGizi.instansi,
                        style: NutriCareText.caption.copyWith(
                          color: NutriCareColors.textSecondary,
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.star_outline_rounded,
                            size: 16,
                            color: NutriCareColors.warning,
                          ),
                          Expanded(
                            child: Text(
                              '${formatDesimal(r.ahliGizi.rating)}  ·  '
                              '${r.ahliGizi.bidangUtama}',
                              style: NutriCareText.caption.copyWith(
                                color: NutriCareColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(NutriCareSpacing.sm),
              decoration: BoxDecoration(
                color: NutriCareColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(NutriCareRadius.input),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 18,
                    color: NutriCareColors.forest,
                  ),
                  const SizedBox(width: NutriCareSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(tanggal, style: NutriCareText.caption),
                        Text(
                          r.jadwal.rentangJam,
                          style: NutriCareText.caption.copyWith(
                            color: NutriCareColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    r.jadwal.platform == 'tatap_muka' ? 'Tatap muka' : 'Online',
                    style: NutriCareText.overline.copyWith(
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (r.topik?.isNotEmpty ?? false) ...[
              const SizedBox(height: NutriCareSpacing.xs),
              Text('Topik: ${r.topik}', style: NutriCareText.caption),
            ],
            if (r.status == StatusReservasi.ditolak &&
                (r.alasan?.isNotEmpty ?? false))
              Text(
                'Alasan: ${r.alasan}',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.error,
                ),
              ),
            const SizedBox(height: NutriCareSpacing.sm),
            Text(
              'Ahli gizi telah menerima rangkuman Food Diary 7 hari '
              'terakhirmu untuk bahan telaah klinis sesi ini.',
              style: NutriCareText.caption.copyWith(
                color: NutriCareColors.textSecondary,
              ),
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            // K2/D-01: buka link_meeting eksternal, hanya jika terkonfirmasi.
            if (r.bisaBukaMeet)
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: onBukaMeet,
                  icon: const Icon(Icons.videocam_outlined),
                  label: const Text('Buka Tautan Meet'),
                ),
              )
            else
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.videocam_outlined),
                  label: Text(
                    r.status == StatusReservasi.terkonfirmasi
                        ? 'Tautan Meet belum tersedia'
                        : 'Menunggu konfirmasi ahli gizi',
                  ),
                ),
              ),
            Wrap(
              spacing: NutriCareSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: bisaReschedule ? onReschedule : null,
                  icon: const Icon(Icons.edit_calendar_outlined, size: 18),
                  label: Text(
                    bisaReschedule
                        ? 'Reschedule Jadwal'
                        : 'Reschedule (maks. H-1)',
                  ),
                ),
                TextButton(
                  onPressed: onBatalkan,
                  style: TextButton.styleFrom(
                    foregroundColor: NutriCareColors.error,
                  ),
                  child: const Text('Batalkan reservasi'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KartuRiwayat extends StatelessWidget {
  final Reservasi reservasi;
  final ValueChanged<String> onUnduh;

  const _KartuRiwayat({required this.reservasi, required this.onUnduh});

  @override
  Widget build(BuildContext context) {
    final r = reservasi;
    // Mahasiswa hanya melihat resume berstatus terbit.
    final resume = r.resume?.status == 'terbit' ? r.resume : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: NutriCareSpacing.md),
      child: NutriCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  size: 16,
                  color: NutriCareColors.leaf,
                ),
                const SizedBox(width: NutriCareSpacing.xs),
                Expanded(
                  child: Text(
                    '${labelStatusReservasi(r.status)} · '
                    '${formatTanggalSingkat(r.jadwal.tanggal)} '
                    '${r.jadwal.tanggal.year}',
                    style: NutriCareText.caption.copyWith(
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: NutriCareSpacing.sm),
            Row(
              children: [
                FotoPlaceholder(
                  aset: fotoAhliGizi(r.ahliGizi.namaLengkap),
                  ikon: Icons.medical_services_rounded,
                  lebar: 48,
                  tinggi: 48,
                ),
                const SizedBox(width: NutriCareSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.ahliGizi.namaLengkap, style: NutriCareText.title),
                      if (r.topik?.isNotEmpty ?? false)
                        Text(
                          'Topik: ${r.topik}',
                          style: NutriCareText.caption.copyWith(
                            color: NutriCareColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (r.alasan?.isNotEmpty ?? false) ...[
              const SizedBox(height: NutriCareSpacing.xs),
              Text('Alasan: ${r.alasan}', style: NutriCareText.caption),
            ],
            if (resume != null) ...[
              const SizedBox(height: NutriCareSpacing.sm),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(NutriCareSpacing.md),
                decoration: BoxDecoration(
                  color: NutriCareColors.surfaceWarm,
                  borderRadius: BorderRadius.circular(NutriCareRadius.input),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Catatan hasil & rekomendasi klinis',
                            style: NutriCareText.caption.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          'RESUME RESMI',
                          style: NutriCareText.overline.copyWith(
                            color: NutriCareColors.warning,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: NutriCareSpacing.sm),
                    _BagianResume(
                      ikon: Icons.assignment_turned_in_outlined,
                      judul: 'EVALUASI FOOD DIARY', // K4
                      isi: resume.evaluasiFoodDiary,
                    ),
                    const SizedBox(height: NutriCareSpacing.sm),
                    _BagianResume(
                      ikon: Icons.restaurant_outlined,
                      judul: 'RENCANA MAKAN', // K4
                      centang: true,
                      isi:
                          '${resume.rencanaDiet}'
                          '${resume.targetAirMl != null ? '\nTarget asupan air putih: minimal ${formatDesimal(resume.targetAirMl! / 1000)} liter/hari mengingat aktivitas praktikum padat di lab.' : ''}',
                    ),
                    const SizedBox(height: NutriCareSpacing.sm),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(NutriCareSpacing.sm),
                      decoration: BoxDecoration(
                        color: NutriCareColors.surface,
                        borderRadius: BorderRadius.circular(
                          NutriCareRadius.input,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.picture_as_pdf_outlined,
                                color: NutriCareColors.error,
                              ),
                              const SizedBox(width: NutriCareSpacing.xs),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      resume.namaFilePdf.isEmpty
                                          ? 'Resume konsultasi'
                                          : resume.namaFilePdf,
                                      style: NutriCareText.caption,
                                    ),
                                    Text(
                                      'Resume diet (PDF)',
                                      style: NutriCareText.overline.copyWith(
                                        color: NutriCareColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: NutriCareSpacing.xs),
                          Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.tonalIcon(
                              onPressed: resume.pdfUrl?.isNotEmpty ?? false
                                  ? () => onUnduh(resume.pdfUrl!)
                                  : null,
                              icon: const Icon(
                                Icons.download_rounded,
                                size: 18,
                              ),
                              label: Text(
                                resume.pdfUrl?.isNotEmpty ?? false
                                    ? 'Unduh'
                                    : 'Unduh (PDF belum tersedia)',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (resume.evaluasiLanjutanHari != null) ...[
                      const SizedBox(height: NutriCareSpacing.sm),
                      Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 16,
                            color: NutriCareColors.info,
                          ),
                          const SizedBox(width: NutriCareSpacing.xs),
                          Expanded(
                            child: Text(
                              'Jadwal evaluasi lanjutan disarankan dalam '
                              '${resume.evaluasiLanjutanHari} hari.',
                              style: NutriCareText.caption,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ] else if (r.status == StatusReservasi.selesai) ...[
              const SizedBox(height: NutriCareSpacing.sm),
              Text(
                'Resume konsultasi belum diterbitkan ahli gizi.',
                style: NutriCareText.caption.copyWith(
                  color: NutriCareColors.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BagianResume extends StatelessWidget {
  final IconData ikon;
  final String judul;
  final String isi;
  final bool centang; // tiap baris diberi tanda centang (Figma)

  const _BagianResume({
    required this.ikon,
    required this.judul,
    required this.isi,
    this.centang = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(NutriCareSpacing.sm),
      decoration: BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.input),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(ikon, size: 16, color: NutriCareColors.warning),
              const SizedBox(width: NutriCareSpacing.xs),
              Expanded(
                child: Text(
                  judul,
                  style: NutriCareText.overline.copyWith(
                    color: NutriCareColors.warning,
                    fontSize: 10,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          if (centang)
            for (final baris in isi.split('\n').where((b) => b.isNotEmpty))
              Padding(
                padding: const EdgeInsets.only(bottom: NutriCareSpacing.xxs),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_rounded,
                      size: 16,
                      color: NutriCareColors.leaf,
                    ),
                    const SizedBox(width: NutriCareSpacing.xs),
                    Expanded(child: Text(baris, style: NutriCareText.caption)),
                  ],
                ),
              )
          else
            Text(isi, style: NutriCareText.caption),
        ],
      ),
    );
  }
}
