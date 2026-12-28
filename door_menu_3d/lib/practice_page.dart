import 'dart:math' as math;

import 'package:flutter/widgets.dart'
    show Color, EdgeInsets, Offset, Rect, Size, Widget;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'matte.dart';
import 'palette.dart';
import 'practice_screen.dart';
import 'refresh_motion.dart';
import 'string_geometry.dart';

/// Kapının ön yüzündeki sayfa: düz başlık, gitar teli ve dönebilen kartlar.
///
/// Her parça ayrı bir Flutter widget'ıdır ve sıradan ekrandaki yerine
/// konur. Dururken hepsi aynı düzlemdedir, bu yüzden sayfa düz görünür.
/// Düğümün orijini sayfanın ortasıdır; +Z izleyiciye bakar.
class PracticePage {
  PracticePage({
    required Size size,
    required EdgeInsets insets,
    required this._pixelRatio,
    required double height,
    required void Function() onMenu,
  }) : _size = size,
       _unit = height / size.height {
    // Tam piksele oturmayan parçanın kenarında ince bir çizgi belirir.
    double snap(double value) =>
        (value * _pixelRatio).floorToDouble() / _pixelRatio;
    final stringTop = snap(insets.top + PracticeHeader.height + 8);
    final metronomeTop = snap(size.height - insets.bottom - Metronome.height);
    final listTop = snap(stringTop + 14);
    final rowHeight = snap((metronomeTop - 10 - listTop) / songs.length);
    final gap = snap(4);
    final margin = snap(12);

    _place(
      node,
      _Layer.front,
      Offset.zero & size,
      PracticeHeader(onMenu: onMenu),
    );
    for (final index in Iterable<int>.generate(songs.length)) {
      final rect = Rect.fromLTWH(
        margin,
        listTop + index * rowHeight + gap,
        size.width - 2 * margin,
        rowHeight - 2 * gap,
      );
      _addCard(index, rect);
    }
    _place(
      _list,
      _Layer.raised,
      Rect.fromLTRB(0, metronomeTop, size.width, size.height),
      const Metronome(),
    );
    node.add(_list);
    _addString(stringTop);
    _addSweep();
  }

  final Node node = Node(name: 'page');
  final Node _list = Node(name: 'list');
  final List<Node> _cards = [];
  final Size _size;
  final double _pixelRatio;

  /// Bir mantıksal pikselin sahnedeki uzunluğu.
  final double _unit;

  late final StringGeometry _string;
  final Node _stringNode = Node(name: 'string');
  final List<WidgetComponent> _surfaces = [];
  late final double _stringY;
  late final double _stringHalf;
  final Node _sweepNode = Node(name: 'sweep');
  late final SpotLight _sweep;
  double _sweepTime = 0;
  bool _stringWasStill = false;
  bool _wasMoving = true;

  static const _cardThickness = 0.1;

  /// Son [update] çağrısında bir şey kımıldadı mı; gölge o zaman yenilenir.
  bool get isMoving => _wasMoving;

  /// Bütün parçaların görüntüsü çizildi mi; ondan önce sayfa boş görünür.
  bool get isReady =>
      _surfaces.every((surface) => surface.controller.texture != null);

  /// Ekrandaki [x] pikselinin tel üzerindeki yeri, 0-1.
  double stringPoint(double x) =>
      ((x - _size.width / 2) * _unit / _stringHalf + 1) / 2;

  /// Ekrandaki pikseli sahne uzunluğuna çevirir.
  double toScene(double pixels) => pixels * _unit;

  Vector3 _center(Rect rect, double z) => Vector3(
    (rect.center.dx - _size.width / 2) * _unit,
    (_size.height / 2 - rect.center.dy) * _unit,
    z,
  );

  Node _place(Node parent, double z, Rect rect, Widget child) {
    // Görüntünün boyutu yukarı yuvarlanır. Yuvarlama hatası kenara boş bir
    // piksel sırası eklemesin diye pikselin yüzde biri kadar küçük tutulur.
    final trim = 0.01 / _pixelRatio;
    final surface = WidgetComponent(
      size: Size(rect.width - trim, rect.height - trim),
      pixelRatio: _pixelRatio,
      worldHeight: rect.height * _unit,
      material: matte(const Color(0xFFFFFFFF)),
      child: child,
    );
    _surfaces.add(surface);
    final node = Node()
      ..shadowCastingMode = ShadowCastingMode.off
      ..position = _center(rect, z)
      ..addComponent(surface);
    parent.add(node);
    return node;
  }

