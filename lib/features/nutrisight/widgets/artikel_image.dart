// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../../../core/widgets/nutricare_ui.dart';

// Gambar artikel: path asset (mode memory) atau URL gambar_url (mode Supabase).
class ArtikelImage extends StatelessWidget {
  final String sumber;
  final double? width;
  final double? height;

  const ArtikelImage(this.sumber, {super.key, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    if (sumber.isEmpty) return _placeholder();
    if (sumber.startsWith('http')) {
      return Image.network(
        sumber,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    }
    return Image.asset(sumber, width: width, height: height, fit: BoxFit.cover);
  }

  Widget _placeholder() => FotoPlaceholder(
    ikon: Icons.article_outlined,
    tinggi: height,
    lebar: width ?? double.infinity,
    borderRadius: BorderRadius.zero,
  );
}
