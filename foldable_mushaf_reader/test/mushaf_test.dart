import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_mushaf_reader/mushaf.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Mushaf.load();
  });

  test('pages continue where the previous one ended', () {
    var surah = 1;
    var next = 1;
    for (var number = 1; number <= Mushaf.pageCount; number++) {
      for (final section in Mushaf.page(number).sections) {
        if (section.surah != surah) {
          surah++;
          next = 1;
        }
        for (final ayah in section.ayahs) {
          expect(ayah.id, '$surah:$next');
          expect(ayah.text, isNotEmpty);
          next++;
        }
      }
    }
  });

  test('a pause mark stays on its word', () {
    for (var number = 1; number <= Mushaf.pageCount; number++) {
      for (final section in Mushaf.page(number).sections) {
        for (final ayah in section.ayahs) {
          expect(ayah.text, isNot(matches(RegExp(' [\u06D6-\u06DB]'))));
        }
      }
    }
  });

  test('the basmala is an ayah only in Al-Fatihah', () {
    final fatihah = Mushaf.page(1).sections.single;
    expect(fatihah.ayahs.first.text, Mushaf.basmala);
    expect(fatihah.showsBasmala, isFalse);

    final baqarah = Mushaf.page(2).sections.single;
    expect(baqarah.ayahs.first.text, isNot(contains(Mushaf.basmala)));
    expect(baqarah.showsBasmala, isTrue);
  });
}
