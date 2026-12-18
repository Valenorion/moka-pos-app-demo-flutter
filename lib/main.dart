import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_fonts/google_fonts.dart';

import 'firebase_options.dart';
import 'theme/moka_theme.dart';
import 'pages/splash_screen.dart';

void main() async {
  // Wajib ditambahkan agar aplikasi tidak crash di versi Release (.apk)
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MokaApp());
}

class MokaScrollBehavior extends MaterialScrollBehavior {
  const MokaScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

class MokaApp extends StatelessWidget {
  const MokaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MOKA',
      debugShowCheckedModeBanner: false,
      scrollBehavior: const MokaScrollBehavior(),
      theme: ThemeData(
        scaffoldBackgroundColor: MokaColors.white,
        textTheme: GoogleFonts.dmSansTextTheme(Theme.of(context).textTheme),
      ),
      home: const SplashScreen(),
    );
  }
}
