import 'package:flutter/material.dart';

import '../../../core/foto.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/app_states.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../data/consultation_repository.dart';
import '../models/consultation_models.dart';
import '../widgets/slot_picker.dart';
import 'consultation_record_page.dart';

class DokterPage extends StatefulWidget {
  final ConsultationRepository repository;

  const DokterPage({super.key, required this.repository});

  @override
  State<DokterPage> createState() => _DokterPageState();
}

class _DokterPageState extends State<DokterPage> {
  List<AhliGizi> _ahliGizi = [];
  bool _loading = true;
  String? _error;

  AhliGizi? _dipilih;
  JadwalSlot? _slotDipilih;
  bool _menyimpan = false;
  final _topik = TextEditingController();
  final _kunciPanel = GlobalKey();

  final Map<String, String> _ketersediaan = {};

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _topik.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final hasil = await widget.repository.ambilAhliGizi();
      setState(() {
        _ahliGizi = hasil;
        _dipilih ??= hasil.isEmpty ? null : hasil.first;
        _loading = false;
      });
      _muatKetersediaan(hasil);
    } catch (e) {
      setState(() {
        _error = 'Gagal memuat daftar ahli gizi: $e';
        _loading = false;
      });
    }
  }

  Future<void> _muatKetersediaan(List<AhliGizi> daftar) async {
    final kini = DateTime.now();
    for (final ahli in daftar) {
      try {
        for (var i = 0; i < 2; i++) {
          final tanggal = kini.add(Duration(days: i));
          final slots = await widget.repository.ambilJadwal(ahli.id, tanggal);
          final tersedia = slots.where((s) => s.bisaDipesan).length;
          if (tersedia > 0) {
            if (!mounted) return;
            setState(() {
              _ketersediaan[ahli.id] =
                  '$tersedia Sesi tersedia\n${i == 0 ? 'hari ini' : 'besok'}';
            });
            break;
          }
        }
      } catch (_) {
        // Label ketersediaan bersifat pelengkap.
      }
    }
  }

  // Pilih ahli gizi lalu gulir ke panel tanggal & sesi.
  void _pilihAhli(AhliGizi ahli) {
    if (_dipilih?.id != ahli.id) {
      setState(() {
        _dipilih = ahli;
        _slotDipilih = null;
      });
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final panel = _kunciPanel.currentContext;
      if (panel != null && panel.mounted) {
        Scrollable.ensureVisible(
          panel,
          duration: const Duration(milliseconds: 300),
        );
      }
    });
  }

  Future<void> _konfirmasi() async {
    final ahli = _dipilih;
    final slot = _slotDipilih;
    if (ahli == null || slot == null) return;

    final setuju = await tampilkanDialogKonfirmasi(
      context,
      judul: 'Konfirmasi reservasi',
      pesan:
          '${ahli.namaLengkap}\n${formatTanggalPanjang(slot.tanggal)} · '
          '${slot.labelSesi}\n\nReservasi dibuat dengan status menunggu '
          'konfirmasi ahli gizi.',
      labelKonfirmasi: 'Ya, reservasi',
    );
    if (!setuju || !mounted) return;

    setState(() => _menyimpan = true);
    try {
      await widget.repository.buatReservasi(
        jadwalId: slot.id,
        topik: _topik.text.trim().isEmpty ? null : _topik.text.trim(),
      );
      if (!mounted) return;
      tampilkanSnackBar(context, 'Reservasi berhasil dibuat.');
      setState(() {
        _dipilih = null;
        _slotDipilih = null;
        _topik.clear();
      });
      // Alur prototype: kembali dari Record menuju Home, bukan ke Dokter.
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => ConsultationRecordPage(repository: widget.repository),
        ),
      );
    } on SlotPenuhException catch (e) {
      if (mounted) {
        tampilkanSnackBar(context, e.pesan);
        setState(() => _slotDipilih = null);
      }
    } catch (e) {
      if (mounted) tampilkanSnackBar(context, 'Gagal membuat reservasi: $e');
    } finally {
      if (mounted) setState(() => _menyimpan = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return NutriCareTheme(
      child: Scaffold(
        appBar: const NutriCareAppBar(title: 'Dokter'),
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
          'LAYANAN MEDIS KAMPUS',
          style: NutriCareText.overline.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
        Text('Konsultasi Ahli Gizi', style: NutriCareText.heading2),
        const SizedBox(height: NutriCareSpacing.xs),
        Text(
          'Kenali dokter & reservasi sesi gizi untuk mahasiswa ITS',
          style: NutriCareText.body.copyWith(
            color: NutriCareColors.textSecondary,
          ),
        ),
        const SizedBox(height: NutriCareSpacing.md),
        NutriCard(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: NutriCareColors.sage,
              ),
              const SizedBox(width: NutriCareSpacing.sm),
              Expanded(
                child: Text(
                  'Aplikasi memberi saran dan rekomendasi pola makan, '
                  'bukan diagnosis atau tindakan medis darurat.',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: NutriCareSpacing.md),
        SegmentedKonsultasi(
          riwayatAktif: false,
          onPilihAhliGizi: () {},
          onRiwayat: () {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(
                builder: (_) =>
                    ConsultationRecordPage(repository: widget.repository),
              ),
            );
          },
        ),
        const SizedBox(height: NutriCareSpacing.md),
        if (_loading)
          const LoadingState(pesan: 'Memuat ahli gizi...')
        else if (_error != null)
          ErrorState(pesan: _error!, onRetry: _muat)
        else if (_ahliGizi.isEmpty)
          const EmptyState(
            ikon: Icons.medical_services_outlined,
            judul: 'Belum ada ahli gizi',
            pesan: 'Daftar ahli gizi belum tersedia.',
          )
        else
          for (final ahli in _ahliGizi) _buildKartuAhli(ahli),
        if (_dipilih != null)
          KeyedSubtree(key: _kunciPanel, child: _buildPanelBooking(_dipilih!)),
      ],
    );
  }

  Widget _buildKartuAhli(AhliGizi ahli) {
    final dipilih = _dipilih?.id == ahli.id;
    return Padding(
      padding: const EdgeInsets.only(bottom: NutriCareSpacing.md),
      child: Container(
        decoration: BoxDecoration(
          border: dipilih
              ? Border.all(color: NutriCareColors.leaf, width: 2)
              : null,
          borderRadius: BorderRadius.circular(NutriCareRadius.card),
        ),
        child: NutriCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FotoPlaceholder(
                    aset: fotoAhliGizi(ahli.namaLengkap),
                    ikon: Icons.medical_services_rounded,
                    lebar: 64,
                    tinggi: 64,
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
                                ahli.bidangUtama.toUpperCase(),
                                style: NutriCareText.overline.copyWith(
                                  color: NutriCareColors.textSecondary,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.star_outline_rounded,
                              size: 16,
                              color: NutriCareColors.warning,
                            ),
                            Text(
                              formatDesimal(ahli.rating),
                              style: NutriCareText.caption.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Text(ahli.namaLengkap, style: NutriCareText.title),
                        Text(
                          ahli.instansi,
                          style: NutriCareText.caption.copyWith(
                            color: NutriCareColors.textSecondary,
                          ),
                        ),
                        Text(
                          '${ahli.jumlahSesiSelesai} sesi  •  '
                          '${ahli.pengalamanTahun} thn pengalaman',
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
              Wrap(
                spacing: NutriCareSpacing.xs,
                runSpacing: NutriCareSpacing.xs,
                children: [
                  for (final keahlian in ahli.keahlian)
                    Chip(
                      label: Text(keahlian),
                      backgroundColor: NutriCareColors.surfaceWarm,
                      side: BorderSide.none,
                      labelStyle: NutriCareText.caption.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: NutriCareSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: NutriCareColors.forest,
                        ),
                        const SizedBox(width: NutriCareSpacing.xs),
                        Flexible(
                          child: Text(
                            _ketersediaan[ahli.id] ?? 'Cek jadwal\ntersedia',
                            style: NutriCareText.caption.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: () => _pilihAhli(ahli),
                    child: const Text('Pilih jadwal konsultasi'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPanelBooking(AhliGizi ahli) {
    return NutriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.calendar_month_rounded,
                color: NutriCareColors.forest,
              ),
              const SizedBox(width: NutriCareSpacing.xs),
              Expanded(
                child: Text('Pilih tanggal & Sesi', style: NutriCareText.title),
              ),
              Flexible(
                child: Chip(
                  label: Text(
                    ahli.namaPendek.toUpperCase(),
                    style: NutriCareText.overline.copyWith(fontSize: 10),
                    overflow: TextOverflow.ellipsis,
                  ),
                  backgroundColor: NutriCareColors.surfaceSubtle,
                  side: BorderSide.none,
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          SlotPicker(
            key: ValueKey(ahli.id),
            repository: widget.repository,
            ahliGizi: ahli,
            onSlotDipilih: (slot) => setState(() => _slotDipilih = slot),
          ),
          const SizedBox(height: NutriCareSpacing.sm),
          // K11: topik opsional, tampil di Consultation Record.
          TextField(
            controller: _topik,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Topik konsultasi (opsional)',
              hintText: 'mis. evaluasi defisit protein & alergi kacang',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: NutriCareSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.description_outlined,
                size: 18,
                color: NutriCareColors.sage,
              ),
              const SizedBox(width: NutriCareSpacing.xs),
              Expanded(
                child: Text(
                  'Ahli gizi akan meninjau catatan Food Diary & riwayat '
                  'alergimu sebelum sesi.',
                  style: NutriCareText.caption.copyWith(
                    color: NutriCareColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: NutriCareSpacing.md),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _slotDipilih == null || _menyimpan
                  ? null
                  : _konfirmasi,
              icon: _menyimpan
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check_circle_outline_rounded),
              label: const Text('Konfirmasi reservasi'),
            ),
          ),
        ],
      ),
    );
  }
}

// Segmented "Pilih Ahli Gizi" / "Riwayat Konsultasi" yang dipakai
// layar Dokter dan Consultation Record.
class SegmentedKonsultasi extends StatelessWidget {
  final bool riwayatAktif;
  final VoidCallback onPilihAhliGizi;
  final VoidCallback onRiwayat;

  const SegmentedKonsultasi({
    super.key,
    required this.riwayatAktif,
    required this.onPilihAhliGizi,
    required this.onRiwayat,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(NutriCareSpacing.xxs),
      decoration: BoxDecoration(
        color: NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.full),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Segmen(
              label: 'Pilih Ahli Gizi',
              aktif: !riwayatAktif,
              onTap: onPilihAhliGizi,
            ),
          ),
          Expanded(
            child: _Segmen(
              label: 'Riwayat Konsultasi',
              aktif: riwayatAktif,
              onTap: onRiwayat,
            ),
          ),
        ],
      ),
    );
  }
}

class _Segmen extends StatelessWidget {
  final String label;
  final bool aktif;
  final VoidCallback onTap;

  const _Segmen({
    required this.label,
    required this.aktif,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: aktif ? NutriCareColors.forest : Colors.transparent,
      borderRadius: BorderRadius.circular(NutriCareRadius.full),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NutriCareRadius.full),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: NutriCareSpacing.sm),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: NutriCareText.caption.copyWith(
              color: aktif
                  ? NutriCareColors.textOnBrand
                  : NutriCareColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
