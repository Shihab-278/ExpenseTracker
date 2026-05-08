import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'screens/daily_list_screen.dart';
import 'screens/monthly_summary_screen.dart';
import 'screens/weekly_summary_screen.dart';
import 'screens/budget_screen.dart';

void main() {
  runApp(const TransportTrackerApp());
}

class TransportTrackerApp extends StatefulWidget {
  const TransportTrackerApp({super.key});
  @override
  State<TransportTrackerApp> createState() => _TransportTrackerAppState();
}

class _TransportTrackerAppState extends State<TransportTrackerApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  static const _seedColor = Color(0xFF1565C0); // Deep Blue

  ThemeData _buildLight() => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: _seedColor,
        brightness: Brightness.light,
        fontFamily: 'Roboto',
        cardTheme: const CardTheme(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );

  ThemeData _buildDark() => ThemeData(
        useMaterial3: true,
        colorSchemeSeed: _seedColor,
        brightness: Brightness.dark,
        fontFamily: 'Roboto',
        cardTheme: const CardTheme(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Expense Tracker (Beta)',
      debugShowCheckedModeBanner: false,
      theme: _buildLight(),
      darkTheme: _buildDark(),
      themeMode: _themeMode,
      home: HomeScreen(onToggleTheme: toggleTheme),
      routes: {
        '/daily': (_) => const DailyListScreen(),
        '/summary': (_) => const MonthlySummaryScreen(),
        '/weekly': (_) => const WeeklySummaryScreen(),
        '/budget': (_) => const BudgetScreen(),
      },
    );
  }
}
