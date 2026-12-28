import 'package:material_ui/material_ui.dart';

import 'palette.dart';

const _items = ['Bugün', 'Şarkılar', 'Kayıtlar', 'Akort', 'Ayarlar'];

/// Duvardaki menü. Zemini duvarla aynı renktedir, yalnızca yazılar görünür;
/// kapının gölgesi onların üstüne de düşer.
class WallMenu extends StatelessWidget {
  const WallMenu({super.key, required this.onSelect});

  static const size = Size(240, 480);

  final VoidCallback onSelect;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.wall,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, item) in _items.indexed)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: onSelect,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    item,
                    style: gabarito(
                      44,
                      weight: index == 0 ? 800 : 600,
                      color: index == 0 ? Palette.page : Palette.ink,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
