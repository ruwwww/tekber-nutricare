// Dibuat oleh Fabian NRP <5026241087>
import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';
import '../../../core/format.dart';

// Foto profil bulat. Foto asli diambil dari profiles.foto_url bila berupa URL;
// kalau kosong dipakai ikon placeholder (aset Figma tidak di-commit).
class FotoProfil extends StatelessWidget {
  final String? fotoUrl;
  final double ukuran;
  final Widget? lencana; // ditaruh di pojok kanan bawah (kamera / centang)

  const FotoProfil({super.key, this.fotoUrl, this.ukuran = 64, this.lencana});

  @override
  Widget build(BuildContext context) {
    final punyaFoto = fotoUrl != null && fotoUrl!.startsWith('http');
    return SizedBox(
      width: ukuran,
      height: ukuran,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          CircleAvatar(
            radius: ukuran / 2,
            backgroundColor: NutriCareColors.mist,
            backgroundImage: punyaFoto ? NetworkImage(fotoUrl!) : null,
            child: punyaFoto
                ? null
                : Icon(
                    Icons.person_rounded,
                    size: ukuran * 0.5,
                    color: NutriCareColors.forest,
                  ),
          ),
          if (lencana != null)
            Positioned(right: -2, bottom: -2, child: lencana!),
        ],
      ),
    );
  }
}

// Judul kecil di dalam kartu (mis. "Parameter fisik").
class JudulKartu extends StatelessWidget {
  final String teks;
  final Widget? trailing;

  const JudulKartu(this.teks, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(teks, style: NutriCareText.label)),
        ?trailing,
      ],
    );
  }
}

// Skala BMI 15-35 dengan penanda posisi.
class BmiBar extends StatelessWidget {
  final double bmi;

  const BmiBar({super.key, required this.bmi});

  @override
  Widget build(BuildContext context) {
    var posisi = (bmi - 15) / 20;
    if (posisi < 0) posisi = 0;
    if (posisi > 1) posisi = 1;

    Widget segmen(int flex, Color warna) => Expanded(
      flex: flex,
      child: Container(height: 8, color: warna),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final lebar = constraints.maxWidth;
        return SizedBox(
          height: 16,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: Row(
                    children: [
                      segmen(35, NutriCareColors.info),
                      segmen(65, NutriCareColors.success),
                      segmen(50, NutriCareColors.warning),
                      segmen(50, NutriCareColors.error),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: (posisi * lebar - 2).clamp(0.0, lebar - 4).toDouble(),
                top: 0,
                child: Container(
                  key: const ValueKey('bmi-penanda'),
                  width: 4,
                  height: 16,
                  decoration: BoxDecoration(
                    color: NutriCareColors.textPrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// Bar distribusi makro (karbo / protein / lemak) dalam satu garis.
class DistribusiMakro extends StatelessWidget {
  final Color karbo;
  final Color protein;
  final Color lemak;

  const DistribusiMakro({
    super.key,
    this.karbo = NutriCareColors.warning,
    this.protein = NutriCareColors.leaf,
    this.lemak = NutriCareColors.sage,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Row(
        children: [
          Expanded(flex: 55, child: Container(height: 10, color: karbo)),
          Expanded(flex: 15, child: Container(height: 10, color: protein)),
          Expanded(flex: 30, child: Container(height: 10, color: lemak)),
        ],
      ),
    );
  }
}

// Satu baris progres makro: "Karbohidrat (55%)  316 g (1.265 kkal)" + bar.
class BarMakro extends StatelessWidget {
  final String label;
  final String nilai;
  final double fraksi; // 0..1
  final Color warna;

  const BarMakro({
    super.key,
    required this.label,
    required this.nilai,
    required this.fraksi,
    required this.warna,
  });

  @override
  Widget build(BuildContext context) {
    var isi = fraksi;
    if (isi < 0) isi = 0;
    if (isi > 1) isi = 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
            ),
            const SizedBox(width: NutriCareSpacing.xs),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NutriCareText.caption,
              ),
            ),
            Text(nilai, style: NutriCareText.caption),
          ],
        ),
        const SizedBox(height: NutriCareSpacing.xxs),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: isi,
            minHeight: 6,
            color: warna,
            backgroundColor: NutriCareColors.disabledBg,
          ),
        ),
      ],
    );
  }
}

// "172" untuk 172.0, "64,5" untuk 64.5.
String formatAngkaTubuh(double nilai) => formatDesimal(nilai);

// Dialog satu kolom teks (dipakai untuk menambah pantangan). Mengembalikan
// teks yang sudah di-trim, atau null bila dibatalkan / kosong.
Future<String?> tampilkanDialogTambahTeks(
  BuildContext context, {
  required String judul,
  required String petunjuk,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _DialogTambahTeks(judul: judul, petunjuk: petunjuk),
  );
}

class _DialogTambahTeks extends StatefulWidget {
  final String judul;
  final String petunjuk;

  const _DialogTambahTeks({required this.judul, required this.petunjuk});

  @override
  State<_DialogTambahTeks> createState() => _DialogTambahTeksState();
}

class _DialogTambahTeksState extends State<_DialogTambahTeks> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _simpan() {
    final teks = _controller.text.trim();
    Navigator.pop(context, teks.isEmpty ? null : teks);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: NutriCareColors.surface,
      title: Text(widget.judul, style: NutriCareText.title),
      content: TextField(
        key: const ValueKey('field-pantangan'),
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _simpan(),
        decoration: InputDecoration(hintText: widget.petunjuk),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const ValueKey('tombol-tambah-pantangan'),
          onPressed: _simpan,
          child: const Text('Tambah'),
        ),
      ],
    );
  }
}
