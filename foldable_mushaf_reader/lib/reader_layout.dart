import 'dart:ui';

/// Decides between one page and a two-page spread, and where the spread splits.
///
/// Pure geometry: it knows nothing about widgets or about the device model.
class ReaderLayout {
  const ReaderLayout.single() : isSpread = false, leftWidth = 0, rightWidth = 0;

  const ReaderLayout.spread({required this.leftWidth, required this.rightWidth})
    : isSpread = true;

  factory ReaderLayout.of(Size size, List<DisplayFeature> features) {
    for (final feature in features) {
      if (_splitsSideBySide(feature, size)) {
        // A physical hinge has a width, a folding screen usually reports zero.
        // Measuring both sides from the bounds covers the two cases.
        return ReaderLayout.spread(
          leftWidth: feature.bounds.left,
          rightWidth: size.width - feature.bounds.right,
        );
      }
    }
    // No fold in the way, e.g. a tablet: split in the middle if both pages stay
    // readable. The height check keeps landscape phones on a single page.
    if (size.width >= _minSpreadWidth && size.height >= _minSpreadHeight) {
      return ReaderLayout.spread(
        leftWidth: size.width / 2,
        rightWidth: size.width / 2,
      );
    }
    return const ReaderLayout.single();
  }

  static const _minSpreadWidth = 840.0;
  static const _minSpreadHeight = 480.0;
  static const _minPageWidth = 280.0;

  final bool isSpread;
  final double leftWidth;
  final double rightWidth;

  static bool _splitsSideBySide(DisplayFeature feature, Size size) {
    final bounds = feature.bounds;
    return (feature.type == DisplayFeatureType.fold ||
            feature.type == DisplayFeatureType.hinge) &&
        bounds.height >= size.height &&
        bounds.left >= _minPageWidth &&
        size.width - bounds.right >= _minPageWidth;
  }

  /// Pages 1-2 share the first spread, 3-4 the second, as in a printed Mushaf:
  /// odd pages on the right, even pages on the left.
  int indexOf(int page) => isSpread ? (page - 1) ~/ 2 : page - 1;

  int firstPageAt(int index) => isSpread ? index * 2 + 1 : index + 1;

  int indexCount(int pageCount) => isSpread ? (pageCount + 1) ~/ 2 : pageCount;

  /// The page to remember after a swipe to [index]. If [current] is still
  /// visible it stays, so folding returns to the page that was being read.
  int pageAfterSwipe(int index, int current) =>
      indexOf(current) == index ? current : firstPageAt(index);
}
