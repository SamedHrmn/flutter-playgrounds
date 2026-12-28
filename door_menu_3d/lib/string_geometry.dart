import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_scene/scene.dart';

/// Yatay duran, dikeyde bükülen ince tel.
///
/// Paketin TubeGeometry sınıfı her değişiklikte eğriyi baştan ölçer; tel
/// titrerken bu her karede tekrarlanır ve pahalıdır. Burada yalnızca köşe
/// noktaları güncellenir, üçgenler hep aynı kalır.
class StringGeometry {
  StringGeometry({required this.halfLength, required this.radius}) {
    final indices = <int>[];
    for (var i = 0; i < _segments; i++) {
      for (var j = 0; j < _sides; j++) {
        final a = i * _sides + j;
        final b = i * _sides + (j + 1) % _sides;
        final c = a + _sides;
        final d = b + _sides;
        indices.addAll([a, b, c, b, d, c]);
      }
    }
    _write((_) => 0);
    mesh = MeshGeometry.fromArrays(
      positions: _positions,
      normals: _normals,
      indices: indices,
      storage: GeometryStorage.updatable,
    );
  }

  static const _segments = 96;
  static const _sides = 8;

  final double halfLength;
  final double radius;
  late final MeshGeometry mesh;

  final _positions = Float32List((_segments + 1) * _sides * 3);
  final _normals = Float32List((_segments + 1) * _sides * 3);

  /// Teli yeniden büker. [offset], telin 0-1 arası noktasının sapmasıdır.
  void bend(double Function(double u) offset) {
    _write(offset);
    mesh
      ..updatePositions(_positions)
      ..updateNormals(_normals);
  }

  void _write(double Function(double u) offset) {
    final heights = [
      for (var i = 0; i <= _segments; i++) offset(i / _segments),
    ];
    final step = 2 * halfLength / _segments;
    var at = 0;
    for (var i = 0; i <= _segments; i++) {
      final before = heights[math.max(0, i - 1)];
      final after = heights[math.min(_segments, i + 1)];
      final span = (i == 0 || i == _segments ? 1 : 2) * step;
      final slope = (after - before) / span;
      final length = math.sqrt(1 + slope * slope);
      // Kesit çemberi telin gidişine diktir.
      final upX = -slope / length;
      final upY = 1 / length;
      // Gerildikçe sayfadan uzaklaşır, gölgesi telden ayrılır.
      final z = 0.3 * heights[i].abs();
      for (var j = 0; j < _sides; j++) {
        final angle = 2 * math.pi * j / _sides;
        final up = math.cos(angle);
        final out = math.sin(angle);
        _normals[at] = up * upX;
        _normals[at + 1] = up * upY;
        _normals[at + 2] = out;
        _positions[at] = -halfLength + i * step + radius * up * upX;
        _positions[at + 1] = heights[i] + radius * up * upY;
        _positions[at + 2] = z + radius * out;
        at += 3;
      }
    }
  }
}
