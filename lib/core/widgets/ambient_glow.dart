import 'package:flutter/material.dart';

/// Sin destello ambiental — la UI mantiene fondo sólido plano.
class AmbientTopGlow extends StatelessWidget {
  const AmbientTopGlow({
    super.key,
    this.height = 320,
    this.top = -90,
    this.left = -60,
    this.right = -60,
  });

  final double height;
  final double top;
  final double left;
  final double right;

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
