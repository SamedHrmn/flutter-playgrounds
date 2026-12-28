import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Kapının ve gitar telinin sesleri. Kaynakları ve lisansları:
/// assets/sounds/KAYNAKLAR.md
class Sounds {
  /// Ses aygıtını yeniden açmak yaklaşık 80 ms sürüyor. Kapı kısa süre
  /// durduğunda açık kalsın diye bu kadar saniye sessiz bir ses çalar.
  static const _idleSeconds = 5.0;

  /// Kapı bu kadar açıldıkça ya da kapandıkça bir kez gıcırdar.
  static const _creakStep = 0.24;

  /// Hızlı kapıda gıcırtılar üst üste binmesin diye en kısa ara, saniye.
  static const _creakGap = 0.17;

  /// Aynı kayıt art arda çalınca makine gibi duyulmasın diye küçük hız farkı.
  static const _creakPitches = [1.0, 0.94, 1.05, 0.97];

  final _engine = SoLoud.instance;
  List<AudioSource> _creaks = const [];
  AudioSource? _latch;
  AudioSource? _thud;
  AudioSource? _pluck;
  SoundHandle? _silence;
  bool _awake = false;
  double _idle = 0;

  double _position = 0;
  double _travel = _creakStep * 0.6;
  double _sinceCreak = _creakGap;
  int _creakCount = 0;

  Future<void> load() async {
    try {
      // Küçük tampon: ses parmağın arkasından gelmesin.
      await _engine.init(bufferSize: 512);
      Future<AudioSource> asset(String name) =>
          _engine.loadAsset('assets/sounds/$name.wav');
      _thud = await asset('door_close');
      _pluck = await asset('string_pluck');
      _creaks = [await asset('door_creak_1'), await asset('door_creak_2')];
      final latch = _latch = await asset('door_latch');
      _silence = _engine.play(latch, volume: 0, looping: true);
      _awake = true;
    } on Exception catch (error) {
      // Ses açılamazsa uygulama sessiz çalışır.
      debugPrint('Sesler yüklenemedi: $error');
    }
  }

  /// Her karede kapının açıklığıyla çağrılır. Gıcırtı zamana değil yola
  /// bağlıdır: hızlı kapı sık, yavaş kapı seyrek gıcırdar, duran kapı susar.
  void update(double position, double dt) {
    final from = _position;
    _position = position;
    final latch = _latch;
    if (latch == null || dt <= 0) return;

    final moved = (position - from).abs();
    _keepAwake(moved > 0, dt);
    if (from == 0 && position > 0) _engine.play(latch, volume: 0.25);

    _travel += moved;
    _sinceCreak += dt;
    if (_travel < _creakStep || _sinceCreak < _creakGap) return;
    _travel = 0;
    _sinceCreak = 0;
    final creak = _engine.play(
      _creaks[_creakCount % _creaks.length],
      volume: 0.5 * (0.55 + 0.4 * moved / dt).clamp(0.0, 1.0),
    );
    _engine.setRelativePlaySpeed(
      creak,
      _creakPitches[_creakCount % _creakPitches.length],
    );
    _creakCount++;
  }

  void _keepAwake(bool moving, double dt) {
    final silence = _silence;
    if (silence == null) return;
    _idle = moving ? 0 : _idle + dt;
    final awake = _idle < _idleSeconds;
    if (awake == _awake) return;
    _engine.setPause(silence, !awake);
    _awake = awake;
  }

  void thud(double speed) {
    final thud = _thud;
    if (thud == null) return;
    _engine.play(thud, volume: (0.5 + speed * 0.3).clamp(0.5, 0.8));
  }

  /// [power] 0-1 arası gerginliktir.
  void pluck(double power) {
    final pluck = _pluck;
    if (pluck == null) return;
    _engine.play(pluck, volume: 0.45 + 0.45 * power);
  }

  void dispose() => _engine.deinit();
}
