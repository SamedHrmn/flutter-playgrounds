import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'mushaf.dart';
import 'palette.dart';

enum PageSide { single, left, right }

/// One page: surah and juz on top, the text, the page number at the bottom.
class MushafPageView extends StatelessWidget {
  const MushafPageView({
    super.key,
    required this.page,
    required this.side,
    required this.selectedAyah,
    required this.onAyahTap,
  });

  final MushafPage page;
  final PageSide side;
  final String? selectedAyah;
  final ValueChanged<Ayah> onAyahTap;

  static const _margin = 20.0;
  static const _label = TextStyle(color: Palette.muted, fontSize: 13);

  @override
  Widget build(BuildContext context) {
    final safe = MediaQuery.paddingOf(context);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: _gutterShade),
      child: Padding(
        // The edge at the fold has no system inset, only the page margin.
        padding: EdgeInsets.only(
          top: safe.top + 8,
          bottom: safe.bottom + 8,
          left: _margin + (side == PageSide.right ? 0 : safe.left),
          right: _margin + (side == PageSide.left ? 0 : safe.right),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(page.sections.first.surahName, style: _label),
                Text('الجزء ${arabicDigits(page.juz)}', style: _label),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _PageText(
                page: page,
                selectedAyah: selectedAyah,
                onAyahTap: onAyahTap,
              ),
            ),
            const SizedBox(height: 8),
            Text(arabicDigits(page.number), style: _label),
          ],
        ),
      ),
    );
  }

  /// A soft shadow towards the spine, so the spread reads as an open book.
  LinearGradient? get _gutterShade {
    if (side == PageSide.single) return null;
    final onRight = side == PageSide.right;
    return LinearGradient(
      begin: onRight ? Alignment.centerLeft : Alignment.centerRight,
      end: onRight ? Alignment.centerRight : Alignment.centerLeft,
      colors: const [Palette.gutter, Color(0x005A4A2A)],
      stops: const [0, 0.08],
    );
  }
}

/// Lays the page out at the largest font size that fits without scrolling. A
/// Mushaf page is a fixed unit, so its content must not change with the screen.
/// Only where that would be too small to read, such as a phone in landscape,
/// does the page keep a readable size and scroll.
class _PageText extends StatefulWidget {
  const _PageText({
    required this.page,
    required this.selectedAyah,
    required this.onAyahTap,
  });

  final MushafPage page;
  final String? selectedAyah;
  final ValueChanged<Ayah> onAyahTap;

  @override
  State<_PageText> createState() => _PageTextState();
}

class _PageTextState extends State<_PageText> {
  final _taps = <String, TapGestureRecognizer>{};
  Size? _fittedFor;
  double _fontSize = _minFont;

  static const _minFont = 18.0;
  static const _maxFont = 34.0;

  /// Surah name and basmala, in multiples of the font size.
  static const _headerLines = 2.4;
  static const _basmalaLines = 2.0;

  @override
  void initState() {
    super.initState();
    for (final section in widget.page.sections) {
      for (final ayah in section.ayahs) {
        _taps[ayah.id] = TapGestureRecognizer()
          ..onTap = () => widget.onAyahTap(ayah);
      }
    }
  }

  @override
  void dispose() {
    for (final tap in _taps.values) {
      tap.dispose();
    }
    super.dispose();
  }

  TextStyle _style(double fontSize) => TextStyle(
    fontFamily: 'AmiriQuran',
    color: Palette.ink,
    fontSize: fontSize,
    height: 2.1,
  );

  TextSpan _span(MushafSection section, double fontSize) {
    return TextSpan(
      style: _style(fontSize),
      children: [
        for (final ayah in section.ayahs) ...[
          TextSpan(
            text: '${ayah.text} ',
            recognizer: _taps[ayah.id],
            style: ayah.id == widget.selectedAyah
                ? const TextStyle(backgroundColor: Palette.selection)
                : null,
          ),
          TextSpan(
            text: '\u06DD${arabicDigits(ayah.number)} ',
            style: const TextStyle(color: Palette.accent),
          ),
        ],
      ],
    );
  }

  double _heightAt(double fontSize, double width) {
    var height = 0.0;
    for (final section in widget.page.sections) {
      if (section.startsSurah) height += fontSize * _headerLines;
      if (section.showsBasmala) height += fontSize * _basmalaLines;
      final painter = TextPainter(
        text: _span(section, fontSize),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
      )..layout(maxWidth: width);
      height += painter.height;
      painter.dispose();
    }
    return height;
  }

  /// Selecting an ayah rebuilds this widget but never changes its size, so the
  /// search only runs when the available space does.
  double _fit(Size size) {
    if (size == _fittedFor) return _fontSize;
    _fittedFor = size;
    var low = _minFont;
    var high = _maxFont;
    while (high - low > 0.25) {
      final middle = (low + high) / 2;
      if (_heightAt(middle, size.width) <= size.height) {
        low = middle;
      } else {
        high = middle;
      }
    }
    return _fontSize = low;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final fontSize = _fit(constraints.biggest);
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final section in widget.page.sections) ...[
                  if (section.startsSurah)
                    _centered(
                      section.surahName,
                      fontSize,
                      _headerLines,
                      Palette.accent,
                    ),
                  if (section.showsBasmala)
                    _centered(
                      Mushaf.basmala,
                      fontSize,
                      _basmalaLines,
                      Palette.ink,
                    ),
                  // The font already fills the page; scaling it again would overflow.
                  Text.rich(
                    _span(section, fontSize),
                    textAlign: TextAlign.justify,
                    textScaler: TextScaler.noScaling,
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _centered(String text, double fontSize, double lines, Color color) {
    return SizedBox(
      height: fontSize * lines,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(text, style: _style(fontSize).copyWith(color: color)),
      ),
    );
  }
}
