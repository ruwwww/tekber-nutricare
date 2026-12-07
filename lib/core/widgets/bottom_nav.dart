import 'package:flutter/material.dart';

import '../design_tokens.dart';

// Navbar mahasiswa sesuai Figma: Home · Nutri Track · (+) Calorie Scan ·
// Nutrisight · Profile. Tombol (+) bukan tab, ia membuka halaman scan.
class NutriBottomNav extends StatelessWidget {
  final int index;
  final ValueChanged<int> onPilih;
  final VoidCallback onScan;

  const NutriBottomNav({
    super.key,
    required this.index,
    required this.onPilih,
    required this.onScan,
  });

  static const _item = [
    (Icons.home_outlined, 'Home'),
    (Icons.edit_note_rounded, 'Nutri Track'),
    (Icons.newspaper_outlined, 'Nutrisight'),
    (Icons.person_outline_rounded, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(
          NutriCareSpacing.sm,
          0,
          NutriCareSpacing.sm,
          NutriCareSpacing.xs,
        ),
        padding: const EdgeInsets.symmetric(vertical: NutriCareSpacing.xs),
        decoration: BoxDecoration(
          color: NutriCareColors.mist,
          borderRadius: BorderRadius.circular(NutriCareRadius.sheet),
        ),
        child: Row(
          children: [
            _tombolTab(0),
            _tombolTab(1),
            Expanded(
              child: Center(
                heightFactor: 1,
                child: IconButton.filled(
                  tooltip: 'Calorie Scan',
                  onPressed: onScan,
                  style: IconButton.styleFrom(
                    backgroundColor: NutriCareColors.forest,
                    foregroundColor: NutriCareColors.textOnBrand,
                    fixedSize: const Size(56, 56),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 28),
                ),
              ),
            ),
            _tombolTab(2),
            _tombolTab(3),
          ],
        ),
      ),
    );
  }

  Widget _tombolTab(int i) {
    final (ikon, label) = _item[i];
    final aktif = index == i;
    final warna = aktif
        ? NutriCareColors.forest
        : NutriCareColors.textSecondary;
    return Expanded(
      child: Semantics(
        selected: aktif,
        button: true,
        child: InkWell(
          onTap: () => onPilih(i),
          borderRadius: BorderRadius.circular(NutriCareRadius.input),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(ikon, size: 22, color: warna),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: NutriCareText.overline.copyWith(
                    color: warna,
                    letterSpacing: 0,
                  ),
                ),
              ),
              Icon(
                Icons.circle,
                size: 5,
                color: aktif ? NutriCareColors.forest : Colors.transparent,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
