import 'package:material_ui/material_ui.dart';

import 'mushaf.dart';
import 'mushaf_page_view.dart';
import 'palette.dart';
import 'reader_layout.dart';

class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key});

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

/// Holds the page number and the selected ayah, never a scroll offset: an offset
/// means something else once the layout changes, a page number does not.
class _ReaderScreenState extends State<ReaderScreen> with RestorationMixin {
  final _page = RestorableInt(1);
  final _selectedAyah = RestorableStringN(null);

  PageController? _controller;
  bool? _wasSpread;

  @override
  String get restorationId => 'reader';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_page, 'page');
    registerForRestoration(_selectedAyah, 'selected_ayah');
  }

  @override
  void dispose() {
    _controller?.dispose();
    _page.dispose();
    _selectedAyah.dispose();
    super.dispose();
  }

  /// One page and a spread count their indexes differently, so each layout gets
  /// its own controller, opened at the remembered page.
  PageController _controllerFor(ReaderLayout layout) {
    final current = _controller;
    if (current != null && _wasSpread == layout.isSpread) return current;
    if (current != null) {
      // The old PageView is still attached during this build.
      WidgetsBinding.instance.addPostFrameCallback((_) => current.dispose());
    }
    _wasSpread = layout.isSpread;
    return _controller = PageController(
      initialPage: layout.indexOf(_page.value),
      keepPage: false,
    );
  }

  void _toggleAyah(int page, Ayah ayah) {
    setState(() {
      _selectedAyah.value = _selectedAyah.value == ayah.id ? null : ayah.id;
      // Folding a spread keeps the page the reader last touched.
      _page.value = page;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Palette.paper,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final layout = ReaderLayout.of(
            constraints.biggest,
            MediaQuery.displayFeaturesOf(context),
          );
          // RTL makes the PageView turn to the right and puts the first child of
          // a Row on the right, so no index has to be reversed by hand.
          return Directionality(
            textDirection: TextDirection.rtl,
            child: PageView.builder(
              key: ValueKey(layout.isSpread),
              controller: _controllerFor(layout),
              itemCount: layout.indexCount(Mushaf.pageCount),
              onPageChanged: (index) =>
                  _page.value = layout.pageAfterSwipe(index, _page.value),
              itemBuilder: (context, index) {
                final first = layout.firstPageAt(index);
                if (!layout.isSpread) return _pageView(first);
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SizedBox(
                      width: layout.rightWidth,
                      child: _pageView(first, PageSide.right),
                    ),
                    SizedBox(
                      width: layout.leftWidth,
                      child: first < Mushaf.pageCount
                          ? _pageView(first + 1, PageSide.left)
                          : null,
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _pageView(int number, [PageSide side = PageSide.single]) {
    return MushafPageView(
      key: ValueKey('page-$number'),
      page: Mushaf.page(number),
      side: side,
      selectedAyah: _selectedAyah.value,
      onAyahTap: (ayah) => _toggleAyah(number, ayah),
    );
  }
}
