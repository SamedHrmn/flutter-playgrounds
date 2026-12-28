import 'dart:ui' show FramePhase, FrameTiming;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_scene/scene.dart';

import 'door_motion.dart';
import 'door_scene.dart';
import 'practice_screen.dart';
import 'refresh_motion.dart';
import 'sounds.dart';
import 'wall_menu.dart';

/// Dokunuşları kapının hareketine, hareketi de sahneye ve sese bağlar.
class DoorView extends StatefulWidget {
  const DoorView({super.key});

  @override
  State<DoorView> createState() => _DoorViewState();
}

class _DoorViewState extends State<DoorView> {
  DoorScene? _door;
  final _sound = Sounds();
  late final _motion = DoorMotion(
    onClosed: (speed) {
      _sound.thud(speed);
      HapticFeedback.lightImpact();
    },
  );
  late final _refresh = RefreshMotion(
    cardCount: songs.length,
    onPluck: (power) {
      _sound.pluck(power);
      HapticFeedback.mediumImpact();
    },
  );
  bool _ready = false;

  /// Sahnedeki sayfa ekranda mı; o ana kadar üstünde düz hali durur.
  bool _pageShown = false;

  /// Sürükleme başladığında kapının kenarı ile parmak arasındaki mesafe.
  /// Korunur, böylece kapı tutulduğu anda parmağa sıçramaz.
  double _grabOffset = 0;
  double _pullStart = 0;
  final List<FrameTiming> _timings = [];

  @override
  void initState() {
    super.initState();
    if (!kReleaseMode) {
      SchedulerBinding.instance.addTimingsCallback(_logTimings);
    }
    _sound.load();
    // Geometri ve malzemeler, motorun gölgelendiricileri yüklenmeden kurulamaz.
    Scene.initializeStaticResources().then((_) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  void dispose() {
    SchedulerBinding.instance.removeTimingsCallback(_logTimings);
    _sound.dispose();
    super.dispose();
  }

  void _logTimings(List<FrameTiming> timings) {
    _timings.addAll(timings);
    if (_timings.length < 180) return;
    double ms(Duration d) => d.inMicroseconds / 1000;
    String stats(Iterable<double> values) {
      final sorted = values.toList()..sort();
      final p90 = sorted[(sorted.length * 0.9).floor()];
      return 'ort ${(sorted.reduce((a, b) => a + b) / sorted.length).toStringAsFixed(1)} '
          'p90 ${p90.toStringAsFixed(1)} max ${sorted.last.toStringAsFixed(1)}';
    }

    final span =
        _timings.last.timestampInMicroseconds(FramePhase.vsyncStart) -
        _timings.first.timestampInMicroseconds(FramePhase.vsyncStart);
    debugPrint(
      'KARE fps ${((_timings.length - 1) * 1e6 / span).toStringAsFixed(1)} | '
      'UI ms ${stats(_timings.map((t) => ms(t.buildDuration)))} | '
      'raster ms ${stats(_timings.map((t) => ms(t.rasterDuration)))}',
    );
    _timings.clear();
  }

  void _tick(DoorScene door, double dt) {
    _motion.tick(dt);
    if (_pageShown) {
      _refresh.tick(dt);
    } else if (door.page.isReady) {
      _refresh.load();
      setState(() => _pageShown = true);
    }
    door
      ..openness = _motion.position
      ..updatePage(_refresh, dt);
    _sound.update(_motion.position, dt);
  }

  /// Kapı kapalıyken yalnızca ekranın sol kenarından tutulur, açıkken her
  /// yerden.
  bool _canGrab(double x) => !_motion.isClosed || x < 0.2;

  void _tapUp(DoorScene door, double x) {
    // Açık kapıya dokunmak onu kapatır; duvara dokunuşlar menüye gider.
    if (!_motion.isClosed && x > door.edgeAt(_motion.position)) _motion.close();
  }

  void _openFromIcon() {
    // Kapı aralıkken ikona dokunmak kapıya dokunmaktır, bkz. [_tapUp].
    if (_motion.isClosed) _motion.open();
  }

  @override
  Widget build(BuildContext context) {
    final flatPage = PracticeHeader(onMenu: _openFromIcon);
    if (!_ready) return flatPage;
    return LayoutBuilder(
      builder: (context, constraints) {
        final door = _door ??= DoorScene(
          onMenu: _openFromIcon,
          insets: MediaQuery.paddingOf(context),
          menu: WallMenu(onSelect: _motion.close),
          pageSize: constraints.biggest,
          pixelRatio: MediaQuery.devicePixelRatioOf(context),
        );
        final width = constraints.maxWidth;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (_, _) {
            // Geri tuşu önce açık menüyü kapatır.
            _motion.isClosed ? SystemNavigator.pop() : _motion.close();
          },
          child: RawGestureDetector(
            gestures: {
              _DoorDragRecognizer:
                  GestureRecognizerFactoryWithHandlers<_DoorDragRecognizer>(
                    _DoorDragRecognizer.new,
                    (recognizer) => recognizer
                      ..canGrab = ((position) => _canGrab(position.dx / width))
                      ..dragStartBehavior = DragStartBehavior.down
                      ..onStart = (details) {
                        _grabOffset =
                            door.edgeAt(_motion.position) -
                            details.localPosition.dx / width;
                      }
                      ..onUpdate = (details) {
                        final edge =
                            details.localPosition.dx / width + _grabOffset;
                        _motion.drag(door.opennessForEdge(edge));
                      }
                      ..onEnd = ((_) => _motion.release())
                      ..onCancel = _motion.release,
                  ),
              _PullRecognizer:
                  GestureRecognizerFactoryWithHandlers<_PullRecognizer>(
                    _PullRecognizer.new,
                    (recognizer) => recognizer
                      ..canPull = (() => _motion.isClosed)
                      ..dragStartBehavior = DragStartBehavior.down
                      ..onStart = (details) {
                        _pullStart = details.localPosition.dy;
                      }
                      ..onUpdate = (details) {
                        final at = details.localPosition;
                        _refresh.pull(
                          door.page.toScene(at.dy - _pullStart),
                          door.page.stringPoint(at.dx),
                        );
                      }
                      ..onEnd = ((_) => _refresh.release())
                      ..onCancel = _refresh.release,
                  ),
              TapGestureRecognizer:
                  GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
                    TapGestureRecognizer.new,
                    (recognizer) =>
                        recognizer.onTapUp = (details) =>
                            _tapUp(door, details.localPosition.dx / width),
                  ),
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                SceneView(
                  door.scene,
                  onTick: (_, dt) => _tick(door, dt),
                  cameraBuilder: (_) => door.camera,
                ),
                if (!_pageShown) flatPage,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Yalnızca kapının tutulabileceği yerde başlayan yatay sürükleme.
class _DoorDragRecognizer extends HorizontalDragGestureRecognizer {
  late bool Function(Offset position) canGrab;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      canGrab(event.localPosition) && super.isPointerAllowed(event);
}

/// Listeyi aşağı çekme; yalnızca kapı kapalıyken.
class _PullRecognizer extends VerticalDragGestureRecognizer {
  late bool Function() canPull;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      canPull() && super.isPointerAllowed(event);
}
