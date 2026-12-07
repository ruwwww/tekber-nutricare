import 'package:flutter/material.dart';

import '../../../core/foto.dart';
import '../../../core/demo_session.dart';
import '../../../core/design_tokens.dart';
import '../../../core/format.dart';
import '../../../core/widgets/nutricare_ui.dart';
import '../models/menu.dart';

class KartuRekomendasi extends StatelessWidget {
  final Menu menu;
  final VoidCallback onTap;
  final VoidCallback onTambah;

  const KartuRekomendasi({
    super.key,
    required this.menu,
    required this.onTap,
    required this.onTambah,
  });

  @override
  Widget build(BuildContext context) {
    return NutriCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(NutriCareRadius.card),
        child: Padding(
          padding: const EdgeInsets.all(NutriCareSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FotoPlaceholder(
                aset: fotoMenu(menu.nama),
                tinggi: 180,
                borderRadius: BorderRadius.circular(NutriCareRadius.input),
                overlay: Padding(
                  padding: const EdgeInsets.all(NutriCareSpacing.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: NutriCareSpacing.sm,
                          vertical: NutriCareSpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: NutriCareColors.surface,
                          borderRadius: BorderRadius.circular(
                            NutriCareRadius.full,
                          ),
                        ),
                        child: Text(
                          'BEBAS ALERGEN KAMU (AMAN)',
                          style: NutriCareText.overline.copyWith(
                            color: NutriCareColors.leaf,
                            fontSize: 10,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Align(
                        alignment: Alignment.bottomRight,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: NutriCareSpacing.sm,
                            vertical: NutriCareSpacing.xxs,
                          ),
                          decoration: BoxDecoration(
                            color: NutriCareColors.surfaceBrand,
                            borderRadius: BorderRadius.circular(
                              NutriCareRadius.full,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 14,
                                color: NutriCareColors.wheat,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${formatDesimal(menu.ratingRataRata)} '
                                '(${menu.jumlahUlasan})',
                                style: NutriCareText.caption.copyWith(
                                  color: NutriCareColors.textOnBrand,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: NutriCareSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(menu.nama, style: NutriCareText.title)),
                  Text(
                    formatRupiah(menu.harga),
                    style: NutriCareText.title.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: NutriCareSpacing.xxs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${menu.stan.lokasiKantin} · ${menu.stan.blok}',
                      style: NutriCareText.caption.copyWith(
                        color: NutriCareColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    menu.porsi,
                    style: NutriCareText.overline.copyWith(
                      color: NutriCareColors.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: NutriCareSpacing.sm),
              Container(
                padding: const EdgeInsets.all(NutriCareSpacing.sm),
                decoration: BoxDecoration(
                  color: NutriCareColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(NutriCareRadius.input),
                ),
                child: Row(
                  children: [
                    _Stat(
                      label: 'Kalori\n(TKPI)',
                      nilai: formatRibuan(menu.kalori),
                      satuan: 'kkal',
                      warna: NutriCareColors.forest,
                    ),
                    _Stat(
                      label: 'Protein',
                      nilai: '${formatDesimal(menu.proteinG)} g',
                      warna: NutriCareColors.leaf,
                    ),
                    _Stat(
                      label: 'Karbo',
                      nilai: '${formatDesimal(menu.karboG)} g',
                    ),
                    _Stat(
                      label: 'Lemak',
                      nilai: '${formatDesimal(menu.lemakG)} g',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: NutriCareSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onTambah,
                      icon: const Icon(Icons.add_circle_outline_rounded),
                      label: const Text('Tambah ke Nutri Track'),
                    ),
                  ),
                  const SizedBox(width: NutriCareSpacing.sm),
                  IconButton.outlined(
                    tooltip: 'Lihat detail menu',
                    onPressed: onTap,
                    icon: const Icon(Icons.info_outline_rounded),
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

class _Stat extends StatelessWidget {
  final String label;
  final String nilai;
  final String? satuan;
  final Color? warna;

  const _Stat({
    required this.label,
    required this.nilai,
    this.satuan,
    this.warna,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: NutriCareText.caption.copyWith(
              color: NutriCareColors.textSecondary,
            ),
          ),
          const SizedBox(height: NutriCareSpacing.xxs),
          Text.rich(
            TextSpan(
              text: nilai,
              style: NutriCareText.button.copyWith(
                color: warna ?? NutriCareColors.textPrimary,
              ),
              children: [
                if (satuan != null)
                  TextSpan(
                    text: ' $satuan',
                    style: NutriCareText.overline.copyWith(
                      fontWeight: FontWeight.w400,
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
}

class KartuMenu extends StatelessWidget {
  final Menu menu;
  final DemoSession session;
  final VoidCallback onTap;
  final VoidCallback? onTambah;

  const KartuMenu({
    super.key,
    required this.menu,
    required this.session,
    required this.onTap,
    this.onTambah,
  });

  @override
  Widget build(BuildContext context) {
    final alergenCocok = menu.alergenCocok(session.alergi);
    final berisiko = alergenCocok.isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: NutriCareSpacing.sm),
      child: NutriCard(
        color: berisiko ? NutriCareColors.surfaceSubtle : null,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(NutriCareRadius.card),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 96,
                    height: 96,
                    child: FotoPlaceholder(
                      aset: fotoMenu(menu.nama),
                      ikon: berisiko
                          ? Icons.no_food_rounded
                          : Icons.restaurant_rounded,
                      overlay: Align(
                        alignment: Alignment.bottomLeft,
                        child: Container(
                          margin: const EdgeInsets.all(6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: NutriCareColors.surface,
                            borderRadius: BorderRadius.circular(
                              NutriCareRadius.badge,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.star_rounded,
                                size: 12,
                                color: NutriCareColors.warning,
                              ),
                              Text(
                                formatDesimal(menu.ratingRataRata),
                                style: NutriCareText.overline,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: NutriCareSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          menu.nama,
                          style: NutriCareText.button.copyWith(
                            color: berisiko
                                ? NutriCareColors.textTertiary
                                : NutriCareColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${menu.stan.lokasiKantin} · ${menu.stan.blok}',
                          style: NutriCareText.caption.copyWith(
                            color: NutriCareColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: NutriCareSpacing.xxs),
                        Row(
                          children: [
                            Text(
                              formatRupiah(menu.harga),
                              style: NutriCareText.caption.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: NutriCareSpacing.sm),
                            Text(
                              '${formatRibuan(menu.kalori)} kkal',
                              style: NutriCareText.overline.copyWith(
                                color: NutriCareColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        if (!berisiko)
                          Text(
                            'P: ${formatDesimal(menu.proteinG)} g  •  '
                            'K: ${formatDesimal(menu.karboG)} g  •  '
                            'L: ${formatDesimal(menu.lemakG)} g',
                            style: NutriCareText.overline.copyWith(
                              color: NutriCareColors.textSecondary,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              if (berisiko) ...[
                const SizedBox(height: NutriCareSpacing.sm),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(NutriCareSpacing.sm),
                  decoration: BoxDecoration(
                    color: NutriCareColors.errorBg,
                    borderRadius: BorderRadius.circular(NutriCareRadius.input),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 18,
                        color: NutriCareColors.error,
                      ),
                      const SizedBox(width: NutriCareSpacing.xs),
                      Expanded(
                        child: Text(
                          'Mengandung Alergenmu\n'
                          '(${alergenCocok.map((a) => a.nama).join(', ')})',
                          style: NutriCareText.overline.copyWith(
                            color: NutriCareColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: NutriCareSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      berisiko ? alergenCocok.first.keterangan : menu.deskripsi,
                      style: NutriCareText.caption.copyWith(
                        color: NutriCareColors.textSecondary,
                      ),
                    ),
                  ),
                  if (berisiko)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: NutriCareSpacing.sm,
                        vertical: NutriCareSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: NutriCareColors.disabledBg,
                        borderRadius: BorderRadius.circular(
                          NutriCareRadius.full,
                        ),
                      ),
                      child: Text(
                        'Tidak Disarankan',
                        style: NutriCareText.caption.copyWith(
                          color: NutriCareColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    FilledButton.tonalIcon(
                      onPressed: onTambah,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Tambah'),
                      style: FilledButton.styleFrom(
                        backgroundColor: NutriCareColors.forest,
                        foregroundColor: NutriCareColors.textOnBrand,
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
