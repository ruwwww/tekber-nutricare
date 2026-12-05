// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../core/design_tokens.dart';

// Variasi gaya teks dari Figma yang belum ada di NutriCareText.
// Semua tetap memakai font Manrope dan warna dari design_tokens.dart.
abstract final class AppText {
  static const TextStyle labelUpper = NutriCareText.overline;
  static const TextStyle heading = NutriCareText.title;
  static const TextStyle button = NutriCareText.button;

  static const TextStyle pill = TextStyle(
    fontFamily: NutriCareText.family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle meta = TextStyle(
    fontFamily: NutriCareText.family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w500,
    color: NutriCareColors.textSecondary,
  );
}
