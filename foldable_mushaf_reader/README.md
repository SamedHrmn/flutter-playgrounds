# Foldable Mushaf Reader

A small Flutter demo of a Quran reading screen that follows the device: one page
when the phone is folded, a two-page spread when it is open.

| Folded | Unfolded |
| --- | --- |
| <img src="docs/folded.png" height="360" alt="One page on the cover screen"> | <img src="docs/unfolded.png" height="360" alt="Two pages side by side on the inner screen"> |

## What it does

- **Spread like a printed Mushaf.** Odd pages sit on the right, even pages on the
  left, and pages turn from left to right.
- **Keeps your place.** Open the phone on page 6 and you see 5–6. Close it and
  you are back on 6, not 5. A selected ayah stays selected.
- **Respects the fold.** The split follows the fold reported by the device, and a
  hinge with a physical width belongs to neither page.
- **Keeps the page whole.** A page always holds the same ayahs, and the text is
  sized to fit without scrolling. Only a small phone in landscape scrolls, because
  the text would be too small to read otherwise.
- **Any orientation.** Nothing is locked, which matters on large screens: Android
  17 [ignores orientation locks][a17] there for apps that target API level 37.

[a17]: https://developer.android.com/about/versions/17/changes/ff-restrictions-ignored

## How it works

| File | Role |
| --- | --- |
| `lib/reader_layout.dart` | Chooses single page or spread from the size and `displayFeatures`. No widgets, easy to test. |
| `lib/reader_screen.dart` | Holds the page number and the selected ayah, builds the `PageView`. |
| `lib/mushaf_page_view.dart` | Draws one page and finds the font size that fits. |
| `lib/mushaf.dart` | The only file that knows where the text comes from. |

The state is a **page number, not a scroll offset**. An offset means something
else after the layout changes; a page number does not. Each layout opens its own
`PageController` at the remembered page. The same two values are restored if
Android kills the app in the background.

## Run

```
flutter run
flutter test
```

To fold an Android emulator from the command line (state numbers can differ per
device, see `adb shell cmd device_state print-states`):

```
adb shell cmd device_state state 0   # folded
adb shell cmd device_state state 2   # unfolded
```

## Text and font

- Uthmani text from [Tanzil](https://tanzil.net) through the
  [Al Quran Cloud API](https://alquran.cloud/api) (`quran-uthmani`). The basmala is
  stored once, and the space before pause marks is removed when drawing.
- [Amiri Quran](https://github.com/aliftype/amiri), SIL Open Font License, see
  `assets/fonts/OFL.txt`.

## Limits

- Android only, tried on a Pixel Fold emulator (Android 14), not on a real device.
- The first 20 pages are included. Page boundaries follow the 604-page Madani
  layout, line breaks do not.
- The font is fitted to the page, so the system font size setting does not change
  the ayah text.
- No tabletop (half-folded, horizontal) layout yet.
