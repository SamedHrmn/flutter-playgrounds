import 'package:door_menu_3d/door_motion.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late List<double> impacts;
  late DoorMotion door;

  setUp(() {
    impacts = [];
    door = DoorMotion(onClosed: impacts.add);
  });

  void run(double seconds) {
    for (var t = 0.0; t < seconds; t += 1 / 60) {
      door.tick(1 / 60);
    }
  }

  test('ikonla açılır, kapanınca bir kez çarpar', () {
    door.open();
    run(3);
    expect(door.position, 1);
    expect(door.velocity, 0);
    door.close();
    run(3);
    expect(door.isClosed, isTrue);
    expect(impacts, hasLength(1));
    expect(impacts.single, greaterThan(0.2));
  });

  test('parmağı izler, yarıda durur ve susar', () {
    door.drag(0.5);
    run(1);
    expect(door.position, closeTo(0.5, 0.001));
    door.release();
    run(2);
    expect(door.position, closeTo(0.5, 0.01));
    expect(door.velocity, 0);
    expect(impacts, isEmpty);
  });

  test('yarıdan geri itilip kapatılabilir', () {
    door.drag(0.5);
    run(1);
    door.drag(-0.05);
    run(1);
    expect(door.isClosed, isTrue);
    expect(impacts, hasLength(1));
  });

  test('az aralık kalan kapı kendiliğinden kapanır', () {
    door.drag(0.05);
    run(1);
    door.release();
    run(2);
    expect(door.isClosed, isTrue);
  });
}
