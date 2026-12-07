import 'package:flutter/material.dart';

import 'app_shell.dart';
import 'core/supabase_config.dart';
import 'core/theme.dart';

// Dibuat oleh M Erfan Zidni NRP 5026241177
import 'package:provider/provider.dart';

import 'core/app_config.dart';
import 'core/app_routes.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/services/auth_service.dart';
import 'features/auth/services/in_memory_auth_service.dart';
import 'features/consultation/pages/expert_home_page.dart';
import 'features/consultation/pages/expert_notifikasi_page.dart';
import 'features/consultation/pages/expert_portal_page.dart';
import 'features/consultation/pages/expert_schedule_page.dart';

// -----------------------------------------------------------------------------
// Dibuat oleh Fauzan Azura NRP 5026241161
import 'features/splash/pages/splash_page.dart';
// -----------------------------------------------------------------------------
// Dibuat oleh Azizah Alhasna NRP 5026241186
import 'features/notifikasi/pages/notifikasi_page.dart';
import 'features/tracking/pages/calorie_scan_page.dart';
// -----------------------------------------------------------------------------
// Dibuat oleh Fabian NRP <5026241087>
import 'features/profile/pages/biodata_page.dart';
import 'features/profile/pages/profile_page.dart';
// -----------------------------------------------------------------------------

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initSupabase();
  // Dibuat oleh M Erfan Zidni NRP 5026241177
  // Sumber auth mengikuti DATA_SOURCE, sama seperti repository fitur lain.
  runApp(
    ChangeNotifierProvider(
      create: (_) => AuthProvider(
        AppConfig.useSupabase ? AuthService() : InMemoryAuthService(),
      ),
      child: const NutriCareApp(),
    ),
  );
  // ---------------------------------------------------------------------------
}

class NutriCareApp extends StatelessWidget {
  const NutriCareApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NutriCare',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      navigatorObservers: [appRouteObserver],
      // Dibuat oleh M Erfan Zidni NRP 5026241177
      // Aplikasi mulai dari Login Akun (sampai Splash/Onboarding selesai).
      // Splash tetap menjadi alur normal; preview ahli gizi hanya untuk data lokal.
      home: const bool.fromEnvironment('EXPERT_PREVIEW') && !AppConfig.useSupabase
          ? const ExpertPortal()
          : SplashPage(nextPage: (context) => const LoginScreen()),
      routes: {
        // Dibuat oleh Fabian NRP <5026241087>
        // Biodata (09) tampil setelah pilih peran; setelah tersimpan masuk
        // ke AppShell. Pengguna dengan biodata lengkap langsung ke AppShell.
        AppRoutes.biodata: (_) => BiodataPage(
          onSelesai: (context) => Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(builder: (_) => const AppShell()),
          ),
        ),
        // Profile Page (22), dibuka dari avatar di header.
        AppRoutes.profil: (_) => const ProfilePage(),
        // -------------------------------------------------------------------
        AppRoutes.loginAhliGizi: (_) => const LoginScreen(expert: true),
        '/ahli-gizi/pasien': (_) => const ExpertPortal(),
        // Dibuat oleh Muhammad Fairuz Ahnaf (NRP 5026241169)
        '/ahli-gizi/home': (_) => const ExpertHomePage(),
        '/ahli-gizi/jadwal': (_) => const ExpertSchedulePage(),
        '/ahli-gizi/notifikasi': (_) => const ExpertNotifikasiPage(),
        // Dibuat oleh Azizah Alhasna NRP 5026241186
        AppRoutes.notifikasi: (_) => const NotifikasiPage(),
        AppRoutes.calorieScan: (_) => const CalorieScanPage(),
      },
      onUnknownRoute: AppRoutes.onUnknownRoute,
      // -----------------------------------------------------------------------
    );
  }
}