import 'package:flutter/painting.dart';

/// Sayfanın ve odanın renkleri.
abstract final class Palette {
  static const page = Color(0xFFF6EFE6);
  static const ink = Color(0xFF2A0F0D);
  static const inkSoft = Color(0xFF7A5A50);
  static const line = Color(0xFFE3D5C6);
  static const accent = Color(0xFFC8371E);
  static const amber = Color(0xFFE08A1E);
  static const brass = Color(0xFFB97A2B);
  static const blank = Color(0xFFE9D9C6);
  static const relief = Color(0xFFF3E6D6);
  static const sweep = Color(0xFFFFC46B);
  static const wall = Color(0xFFD98324);
  static const floor = Color(0xFF8A3F16);
}

/// Gabarito tek bir değişken yazı tipi dosyası; kalınlık `wght` ekseninden
/// gelir.
TextStyle gabarito(
  double size, {
  double weight = 400,
  Color color = Palette.ink,
  double height = 1.2,
}) => TextStyle(
  fontFamily: 'Gabarito',
  fontSize: size,
  height: height,
  color: color,
  decoration: TextDecoration.none,
  fontWeight: FontWeight.values[(weight ~/ 100) - 1],
  fontVariations: [FontVariation('wght', weight)],
);
