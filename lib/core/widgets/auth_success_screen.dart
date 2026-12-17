import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../app.dart';
import '../branding/brand.dart';
import '../config/app_config.dart';
import '../../features/shell/main_shell.dart';

/// Transición de éxito tras login/registro — un punto accent pulsa en
/// el centro, se expande a un halo y el wordmark de la marca aparece;
/// al terminar reemplaza todo por el gate (referencia: outro glacio).
class AuthSuccessScreen extends StatefulWidget {
  const AuthSuccessScreen({super.key});

  static Future<void> play(BuildContext context) =>
      playOn(Navigator.of(context));

  /// Versión que acepta el NavigatorState directo — el llamador puede
  /// capturarlo antes de un posible unmount (el gate reemplaza la
  /// pantalla de login en cuanto el stream de auth emite).
  static Future<void> playOn(NavigatorState nav) {
    return nav.push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 300),
        pageBuilder: (_, _, _) => const AuthSuccessScreen(),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
      ),
    );
  }

  @override
  State<AuthSuccessScreen> createState() => _AuthSuccessScreenState();
}

class _AuthSuccessScreenState extends State<AuthSuccessScreen> {

  @override
  void initState() {
    super.initState();
    HapticFeedback.mediumImpact();
    Future<void>.delayed(const Duration(milliseconds: 520), () {
      if (mounted) HapticFeedback.heavyImpact();
    });
    Future<void>.delayed(const Duration(milliseconds: 1200), _finish);
  }

  void _finish() {
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (_) =>
            AppConfig.firebaseActive ? const AuthGate() : const MainShell(),
      ),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    return Scaffold(
      backgroundColor: brand.background,
      body: SizedBox.expand(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'PUNTO 30',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.2,
                        height: 1.0,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'CLUB',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.2,
                        height: 1.0,
                        color: brand.accent,
                      ),
                    ),
                  ],
                )
                .animate()
                .scale(
                  begin: const Offset(0.82, 0.82),
                  end: const Offset(1, 1),
                  duration: 480.ms,
                  curve: Curves.easeOutBack,
                )
                .fadeIn(duration: 300.ms),
          ],
        ),
      ),
    );
  }
}
