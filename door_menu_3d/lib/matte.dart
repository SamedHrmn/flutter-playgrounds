import 'dart:ui' show Color;

import 'package:flutter_scene/scene.dart';

/// Sahnenin tek malzeme türü: parlamasız, düz renk. Parlama düz yüzeylerde
/// hafif renk bantları oluşturuyordu.
PhysicallyBasedMaterial matte(Color color) => PhysicallyBasedMaterial()
  ..setBaseColor(color.toRgba())
  ..metallicFactor = 0
  ..roughnessFactor = 1
  ..specular = 0;
