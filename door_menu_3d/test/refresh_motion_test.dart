import 'package:door_menu_3d/refresh_motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<double> plucks;
  late RefreshMotion motion;

  setUp(() {
    plucks = [];
    motion = RefreshMotion(cardCount: 4, onPluck: plucks.add);
  });

  void run(double seconds) {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      motion.tick(1 / 60);
    }
  }

  test('yükleme bitince kartlar sırayla döner', () {
    motion.load();
    run(1);
    expect(motion.flip(0), 0);
    expect(motion.light, lessThan(0.05));
    run(RefreshMotion.loadSeconds - 1 + 0.4);
    expect(motion.flip(0), greaterThan(motion.flip(3)));
    run(2);
    expect(motion.flip(3), 1);
    expect(motion.light, closeTo(1, 0.01));
  });

  test('yeterince çekilip bırakılan tel çalar ve yükler', () {
    run(2);
    motion.pull(3, 0.4);
    run(0.5);
    expect(motion.stringAt(0.4), lessThan(-1));
    expect(motion.stringAt(0), 0);
    motion.release();
    expect(plucks, hasLength(1));
    expect(motion.isLoading, isTrue);
    run(6);
    expect(motion.isStringStill, isTrue);
    expect(motion.listOffset, closeTo(0, 0.001));
  });

  test('az çekilen tel çalmaz', () {
    run(2);
    motion.pull(0.4, 0.5);
    run(0.5);
    motion.release();
    expect(plucks, isEmpty);
    expect(motion.isLoading, isFalse);
  });
}
