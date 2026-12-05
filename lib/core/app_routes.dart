// Dibuat oleh M Erfan Zidni NRP 5026241177
//
// Nama route untuk layar milik anggota tim lain.
// Layar autentikasi memanggil layar ini lewat Navigator.pushNamed, jadi tidak
// perlu meng-import file teman. Pemilik layar cukup mendaftarkan route-nya di
// `routes` MaterialApp (lib/main.dart). Selama belum terdaftar, onUnknownRoute
// menampilkan halaman "sedang dikerjakan" supaya aplikasi tidak crash.
import 'package:flutter/material.dart';

abstract final class AppRoutes {
  /// Biodata Mahasiswa (09-lengkapi-biodata), PIC Fabian.
  static const biodata = '/biodata';

  /// Login Ahli Gizi (Ahli Gizi/03-masuk), PIC Fairuz.
  static const loginAhliGizi = '/ahli-gizi/masuk';

  // Dibuat oleh Fauzan Azura NRP 5026241161
  /// Notifikasi (11-notifikasi), PIC Hasna. Dipanggil dari header NutriSight.
  static const notifikasi = '/notifikasi';

  /// Profile Page (22-profile), PIC Fabian. Dipanggil dari avatar header.
  static const profil = '/profil';
  // ---------------------------------------------------------------------------

  static Route<void> onUnknownRoute(RouteSettings settings) {
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => UnderConstructionPage(routeName: settings.name),
    );
  }
}

/// Halaman sementara untuk route yang belum dibuat.
class UnderConstructionPage extends StatelessWidget {
  const UnderConstructionPage({super.key, this.routeName});

  final String? routeName;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Segera hadir')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.construction_outlined, size: 40, color: colors.primary),
              const SizedBox(height: 16),
              Text(
                'Halaman ini sedang dikerjakan',
                style: textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                routeName ?? '',
                style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// -----------------------------------------------------------------------------
