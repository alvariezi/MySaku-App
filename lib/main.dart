import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/app_database.dart';
import 'data/finance_repository.dart';
import 'viewmodels/finance_viewmodel.dart';
import 'views/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      create:
          (_) =>
              FinanceViewModel(SqliteFinanceRepository(AppDatabase()))..load(),
      child: const MySakuApp(),
    ),
  );
}

class MySakuApp extends StatelessWidget {
  const MySakuApp({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF142C32);
    const teal = Color(0xFF087F72);
    const line = Color(0xFFE1E9E8);
    final scheme = ColorScheme.fromSeed(seedColor: teal).copyWith(
      primary: teal,
      onPrimary: Colors.white,
      surface: Colors.white,
      onSurface: ink,
      secondary: const Color(0xFF426B68),
    );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    final outline = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: line),
    );
    return MaterialApp(
      title: 'MySaku',
      debugShowCheckedModeBanner: false,
      theme: base.copyWith(
        scaffoldBackgroundColor: const Color(0xFFF4F7F6),
        textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
        appBarTheme: const AppBarThemeData(
          backgroundColor: Color(0xFFF4F7F6),
          foregroundColor: ink,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: ink,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: line),
          ),
        ),
        inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: Colors.white,
          border: outline,
          enabledBorder: outline,
          focusedBorder: outline.copyWith(
            borderSide: const BorderSide(color: teal, width: 1.7),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            shape: rounded,
            minimumSize: const Size(0, 52),
            textStyle: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            shape: rounded,
            minimumSize: const Size(0, 52),
            side: const BorderSide(color: line),
          ),
        ),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          elevation: 3,
          extendedTextStyle: const TextStyle(fontWeight: FontWeight.w700),
          shape: rounded,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.white,
          indicatorColor: Color(0xFFDBF3ED),
          height: 72,
          elevation: 0,
        ),
        chipTheme: base.chipTheme.copyWith(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          side: const BorderSide(color: line),
          backgroundColor: Colors.white,
          selectedColor: const Color(0xFFDBF3ED),
        ),
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: ink,
          shape: rounded,
          contentTextStyle: const TextStyle(color: Colors.white),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