  /// Ön yüzü kabartmalı boş kalıp, arka yüzü içerik olan ince bir levha.
  void _addCard(int index, Rect rect) {
    final width = rect.width * _unit;
    final height = rect.height * _unit;
    final body = matte(Palette.blank);
    final relief = matte(Palette.relief);
    Node box(double w, double h, double d, double x, double y, double z) =>
        Node(
          mesh: Mesh(
            RoundedBoxGeometry(
              Vector3(w, h, d),
              radius: math.min(0.045, d / 2),
            ),
            relief,
          ),
        )..position = Vector3(x, y, z);

    final card = Node(
      name: 'card$index',
      mesh: Mesh(
        RoundedBoxGeometry(
          Vector3(width, height, _cardThickness),
          radius: 0.045,
        ),
        body,
      ),
    )..position = _center(rect, 0);

    // Kabartmalar içerikteki plağın, başlığın ve alt yazının yerindedir.
    const surface = _cardThickness / 2;
    final left = -width / 2;
    card
      ..add(
        Node(
            mesh: Mesh(
              CylinderGeometry(
                bottomRadius: 30 * _unit,
                topRadius: 27 * _unit,
                height: 0.1,
                radialSegments: 48,
              ),
              relief,
            ),
          )
          ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2)
          ..position = Vector3(left + 41 * _unit, 0, surface),
      )
      ..add(box(130 * _unit, 20 * _unit, 0.1, left + 151 * _unit, 0.1, surface))
      ..add(
        box(92 * _unit, 13 * _unit, 0.08, left + 132 * _unit, -0.12, surface),
      );

    _place(card, 0, rect, SongRow(song: songs[index], index: index))
      ..position = Vector3(0, 0, -surface - 0.002)
      // Kart ters döndüğünde içerik düz okunsun.
      ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi);
    _cards.add(card);
    _list.add(card);
  }

  void _addString(double top) {
    _stringY = (_size.height / 2 - top) * _unit;
    _stringHalf = (_size.width / 2 - 24) * _unit;
    _string = StringGeometry(halfLength: _stringHalf, radius: 0.016);
    final brass = matte(Palette.brass);
    node.add(
      _stringNode
        ..mesh = Mesh(_string.mesh, brass)
        ..position = Vector3(0, _stringY, 0.03),
    );
    // Telin iki ucundaki pimler.
    for (final side in [-1.0, 1.0]) {
      node.add(
        Node(
            mesh: Mesh(
              CylinderGeometry(
                bottomRadius: 0.05,
                topRadius: 0.042,
                height: 0.1,
              ),
              brass,
            ),
          )
          ..shadowCastingMode = ShadowCastingMode.off
          ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2)
          ..position = Vector3(side * _stringHalf, _stringY, 0.03),
      );
    }
  }

  /// Yükleme sırasında kartların üstünden geçen ışık.
  void _addSweep() {
    _sweep = SpotLight(
      intensity: 0,
      range: 16,
      falloffExponent: 1,
      innerConeAngle: 0.08,
      outerConeAngle: 0.52,
      shadowNear: 0.5,
      shadowNormalBias: 0.02,
      shadowSoftness: 2,
    )..setColor(Palette.sweep.toRgba());
    _sweepNode.addComponent(SpotLightComponent(_sweep));
    node.add(_sweepNode);
  }

  /// [light] 1 iken oda aydınlıktır ve gezen ışık sönüktür.
  void update(RefreshMotion motion, double light, double dt) {
    final stringStill = motion.isStringStill;
    var moving = !stringStill || motion.listOffset > 0.001;
    if (!stringStill || !_stringWasStill) {
      _string.bend(stringStill ? (_) => 0 : motion.stringAt);
      // Düz dururken sıradan bir ayırma çizgisi gibi görünsün.
      _stringNode.shadowCastingMode = stringStill
          ? ShadowCastingMode.off
          : ShadowCastingMode.on;
      moving = true;
    }
    _stringWasStill = stringStill;

    _list.position = Vector3(0, -motion.listOffset, 0);
    for (final (index, card) in _cards.indexed) {
      final flip = motion.flip(index);
      moving |= flip < 1;
      card.rotation = Quaternion.axisAngle(Vector3(1, 0, 0), -math.pi * flip);
      // Boşken sayfanın üstünde durur. İçerik görünürken levha kapının içine
      // gömülür ve yalnızca yüzü kalır; dönerken öne çıkar.
      const half = _cardThickness / 2;
      final rest = half + flip * (_Layer.raised - 0.002 - 2 * half);
      final at = card.position;
      card.position = Vector3(
        at.x,
        at.y,
        rest + 0.75 * math.sin(math.pi * flip),
      );
    }
    _wasMoving = moving;

    final strength = 1 - light;
    _sweep.intensity = strength < 0.02 ? 0 : 11 * strength;
    // Işık sönükken ikinci gölge haritası da çizilmez.
    _sweep.castsShadow = _sweep.intensity > 0;
    if (!_sweep.castsShadow) {
      _sweepTime = 0;
      return;
    }
    _sweepTime += dt;
    final x = -3.6 + 7.2 * ((_sweepTime * 0.75) % 1);
    final from = Vector3(x - 1.2, 1.4, 2.7);
    _sweepNode.position = from;
    _sweep.direction = Vector3(x + 0.6, -0.5, 0) - from;
  }
}

/// Sayfadaki düzlemlerin yükseklikleri. Aralarında az mesafe var, yoksa üst
/// üste binen yüzeyler titreşir.
abstract final class _Layer {
  static const front = 0.004;
  static const raised = 0.008;
}
