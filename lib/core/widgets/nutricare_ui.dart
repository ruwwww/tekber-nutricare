import 'package:flutter/material.dart';

import '../../shared/widgets/user_avatar.dart';
import '../app_routes.dart';
import '../design_tokens.dart';

// App bar konsisten untuk layar NutriPlate / Detail Menu / Dokter / Record.
// Foto profil memakai placeholder karena lisensi aset Figma tidak diketahui.
class NutriCareAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;

  const NutriCareAppBar({super.key, required this.title});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: NutriCareSpacing.screenMargin,
          vertical: NutriCareSpacing.xs,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Kembali',
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                }
              },
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: NutriCareColors.forest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.eco_rounded,
                color: NutriCareColors.textOnBrand,
              ),
            ),
            const SizedBox(width: NutriCareSpacing.xs),
            Expanded(
              child: Text(
                title,
                style: NutriCareText.title,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            UserAvatar(
              onTap: () => Navigator.pushNamed(context, AppRoutes.profil),
            ),
          ],
        ),
      ),
    );
  }
}

// Tema warna Figma untuk layar NutriPlate / Dokter / Record, tanpa mengubah
// tema layar anggota lain.
class NutriCareTheme extends StatelessWidget {
  final Widget child;

  const NutriCareTheme({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dasar = nutriCareTheme();
    return Theme(
      data: dasar.copyWith(
        chipTheme: dasar.chipTheme.copyWith(
          showCheckmark: false,
          backgroundColor: NutriCareColors.surface,
          selectedColor: NutriCareColors.forest,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          labelStyle: NutriCareText.caption.copyWith(
            color: WidgetStateColor.resolveWith(
              (s) => s.contains(WidgetState.selected)
                  ? NutriCareColors.textOnBrand
                  : NutriCareColors.textPrimary,
            ),
          ),
        ),
      ),
      child: child,
    );
  }
}

// Kartu putih standar (radius 24, padding 16).
class NutriCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  const NutriCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(NutriCareSpacing.md),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? NutriCareColors.surface,
        borderRadius: BorderRadius.circular(NutriCareRadius.card),
      ),
      child: child,
    );
  }
}

// Placeholder foto menu/ahli gizi (aset Figma tidak di-commit).
class FotoPlaceholder extends StatelessWidget {
  final IconData ikon;
  final double? tinggi;
  final double lebar;
  final Widget? overlay;
  final BorderRadius? borderRadius;
  final String? aset; // foto; tanpa ini tampil gradasi + ikon

  const FotoPlaceholder({
    super.key,
    this.ikon = Icons.restaurant_rounded,
    this.tinggi,
    this.lebar = double.infinity,
    this.overlay,
    this.borderRadius,
    this.aset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: tinggi,
      width: lebar,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [NutriCareColors.wheat, NutriCareColors.sage],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius:
            borderRadius ?? BorderRadius.circular(NutriCareRadius.input),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (aset == null)
            Icon(ikon, size: 48, color: NutriCareColors.textOnBrand)
          else
            Image.asset(
              aset!,
              fit: BoxFit.cover,
              // Potret tinggi: geser ke atas supaya wajah tidak terpotong.
              alignment: const Alignment(0, -0.3),
              errorBuilder: (_, _, _) =>
                  Icon(ikon, size: 48, color: NutriCareColors.textOnBrand),
            ),
          ?overlay,
        ],
      ),
    );
  }
}

class RatingBintang extends StatelessWidget {
  final int rating; // 1..5
  final double ukuran;

  const RatingBintang({super.key, required this.rating, this.ukuran = 16});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= rating ? Icons.star_rounded : Icons.star_border_rounded,
            size: ukuran,
            color: NutriCareColors.warning,
          ),
      ],
    );
  }
}
