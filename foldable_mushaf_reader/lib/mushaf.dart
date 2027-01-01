import 'dart:convert';

import 'package:flutter/services.dart';

/// The reader only talks to this file, so the text source can be replaced
/// without touching the UI.
class Mushaf {
  const Mushaf._();

  static late final List<MushafPage> _pages;
  static bool _loaded = false;

  /// A sample is enough for the demo: the first 20 of 604 pages.
  static int get pageCount => _pages.length;

  /// Call once before the first page is shown.
  static Future<void> load() async {
    if (_loaded) return;
    final json = await rootBundle.loadString('assets/text/pages_1_20.json');
    final pages = jsonDecode(json) as List<dynamic>;
    _pages = [
      for (final (index, page) in pages.indexed)
        MushafPage.fromJson(index + 1, page as Map<String, dynamic>),
    ];
    _loaded = true;
  }

  /// [number] starts at 1, as printed on the page.
  static MushafPage page(int number) => _pages[number - 1];

  /// Drawn above a surah. It is an ayah of its own only in Al-Fatihah.
  static String get basmala => page(1).sections.first.ayahs.first.text;
}

class MushafPage {
  const MushafPage({
    required this.number,
    required this.juz,
    required this.sections,
  });

  factory MushafPage.fromJson(int number, Map<String, dynamic> json) {
    return MushafPage(
      number: number,
      juz: json['juz'] as int,
      sections: [
        for (final section in json['sections'] as List<dynamic>)
          MushafSection.fromJson(section as Map<String, dynamic>),
      ],
    );
  }

  final int number;
  final int juz;
  final List<MushafSection> sections;
}

/// The part of one surah that falls on a page.
class MushafSection {
  const MushafSection({
    required this.surah,
    required this.surahName,
    required this.ayahs,
  });

  factory MushafSection.fromJson(Map<String, dynamic> json) {
    final surah = json['surah'] as int;
    final first = json['first'] as int;
    return MushafSection(
      surah: surah,
      surahName: json['name'] as String,
      ayahs: [
        for (final (index, text) in (json['ayahs'] as List<dynamic>).indexed)
          Ayah(
            surah: surah,
            number: first + index,
            text: (text as String).replaceAll(_spaceBeforePause, ''),
          ),
      ],
    );
  }

  /// The source separates pause marks with a space. In print they sit on the
  /// word, and on a space they would drift to the start of the next line.
  static final _spaceBeforePause = RegExp(' (?=[\u06D6-\u06DB])');

  final int surah;
  final String surahName;
  final List<Ayah> ayahs;

  bool get startsSurah => ayahs.first.number == 1;
  bool get showsBasmala => startsSurah && surah != 1 && surah != 9;
}

class Ayah {
  const Ayah({required this.surah, required this.number, required this.text});

  final int surah;
  final int number;
  final String text;

  String get id => '$surah:$number';
}

String arabicDigits(int value) => String.fromCharCodes(
  '$value'.codeUnits.map((unit) => unit - 0x30 + 0x0660),
);
