import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/firebase_service.dart';
import 'core/xema_motion.dart';
import 'splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await FirebaseService.initialize();
  } catch (e) {
    debugPrint('Gagal inisialisasi Firebase: $e');
  }
  // Mengaktifkan mode Edge-to-Edge transparan agar background menyatu penuh di balik home indicator
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const smoothTransition = XemaPageTransitionsBuilder();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Xema App',
      scrollBehavior: const _XemaSmoothScrollBehavior(),
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.light,
          seedColor: const Color(0xFF772096),
          primary: const Color(0xFF772096),
        ),
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: smoothTransition,
            TargetPlatform.iOS: smoothTransition,
            TargetPlatform.windows: smoothTransition,
            TargetPlatform.linux: smoothTransition,
            TargetPlatform.macOS: smoothTransition,
          },
        ),
        inputDecorationTheme: const InputDecorationTheme(
          fillColor: Colors.white,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}

class _XemaSmoothScrollBehavior extends MaterialScrollBehavior {
  const _XemaSmoothScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics();
  }
}
