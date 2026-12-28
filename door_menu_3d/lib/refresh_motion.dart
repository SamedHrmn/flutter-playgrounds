import 'dart:math' as math;

/// Listeyi aşağı çekip yenilemenin ve yüklemenin zamanlaması. [DoorMotion]
/// gibi çizimden ve sesten habersizdir.
///
/// Sıra: tel parmakla gerilir, bırakılınca titreşir, liste yüklenir, kartlar
/// birer birer dönüp içeriği gösterir. Uzunluklar sahne birimidir.
class RefreshMotion {
  RefreshMotion({required this.cardCount, this.onPluck})
    : _flips = List.filled(cardCount, 0);

  final int cardCount;

  /// Tel bırakıldığında, 0-1 arası gerginlikle çağrılır.
  final void Function(double power)? onPluck;

  static const loadSeconds = 2.4;

  /// Telin çalınması için gereken en az çekiş.
  static const _threshold = 0.45;
  static const _maxPull = 1.45;
  static const _vibration = 46.0;
  static const _flipSeconds = 0.7;
  static const _flipDelay = 0.13;

  double _time = 0;
  double _loadEnd = double.negativeInfinity;
  double _pluckedAt = 0;
  double _amplitude = 0;
  double _pull = 0;
  double? _finger;
  double _pluckPoint = 0.5;
  double _listOffset = 0;
  double _light = 1;
  final List<double> _flips;

  bool get isLoading => _time < _loadEnd;

  /// Oda ışığı: 0 yükleme sırasında loş, 1 normal.
  double get light => _light;

  /// Listenin aşağı kayması.
  double get listOffset => _listOffset;

  /// Kart dönüşü: 0 boş arka yüz, 1 içerik.
  double flip(int card) {
    final t = _flips[card];
    return t * t * (3 - 2 * t);
  }

  /// Tel düz ve hareketsizse yeniden çizmeye gerek yoktur.
  bool get isStringStill => _pull < 0.001 && _amplitude < 0.002;

  void load() {
    _loadEnd = _time + loadSeconds;
  }

  /// Parmak [distance] kadar aşağıda, telin [at] noktasında (0-1).
  void pull(double distance, double at) {
    if (isLoading) return;
    final d = distance.clamp(0.0, 4.0);
    // Gerildikçe sertleşir: parmak ilerledikçe tel daha az gelir.
    _finger = math.min(_maxPull, 0.62 * d / (1 + 0.18 * d));
    _pluckPoint = at.clamp(0.15, 0.85);
  }

  void release() {
    if (_finger == null) return;
    _finger = null;
    if (_pull < _threshold) return;
    _amplitude = _pull * 0.42;
    _pluckedAt = _time;
    onPluck?.call(_pull / _maxPull);
    load();
  }

  /// Telin [u] noktasındaki (0 sol uç, 1 sağ uç) dikey sapması.
  double stringAt(double u) {
    final triangle = u < _pluckPoint
        ? u / _pluckPoint
        : (1 - u) / (1 - _pluckPoint);
    // Tel ucundan tutulup bırakıldığı için titreşim aşağıdan başlar.
    final phase = (_time - _pluckedAt) * _vibration;
    final wave =
        math.sin(math.pi * u) * math.cos(phase) +
        0.35 * math.sin(2 * math.pi * u) * math.cos(2 * phase) +
        0.16 * math.sin(3 * math.pi * u) * math.cos(3 * phase);
    return -_pull * triangle - _amplitude * wave;
  }

  void tick(double dt) {
    if (dt <= 0) return;
    _time += dt;
    double approach(double from, double to, double rate) =>
        from + (to - from) * (1 - math.exp(-rate * dt));

    _pull = approach(_pull, _finger ?? 0, 38);
    _amplitude *= math.exp(-(isLoading ? 2.1 : 5) * dt);
    if (_amplitude < 0.002) _amplitude = 0;
    _listOffset = approach(_listOffset, _pull, _pull > _listOffset ? 30 : 7);
    _light = approach(_light, isLoading ? 0 : 1, isLoading ? 6 : 3.5);

    for (var i = 0; i < cardCount; i++) {
      _flips[i] = isLoading
          ? math.max(0, _flips[i] - 3.2 * dt)
          : math.max(
              _flips[i],
              ((_time - _loadEnd - i * _flipDelay) / _flipSeconds).clamp(
                0.0,
                1.0,
              ),
            );
    }
  }
}
