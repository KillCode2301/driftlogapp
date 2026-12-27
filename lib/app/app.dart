import 'package:driftlogapp/core/theme/app_theme.dart';
import 'package:driftlogapp/features/home/presentation/home_page.dart';
import 'package:flutter/material.dart';

/// Root widget: wires app-wide configuration to the first screen.
class DriftlogApp extends StatelessWidget {
  const DriftlogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Driftlog',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      home: const HomePage(),
    );
  }
}
