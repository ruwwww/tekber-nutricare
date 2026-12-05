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
// -----------------------------------------------------------------------------
// Dibuat oleh Fauzan Azura NRP 5026241161
import 'features/splash/pages/splash_page.dart';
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
      // Dibuat oleh M Erfan Zidni NRP 5026241177
      // Aplikasi mulai dari Login Akun (sampai Splash/Onboarding selesai).
      // Dibuat oleh Fauzan Azura NRP 5026241161
      // Splash tampil dulu, lalu pindah ke Login Akun.
      home: SplashPage(nextPage: (context) => const LoginScreen()),
      // -----------------------------------------------------------------------
      routes: {
        // Sementara langsung ke AppShell. Fabian: ganti dengan BiodataScreen.
        AppRoutes.biodata: (_) => const AppShell(),
      },
      onUnknownRoute: AppRoutes.onUnknownRoute,
      // -----------------------------------------------------------------------
    );
  }
}
