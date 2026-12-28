import 'dart:math' as math;

/// Kapının hareketi. Çizimden ve sesten habersizdir; her karede [tick] ile
/// ilerler ve açıklığı [position] ile verir: 0 kapalı, 1 tam açık.
///
/// Kapı üç şekilde kımıldar: parmağı izler, bir hedefe gider (ikon, geri
/// tuşu) ya da bırakıldığı hızla kayıp sürtünmeyle durur.
class DoorMotion {
  DoorMotion({this.onClosed});

  /// Kapı kasaya değdiğinde, çarpma hızıyla çağrılır.
  final void Function(double speed)? onClosed;

  /// Parmağın titremesini yumuşatır ama gözle görülür gecikme yaratmaz.
  static const _followRate = 38.0;
  static const _friction = 2.6;
  static const _spring = 5.0;

  /// Kapanırken hedef kasanın biraz gerisidir. Yoksa kapı yavaşlayarak
  /// kapanır ve kasaya hiç çarpmazdı.
  static const _closedGoal = -0.15;

  /// Bu kadar aralık kalan kapı kendiliğinden kapanır.
  static const _latch = 0.07;

  double _position = 0;
  double _velocity = 0;
  double? _finger;
  double? _goal;

  double get position => _position;

  /// Saniyedeki açıklık değişimi; açılırken artı, kapanırken eksi.
  double get velocity => _velocity;

  bool get isClosed => _position == 0;
  bool get isDragging => _finger != null;

  void open() => _goTo(1);
  void close() => _goTo(_closedGoal);

  void _goTo(double goal) {
    _finger = null;
    _goal = goal;
  }

  /// Parmağın istediği açıklık. Kapı bırakılana kadar onu izler.
  void drag(double target) {
    _goal = null;
    _finger = target;
  }

  /// Parmak kalktı: kapı o anki hızıyla kaymaya devam eder.
  void release() => _finger = null;

  void tick(double dt) {
    if (dt <= 0) return;
    final from = _position;
    final finger = _finger;
    final goal = _goal;

    if (finger != null) {
      _position += (finger - from) * (1 - math.exp(-_followRate * dt));
      _velocity = (_position - from) / dt;
    } else if (goal != null) {
      // Kritik sönümlü yayın kesin çözümü: kare hızından bağımsızdır ve
      // hedefi aşıp geri sallanmaz.
      final offset = from - goal;
      final k = _velocity + _spring * offset;
      final decay = math.exp(-_spring * dt);
      _position = goal + (offset + k * dt) * decay;
      _velocity = (_velocity - _spring * k * dt) * decay;
    } else {
      _position += _velocity * dt;
      _velocity *= math.exp(-_friction * dt);
      if (_velocity.abs() < 0.02) _velocity = 0;
      if (_position > 0 && _position < _latch && _velocity <= 0) close();
    }

    if (_position <= 0) {
      final speed = (from - _position) / dt;
      _stopAt(0);
      if (from > 0) onClosed?.call(speed);
    } else if (_position >= 1 || (goal == 1 && _position > 0.999)) {
      _stopAt(1);
    }
  }

  void _stopAt(double end) {
    _position = end;
    _velocity = 0;
    _goal = null;
  }
}
