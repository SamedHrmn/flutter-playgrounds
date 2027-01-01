import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foldable_mushaf_reader/main.dart';
import 'package:foldable_mushaf_reader/mushaf.dart';
import 'package:foldable_mushaf_reader/mushaf_page_view.dart';
import 'package:foldable_mushaf_reader/palette.dart';

const _foldedSize = Size(411, 832);
const _openSize = Size(840, 700);

extension on WidgetTester {
  void fold() {
    view.devicePixelRatio = 1;
    view.physicalSize = _foldedSize;
    view.displayFeatures = const [];
  }

  /// [hinge] is the width of the area between the two halves.
  void unfold({double hinge = 0}) {
    view.devicePixelRatio = 1;
    view.physicalSize = _openSize;
    view.displayFeatures = [
      DisplayFeature(
        bounds: Rect.fromLTWH(
          (_openSize.width - hinge) / 2,
          0,
          hinge,
          _openSize.height,
        ),
        type: DisplayFeatureType.hinge,
        state: DisplayFeatureState.postureFlat,
      ),
    ];
  }

  Future<void> start() async {
    addTearDown(view.reset);
    await pumpWidget(const ReaderApp());
    await pumpAndSettle();
  }

  /// A Mushaf turns to the right: dragging right shows the next page.
  Future<void> nextPage() async {
    await fling(find.byType(PageView), const Offset(300, 0), 1200);
    await pumpAndSettle();
  }

  double get pageScrollRange =>
      stateList<ScrollableState>(find.byType(Scrollable))
          .where((s) => s.position.axis == Axis.vertical)
          .fold(0, (range, s) => range + s.position.maxScrollExtent);

  List<int> get visiblePages =>
      widgetList<MushafPageView>(find.byType(MushafPageView))
          .map((view) => view.page.number)
          .toList()
        ..sort();

  Iterable<TextSpan> get _ayahSpans sync* {
    final spans = <TextSpan>[];
    for (final text in widgetList<RichText>(find.byType(RichText))) {
      text.text.visitChildren((span) {
        if (span is TextSpan && span.recognizer != null) spans.add(span);
        return true;
      });
    }
    yield* spans;
  }

  Future<void> tapAyah(Ayah ayah) async {
    final span = _ayahSpans.singleWhere((s) => s.text!.trim() == ayah.text);
    (span.recognizer! as TapGestureRecognizer).onTap!();
    await pumpAndSettle();
  }

  List<String> get highlighted => [
    for (final span in _ayahSpans)
      if (span.style?.backgroundColor == Palette.selection) span.text!.trim(),
  ];
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await Mushaf.load();
    // Real glyph widths: the test font would make every page too long.
    final font = FontLoader('AmiriQuran')
      ..addFont(rootBundle.load('assets/fonts/AmiriQuran-Regular.ttf'));
    await font.load();
  });

  testWidgets('folded shows one page and turns from left to right', (
    tester,
  ) async {
    tester.fold();
    await tester.start();
    expect(tester.visiblePages, [1]);
    await tester.nextPage();
    expect(tester.visiblePages, [2]);
  });

  testWidgets('unfolded puts the first page on the right', (tester) async {
    tester.unfold();
    await tester.start();
    expect(tester.visiblePages, [1, 2]);
    final first = tester.getRect(find.byKey(const ValueKey('page-1')));
    final second = tester.getRect(find.byKey(const ValueKey('page-2')));
    expect(first.left, greaterThanOrEqualTo(second.right));
  });

  testWidgets('no page is drawn across the hinge', (tester) async {
    tester.unfold(hinge: 40);
    await tester.start();
    expect(tester.getRect(find.byKey(const ValueKey('page-2'))).right, 400);
    expect(tester.getRect(find.byKey(const ValueKey('page-1'))).left, 440);
  });

  testWidgets('the page survives unfolding and folding back', (tester) async {
    tester.fold();
    await tester.start();
    for (var i = 0; i < 3; i++) {
      await tester.nextPage();
    }
    expect(tester.visiblePages, [4]);

    tester.unfold();
    await tester.pumpAndSettle();
    expect(tester.visiblePages, [3, 4]);

    // Page 4 was being read, so it must not fall back to page 3.
    tester.fold();
    await tester.pumpAndSettle();
    expect(tester.visiblePages, [4]);
  });

  testWidgets('a page turned while unfolded is kept when folding', (
    tester,
  ) async {
    tester.unfold();
    await tester.start();
    await tester.nextPage();
    expect(tester.visiblePages, [3, 4]);

    tester.fold();
    await tester.pumpAndSettle();
    expect(tester.visiblePages, [3]);
  });

  testWidgets('folding shows the page of the selected ayah', (tester) async {
    tester.unfold();
    await tester.start();
    final ayah = Mushaf.page(2).sections.first.ayahs[1];
    await tester.tapAyah(ayah);
    expect(tester.highlighted, [ayah.text]);

    tester.fold();
    await tester.pumpAndSettle();
    expect(tester.visiblePages, [2]);
    expect(tester.highlighted, [ayah.text]);

    await tester.tapAyah(ayah);
    expect(tester.highlighted, isEmpty);
  });

  testWidgets('the page and the selection survive a killed process', (
    tester,
  ) async {
    tester.fold();
    await tester.start();
    await tester.nextPage();
    final ayah = Mushaf.page(2).sections.first.ayahs.first;
    await tester.tapAyah(ayah);

    await tester.restartAndRestore();
    await tester.pumpAndSettle();
    expect(tester.visiblePages, [2]);
    expect(tester.highlighted, [ayah.text]);
  });

  for (final unfolded in [false, true]) {
    testWidgets('every page fits, unfolded: $unfolded', (tester) async {
      unfolded ? tester.unfold() : tester.fold();
      await tester.start();
      final seen = <int>{...tester.visiblePages};
      while (!seen.contains(Mushaf.pageCount)) {
        expect(tester.pageScrollRange, 0);
        await tester.nextPage();
        expect(tester.takeException(), isNull);
        seen.addAll(tester.visiblePages);
      }
      expect(seen, hasLength(Mushaf.pageCount));
    });
  }

  testWidgets(
    'a small phone in landscape scrolls instead of shrinking the text',
    (tester) async {
      tester.fold();
      tester.view.physicalSize = const Size(640, 360);
      await tester.start();
      for (var i = 0; i < 5; i++) {
        await tester.nextPage();
      }
      expect(tester.visiblePages, [6]);
      expect(tester.pageScrollRange, greaterThan(0));
      expect(tester.takeException(), isNull);
    },
  );
}
