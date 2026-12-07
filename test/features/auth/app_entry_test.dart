// Dibuat oleh M Erfan Zidni NRP 5026241177
//
// Tes sambungan auth ke aplikasi tim: Login -> Pilih Peran -> AppShell,
// dan auth versi demo (mode memory).
import 'package:nutricare/core/widgets/bottom_nav.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutricare/app_shell.dart';
import 'package:nutricare/features/auth/providers/auth_provider.dart';
import 'package:nutricare/features/auth/screens/login_screen.dart';
import 'package:nutricare/features/auth/services/auth_service.dart';
import 'package:nutricare/features/auth/services/in_memory_auth_service.dart';
// Dibuat oleh Fabian NRP <5026241087>
import 'package:nutricare/features/profile/data/in_memory_profil_repository.dart';
import 'package:nutricare/features/profile/pages/biodata_page.dart';
// -----------------------------------------------------------------------------
import 'package:nutricare/main.dart';
import 'package:provider/provider.dart';

import 'auth_test_helpers.dart';

void main() {
  testWidgets('aplikasi mulai di Login lalu masuk ke AppShell', (tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    // Dibuat oleh Fabian NRP <5026241087>
    resetProfilMemoryBersama();

    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(InMemoryAuthService()),
        child: const NutriCareApp(),
      ),
    );
    // Dibuat oleh Fauzan Azura NRP 5026241161
    // Splash (Fauzan) tampil dulu sebelum Login.
    await tester.pump(const Duration(milliseconds: 1200)); // animasi logo
    await tester.pump(const Duration(milliseconds: 1000)); // jeda splash
    await tester.pumpAndSettle();
    // -------------------------------------------------------------------------
    expect(find.text('Selamat datang kembali'), findsOneWidget);

    // Akun demo Supabase lokal juga harus lolos validasi form.
    await tester.enterText(find.byType(TextFormField).at(0), 'raka@demo.local');
    await tester.enterText(find.byType(TextFormField).at(1), 'demo-nutricare-123');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Masuk'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Masuk sebagai mahasiswa'));

    // Dibuat oleh Fabian NRP <5026241087>
    // Setelah pilih peran, mahasiswa mengisi Biodata dulu sebelum AppShell.
    expect(find.byType(BiodataPage), findsOneWidget);
    final cek = find.byKey(const ValueKey('cek-persetujuan'));
    await tester.scrollUntilVisible(
      cek,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndSettle(tester, cek);
    final simpan = find.byKey(const ValueKey('tombol-simpan'));
    await tester.scrollUntilVisible(
      simpan,
      400,
      scrollable: find.byType(Scrollable).first,
    );
    await tapAndSettle(tester, simpan);
    // -------------------------------------------------------------------------

    expect(find.byType(AppShell), findsOneWidget);
    expect(find.byType(NutriBottomNav), findsOneWidget);
    // Layar auth sudah dibuang dari tumpukan.
    expect(find.byType(LoginScreen, skipOffstage: false), findsNothing);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator).first);
    expect(navigator.canPop(), isFalse);
  });

  test('auth demo: daftar, kata sandi salah, dan reset dengan OTP demo', () async {
    final auth = InMemoryAuthService();
    const email = 'raka.21@student.its.ac.id';
    Future<void> register() => auth.signUp(
          namaLengkap: 'Raka',
          email: email,
          nrp: '5026241001',
          password: 'Nutri2025',
        );

    await register();
    await expectLater(register(), throwsA(isA<AuthFailure>()));
    await expectLater(
      auth.signIn(email: email, password: 'salah123'),
      throwsA(isA<AuthFailure>()),
    );
    await expectLater(
      auth.verifyResetCode(email: email, code: '000000'),
      throwsA(isA<AuthFailure>()),
    );

    await auth.verifyResetCode(email: email, code: InMemoryAuthService.demoOtp);
    await auth.updatePassword('Baru12345');
    await auth.signIn(email: email, password: 'Baru12345');
  });
}
// -----------------------------------------------------------------------------
