import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_mushaf_reader/reader_layout.dart';

DisplayFeature feature(Rect bounds, [DisplayFeatureType? type]) {
  return DisplayFeature(
    bounds: bounds,
    type: type ?? DisplayFeatureType.fold,
    state: type == DisplayFeatureType.cutout
        ? DisplayFeatureState.unknown
        : DisplayFeatureState.postureFlat,
  );
}

void main() {
  test('a phone shows one page, in landscape too', () {
    expect(ReaderLayout.of(const Size(411, 832), []).isSpread, isFalse);
    expect(ReaderLayout.of(const Size(890, 411), []).isSpread, isFalse);
  });

  test('a vertical fold splits the spread, even on a narrow screen', () {
    final layout = ReaderLayout.of(const Size(720, 800), [
      feature(const Rect.fromLTWH(360, 0, 0, 800)),
    ]);
    expect(layout.isSpread, isTrue);
    expect(layout.leftWidth, 360);
    expect(layout.rightWidth, 360);
  });

  test('a hinge with a width belongs to neither page', () {
    final layout = ReaderLayout.of(const Size(1114, 720), [
      feature(const Rect.fromLTWH(540, 0, 34, 720), DisplayFeatureType.hinge),
    ]);
    expect(layout.leftWidth, 540);
    expect(layout.rightWidth, 540);
  });

  test('a horizontal fold or a camera cutout does not split the page', () {
    const size = Size(700, 840);
    expect(
      ReaderLayout.of(size, [
        feature(const Rect.fromLTWH(0, 420, 700, 0)),
      ]).isSpread,
      isFalse,
    );
    expect(
      ReaderLayout.of(size, [
        feature(const Rect.fromLTWH(340, 0, 20, 20), DisplayFeatureType.cutout),
      ]).isSpread,
      isFalse,
    );
  });

  test('a tablet without a fold splits in the middle', () {
    final layout = ReaderLayout.of(const Size(1280, 800), []);
    expect(layout.isSpread, isTrue);
    expect(layout.rightWidth, 640);
  });

  test('page numbers and indexes agree in both layouts', () {
    const single = ReaderLayout.single();
    const spread = ReaderLayout.spread(leftWidth: 1, rightWidth: 1);
    expect([1, 2, 3, 4].map(single.indexOf), [0, 1, 2, 3]);
    expect([1, 2, 3, 4].map(spread.indexOf), [0, 0, 1, 1]);
    expect(spread.firstPageAt(1), 3);
    expect(spread.indexCount(5), 3);
    expect(spread.pageAfterSwipe(1, 4), 4);
    expect(spread.pageAfterSwipe(2, 4), 5);
  });
}
