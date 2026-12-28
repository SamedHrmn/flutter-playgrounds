import 'package:flutter/widgets.dart';

import 'palette.dart';

/// Kayıt için dokunuşları gösterir. Yalnızca
/// `--dart-define=SHOW_TOUCHES=true` ile derlenince görünür.
const showTouches = bool.fromEnvironment('SHOW_TOUCHES');

/// Parmağın değdiği yerde yarı saydam bir daire çizer; dokunuşlara karışmaz.
class TouchMarks extends StatefulWidget {
  const TouchMarks({super.key, required this.child});

  final Widget child;

  @override
  State<TouchMarks> createState() => _TouchMarksState();
}

class _TouchMarksState extends State<TouchMarks>
    with SingleTickerProviderStateMixin {
  static const _size = 52.0;

  late final _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 90),
    reverseDuration: const Duration(milliseconds: 260),
  );
  final _position = ValueNotifier(Offset.zero);

  @override
  void dispose() {
    _press.dispose();
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) {
        _position.value = event.position;
        _press.forward();
      },
      onPointerMove: (event) => _position.value = event.position,
      // Kısa dokunuşlar da görülsün: daire önce tam belirir, sonra söner.
      onPointerUp: (_) => _press.forward().whenComplete(_press.reverse),
      onPointerCancel: (_) => _press.reverse(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          IgnorePointer(
            child: RepaintBoundary(
              child: CustomPaint(painter: _MarkPainter(_press, _position)),
            ),
          ),
        ],
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.press, this.position)
    : super(repaint: Listenable.merge([press, position]));

  final Animation<double> press;
  final ValueNotifier<Offset> position;

  @override
  void paint(Canvas canvas, Size size) {
    final strength = press.value;
    if (strength == 0) return;
    final radius = _TouchMarksState._size / 2 * (1.35 - 0.35 * strength);
    canvas
      ..drawCircle(
        position.value,
        radius,
        Paint()..color = Palette.ink.withValues(alpha: 0.28 * strength),
      )
      ..drawCircle(
        position.value,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Palette.page.withValues(alpha: 0.9 * strength),
      );
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) => false;
}
