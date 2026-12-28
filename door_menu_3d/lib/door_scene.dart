import 'dart:math' as math;

import 'package:flutter/widgets.dart'
    show Color, EdgeInsets, Size, VoidCallback, Widget;
import 'package:flutter_scene/scene.dart';
import 'package:vector_math/vector_math.dart';

import 'matte.dart';
import 'palette.dart';
import 'practice_page.dart';
import 'refresh_motion.dart';
import 'wall_menu.dart';

/// Kapı, arkasındaki oda ve gölge yapan tek ışık.
///
/// Eksenler (flutter_scene 0.25+): +X sağ, +Y yukarı, +Z izleyiciye doğru.
/// Kapının ön yüzü z = 0 düzlemindedir ve kapalıyken ekranı tam doldurur.
class DoorScene {
  /// Sayfa [pageSize] ölçüsünde kapının ön yüzüne yerleşir.
  DoorScene({
    required Size pageSize,
    required EdgeInsets insets,
    required double pixelRatio,
    required VoidCallback onMenu,
    required Widget menu,
  }) : page = PracticePage(
         size: pageSize,
         insets: insets,
         pixelRatio: pixelRatio,
         height: _pageHeight,
         onMenu: onMenu,
       ),
       _pageWidth = _pageHeight * pageSize.aspectRatio {
    _addLight();
    _addRoom();
    _addMenu(menu, pixelRatio);
    _addDoor();
  }

  static const _pageHeight = 7.2;
  static const _doorThickness = 0.16;
  static const _fov = 30 * degrees2Radians;
  static const _maxAngle = 65 * degrees2Radians;
  static const _wallZ = -4.3;

  /// Bu uzaklıkta z = 0 düzlemi ekranın yüksekliğini tam kaplar.
  static final double _cameraDistance = _pageHeight / 2 / math.tan(_fov / 2);

  final PracticePage page;
  final double _pageWidth;
  final Scene scene = Scene();
  final Node _hinge = Node(name: 'hinge');
  late final DirectionalLight _light;

  double _openness = 0;

  /// 0 kapalı, 1 tam açık.
  double get openness => _openness;
  set openness(double value) {
    if (value == _openness) return;
    _openness = value;
    // Gölge yalnızca kapı kımıldayınca yeniden çizilir (bkz. _addLight).
    _light.invalidateShadow();
    // Menteşe sağda: eksi açı, sol kenarı odanın içine (-Z) götürür.
    _hinge.rotation = Quaternion.axisAngle(
      Vector3(0, 1, 0),
      -_maxAngle * _openness,
    );
  }

  static Vector3 _cameraPosition(double openness) => Vector3(
    -0.5 * openness,
    0.12 * openness,
    _cameraDistance + 0.3 * openness,
  );

  static Vector3 _cameraTarget(double openness) =>
      Vector3(-0.12 * openness, 0, 0);

  /// Kapının serbest kenarı ekranda nerede: 0 sol kenar, 1 sağ kenar.
  double edgeAt(double openness) {
    final angle = _maxAngle * openness;
    final eye = _cameraPosition(openness);
    final edge = Vector3(
      _pageWidth * (0.5 - math.cos(angle)),
      0,
      -_pageWidth * math.sin(angle),
    );
    final forward = (_cameraTarget(openness) - eye).normalized();
    final right = forward.cross(Vector3(0, 1, 0)).normalized();
    final toEdge = edge - eye;
    final halfWidth =
        toEdge.dot(forward) * math.tan(_fov / 2) * _pageWidth / _pageHeight;
    return 0.5 + 0.5 * toEdge.dot(right) / halfWidth;
  }

  /// [edgeAt]'in tersi: kenarı ekranda [x]'e getiren açıklık. Perspektif
  /// yüzünden kısa bir formülü yok, aralığı ikiye bölerek arar.
  double opennessForEdge(double x) {
    // Kapalı konumun ötesi biraz eksi: kapı kasaya gerçekten çarpsın.
    if (x <= 0) return math.max(x, -0.05);
    var low = 0.0;
    var high = 1.0;
    for (var i = 0; i < 20; i++) {
      final middle = (low + high) / 2;
      edgeAt(middle) < x ? low = middle : high = middle;
    }
    return high;
  }

