// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../../core/design_tokens.dart';

// Kotak hijau kecil berisi ikon daun (logo NutriCare di header).
class BrandBadge extends StatelessWidget {
  const BrandBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: NutriCareColors.forest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.eco_outlined, size: 18, color: Colors.white),
    );
  }
}
