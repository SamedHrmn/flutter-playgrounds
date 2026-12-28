import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'door_view.dart';
import 'palette.dart';
import 'touch_marks.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Sayfa durum ve gezinme çubuklarının altına kadar uzansın.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      color: Palette.page,
      home: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Color(0x00000000),
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: Color(0x00000000),
          systemNavigationBarIconBrightness: Brightness.dark,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarContrastEnforced: false,
        ),
        child: showTouches ? TouchMarks(child: DoorView()) : DoorView(),
      ),
    ),
  );
}
