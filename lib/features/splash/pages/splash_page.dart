// Dibuat oleh Fauzan Azura NRP 5026241161
import 'package:flutter/material.dart';

import '../../../core/design_tokens.dart';

// Splash screen "Intermezzo" (Figma node 558:4647 -> 558:4649):
// logo NutriCare naik dari bawah layar ke tengah, lalu pindah ke halaman berikutnya.
class SplashPage extends StatefulWidget {
  // Halaman tujuan setelah splash. Ganti ke halaman Login kalau sudah ada.
  final WidgetBuilder nextPage;
  final Duration tahan;

  const SplashPage({
    super.key,
    required this.nextPage,
    this.tahan = const Duration(milliseconds: 900),
  });

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  // Posisi awal di Figma: logo di bawah layar (top 765 dari 844).
  late final Animation<Offset> geser = Tween(
    begin: const Offset(0, 1.6),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: controller, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    controller.forward().then((_) async {
      await Future.delayed(widget.tahan);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 400),
          pageBuilder: (context, _, _) => widget.nextPage(context),
          transitionsBuilder: (context, animation, _, child) =>
              FadeTransition(opacity: animation, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: NutriCareColors.appBg,
      body: ClipRect(
        // Di Figma logo sedikit di atas tengah layar (top 204 dari 844).
        child: Align(
          alignment: const Alignment(0, -0.1),
          child: SlideTransition(
            position: geser,
            child: Image.asset(
              'assets/images/splash/splash_logo.png',
              width: 337,
              height: 346,
              fit: BoxFit.cover,
              semanticLabel: 'NutriCare',
            ),
          ),
        ),
      ),
    );
  }
}
