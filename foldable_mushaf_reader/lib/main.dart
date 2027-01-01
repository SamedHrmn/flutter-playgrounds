import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'mushaf.dart';
import 'palette.dart';
import 'reader_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await Mushaf.load();
  runApp(const ReaderApp());
}

class ReaderApp extends StatelessWidget {
  const ReaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: 'Foldable Mushaf Reader',
      debugShowCheckedModeBanner: false,
      color: Palette.paper,
      // Brings the page back if Android kills the app in the background.
      restorationScopeId: 'app',
      home: AnnotatedRegion<SystemUiOverlayStyle>(
        // The paper continues behind the status and navigation bars.
        value: SystemUiOverlayStyle(
          statusBarColor: Color(0x00000000),
          statusBarIconBrightness: Brightness.dark,
          systemNavigationBarColor: Color(0x00000000),
          systemNavigationBarIconBrightness: Brightness.dark,
          systemStatusBarContrastEnforced: false,
          systemNavigationBarContrastEnforced: false,
        ),
        child: ReaderScreen(),
      ),
    );
  }
}
