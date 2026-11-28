import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_fonts/google_fonts.dart';

import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (_) {
    // يعمل التطبيق بالقائمة المحلية أو الكاش إذا لم يُضف google-services.json بعد
  }
  runApp(const SalamMtprotoApp());
}

class SalamMtprotoApp extends StatelessWidget {
  const SalamMtprotoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final baseTheme = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF24A1DE),
        brightness: Brightness.dark,
      ),
      scaffoldBackgroundColor: const Color(0xFF0A101D),
    );

    return MaterialApp(
      title: 'سلام بروكسي',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: baseTheme.copyWith(
        textTheme: GoogleFonts.cairoTextTheme(baseTheme.textTheme),
      ),
      home: const HomeScreen(),
    );
  }
}
