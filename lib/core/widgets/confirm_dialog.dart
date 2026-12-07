import 'package:flutter/material.dart';

import '../design_tokens.dart';
import 'nutricare_ui.dart';

// Dialog konfirmasi bersama. Mengembalikan true bila pengguna menekan tombol
// konfirmasi. `destruktif` mewarnai tombol konfirmasi merah.
Future<bool> tampilkanDialogKonfirmasi(
  BuildContext context, {
  required String judul,
  required String pesan,
  String labelKonfirmasi = 'Ya, lanjutkan',
  String labelBatal = 'Batal',
  bool destruktif = false,
  Widget? isiTambahan,
}) async {
  final hasil = await showDialog<bool>(
    context: context,
    builder: (context) => NutriCareTheme(
      child: AlertDialog(
        backgroundColor: NutriCareColors.surface,
        title: Text(judul, style: NutriCareText.title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(pesan, style: NutriCareText.body),
            if (isiTambahan != null) ...[
              const SizedBox(height: NutriCareSpacing.md),
              isiTambahan,
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(labelBatal),
          ),
          FilledButton(
            style: destruktif
                ? FilledButton.styleFrom(backgroundColor: NutriCareColors.error)
                : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(labelKonfirmasi),
          ),
        ],
      ),
    ),
  );
  return hasil ?? false;
}
