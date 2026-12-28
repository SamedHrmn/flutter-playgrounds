import 'package:material_ui/material_ui.dart';

import 'palette.dart';

class Song {
  const Song(this.title, this.part, this.bpm, this.minutes, this.color);

  final String title;
  final String part;
  final int bpm;
  final int minutes;
  final Color color;
}

const songs = [
  Song('Gece treni', 'Nakarat', 84, 10, Color(0xFF7A1F12)),
  Song('Tuzlu rüzgâr', 'Giriş rifi', 96, 15, Palette.amber),
  Song('Eski asansör', 'Solo', 72, 10, Palette.accent),
  Song('Son vapur', 'Akor geçişi', 110, 5, Color(0xFF3B1512)),
];

/// Şu an çalışılan şarkı; öncekiler bitmiş sayılır.
const currentSong = 2;

/// Örnek uygulamanın üst kısmı. Altındaki liste boş bırakılır: şarkılar,
/// çevrilebilmeleri için ayrı parçalar olarak sahneye konur.
class PracticeHeader extends StatelessWidget {
  const PracticeHeader({super.key, required this.onMenu});

  /// Durum çubuğu dışında kapladığı yükseklik.
  static const height = 190.0;

  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: Palette.page,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(15, insets.top + 3, 24, 0),
            child: Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onMenu,
                  child: const SizedBox.square(
                    dimension: 48,
                    child: Icon(
                      Icons.menu_rounded,
                      size: 30,
                      color: Palette.ink,
                    ),
                  ),
                ),
                const Spacer(),
                const Icon(Icons.search_rounded, size: 28, color: Palette.ink),
              ],
            ),
          ),
          const SizedBox(height: 19),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text('Bugün çalış', style: gabarito(42, weight: 800)),
          ),
          const SizedBox(height: 18),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: _DayProgress(),
          ),
        ],
      ),
    );
  }
}

/// Günün süresi; her dilim bir şarkı, genişliği dakikası kadar.
class _DayProgress extends StatelessWidget {
  const _DayProgress();

  @override
  Widget build(BuildContext context) {
    final total = songs.fold(0, (sum, song) => sum + song.minutes);
    final done = songs
        .take(currentSong)
        .fold(0, (sum, song) => sum + song.minutes);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          spacing: 4,
          children: [
            for (final (index, song) in songs.indexed)
              Expanded(
                flex: song.minutes,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    color: index < currentSong ? song.color : Palette.line,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          '$done dakika çalıştın, ${total - done} dakika kaldı',
          style: gabarito(17, color: Palette.inkSoft),
        ),
      ],
    );
  }
}

class SongRow extends StatelessWidget {
  const SongRow({super.key, required this.song, required this.index});

  final Song song;
  final int index;

  @override
  Widget build(BuildContext context) {
    final active = index == currentSong;
    final foreground = active ? Palette.page : Palette.ink;
    final secondary = active ? const Color(0xFFFFDCCB) : Palette.inkSoft;
    final row = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: active ? Palette.accent : null,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          _Record(color: active ? Palette.ink : song.color),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  song.title,
                  style: gabarito(23, weight: 700, color: foreground),
                ),
                const SizedBox(height: 2),
                Text(
                  '${song.part}, ${song.bpm} BPM',
                  style: gabarito(16, color: secondary),
                ),
              ],
            ),
          ),
          if (index < currentSong)
            const Icon(Icons.check_rounded, size: 26, color: Palette.inkSoft)
          else
            Text(
              '${song.minutes} dk',
              style: gabarito(17, weight: 600, color: secondary),
            ),
          const SizedBox(width: 4),
        ],
      ),
    );
    return ColoredBox(color: Palette.page, child: row);
  }
}

/// Küçük bir plak.
class _Record extends StatelessWidget {
  const _Record({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 58,
    height: 58,
    alignment: Alignment.center,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    child: Container(
      width: 14,
      height: 14,
      decoration: const BoxDecoration(
        color: Palette.page,
        shape: BoxShape.circle,
      ),
    ),
  );
}

class Metronome extends StatelessWidget {
  const Metronome({super.key});

  /// Gezinme çubuğu dışında kapladığı yükseklik.
  static const height = 94.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 16, 16, 0),
      alignment: Alignment.topCenter,
      decoration: const BoxDecoration(
        color: Palette.page,
        border: Border(top: BorderSide(color: Palette.line, width: 1.5)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Metronom', style: gabarito(16, color: Palette.inkSoft)),
                Text(
                  '${songs[currentSong].bpm} BPM',
                  style: gabarito(26, weight: 700),
                ),
              ],
            ),
          ),
          Container(
            width: 60,
            height: 60,
            decoration: const BoxDecoration(
              color: Palette.ink,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              size: 36,
              color: Palette.page,
            ),
          ),
        ],
      ),
    );
  }
}
