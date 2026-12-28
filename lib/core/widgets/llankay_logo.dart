import 'dart:ui' as ui;

import 'package:flutter/material.dart';

part 'llankay_logo_paths.dart';

/// Emblema de Llank'ay (LL con birrete) dibujado como vector.
///
/// Las formas salen de `assets/logo/llankay_logo.svg`, la vectorización del
/// logotipo del proyecto integrador: se ve nítido a cualquier tamaño y la app
/// no necesita imágenes. El birrete lleva un contorno del color del fondo para
/// que se distinga de la caja incluso en tamaños pequeños.
class LlankayLogo extends StatelessWidget {
  const LlankayLogo({super.key, this.size = 48, this.background});
  final double size;

  /// Color del contorno del birrete; por defecto, el fondo de la pantalla.
  final Color? background;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logo de Llank’ay',
    image: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: _LogoPainter(
        background ?? Theme.of(context).scaffoldBackgroundColor,
      ),
    ),
  );
}

class _LogoPainter extends CustomPainter {
  const _LogoPainter(this.halo);
  final Color halo;

  static final _box = _boxPath(), _letters = _lettersPath(), _cap = _capPath();

  static Paint _gradient((Offset, Offset, Color, Color) g) =>
      Paint()..shader = ui.Gradient.linear(g.$1, g.$2, [g.$3, g.$4]);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / 660, size.height / 660)
      ..drawPath(_box, _gradient(_boxGradient))
      ..drawPath(_letters, Paint()..color = const Color(0xFFFFFFFF))
      ..drawPath(
        _cap,
        Paint()
          ..color = halo
          ..style = PaintingStyle.stroke
          ..strokeWidth = _halo
          ..strokeJoin = StrokeJoin.round,
      )
      ..drawPath(_cap, _gradient(_capGradient))
      ..restore();
  }

  @override
  bool shouldRepaint(_LogoPainter oldDelegate) => oldDelegate.halo != halo;
}
