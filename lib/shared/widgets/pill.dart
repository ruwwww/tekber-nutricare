// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../text_styles.dart';
import '../../core/design_tokens.dart';

// Label berbentuk kapsul (badge kategori, "Tervalidasi", dll).
class Pill extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final IconData? icon;
  final double iconSize;
  final TextStyle? style;
  final EdgeInsets padding;

  const Pill({
    super.key,
    required this.text,
    this.background = NutriCareColors.wheat,
    this.foreground = NutriCareColors.textPrimary,
    this.icon,
    this.iconSize = 14,
    this.style,
    this.padding = const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: iconSize, color: foreground),
            const SizedBox(width: 6),
          ],
          Flexible(
            child: Text(
              text,
              overflow: TextOverflow.ellipsis,
              style: (style ?? AppText.pill).copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