  /// Sayfanın yenileme durumunu ve oda ışığını sahneye uygular.
  void updatePage(RefreshMotion motion, double dt) {
    // Kapı aralanınca oda aydınlanır: menü loşta kalmasın.
    final light = math.max(motion.light, math.min(1.0, _openness * 2.5));
    page.update(motion, light, dt);
    if (page.isMoving) _light.invalidateShadow();
    scene.environmentIntensity = 0.62 + 0.38 * light;
    _light.intensity = 0.2 + 0.8 * light;
  }

  PerspectiveCamera get camera => PerspectiveCamera(
    fovRadiansY: _fov,
    position: _cameraPosition(_openness),
    target: _cameraTarget(_openness),
    // Önde boş alan var. Yakın düzlemi ileri almak gölge haritasını
    // yalnızca görünen bölgeye harcatır, gölge daha keskin olur.
    fovNear: 9,
    fovFar: 40,
  );

  void _addLight() {
    // Kapalı kapıya düşen toplam ışık (dolgu + güneş) her renk kanalında tam
    // 1 olsun: sayfa o zaman düz bir Flutter ekranıyla aynı renkte görünür.
    // Kapı döndükçe güneşin payı azalır ve sayfa kararır.
    final ambient = Vector3(0.42, 0.39, 0.37);
    final travel = Vector3(-1.2, -3.2, -6);
    final facing = -travel.normalized().z;
    final sun = (Vector3.all(1) - ambient) * (math.pi / facing);

    scene.toneMapping = ToneMappingMode.linear;
    scene.environment = EnvironmentMap.constantDiffuse(ambient);
    _light = DirectionalLight(
      direction: travel,
      color: sun,
      intensity: 1,
      castsShadow: true,
      shadowCascadeCount: 1,
      shadowMaxDistance: 24,
      shadowMapResolution: 2048,
      shadowSoftness: 0.09,
      // Kapı dururken gölge haritası yeniden çizilmez.
      shadowRefreshMode: ShadowRefreshMode.onDemand,
    );
    scene.directionalLight = _light;
  }

  void _addRoom() {
    final wall = matte(Palette.wall);
    final floor = matte(Palette.floor);
    scene.add(
      Node(name: 'wall', mesh: Mesh(PlaneGeometry(width: 16, depth: 16), wall))
        // Düzlem +Y'ye bakar, izleyiciye çevir.
        ..rotation = Quaternion.axisAngle(Vector3(1, 0, 0), math.pi / 2)
        ..position = Vector3(0, 0, _wallZ),
    );
    scene.add(
      Node(name: 'floor', mesh: Mesh(PlaneGeometry(width: 16, depth: 8), floor))
        // Yalnızca gölge alır; gölge düşürürse kapının dibini karartır.
        ..shadowCastingMode = ShadowCastingMode.off
        ..position = Vector3(0, -_pageHeight / 2 - 0.05, _wallZ + 4),
    );
  }

  void _addMenu(Widget menu, double pixelRatio) {
    const height = 4.4;
    scene.add(
      Node(name: 'menu')
        ..shadowCastingMode = ShadowCastingMode.off
        ..position = Vector3(-0.72, 0.55, _wallZ + 0.01)
        ..addComponent(
          WidgetComponent(
            size: WallMenu.size,
            pixelRatio: pixelRatio,
            worldHeight: height,
            material: matte(const Color(0xFFFFFFFF)),
            child: menu,
          ),
        ),
    );
  }

  void _addDoor() {
    // Menteşe düğümü sağ kenarda durur; kapı onun çocuğu olarak sola uzanır.
    // Böylece yalnızca menteşeyi döndürmek kapıyı kenarından açar.
    _hinge.position = Vector3(_pageWidth / 2, 0, 0);
    _hinge.add(
      Node(
        name: 'door',
        mesh: Mesh(
          CuboidGeometry(Vector3(_pageWidth, _pageHeight, _doorThickness)),
          matte(Palette.page),
        ),
      )..position = Vector3(-_pageWidth / 2, 0, -_doorThickness / 2),
    );
    _hinge.add(page.node..position = Vector3(-_pageWidth / 2, 0, 0));
    scene.add(_hinge);
  }
}
