// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../core/app/theme.dart';
import '../core/ui/paper/paper_grain_overlay.dart';
import 'landing_page.dart';

/// A page about Switchly, in the app's own look. It does nothing else.
class LandingApp extends StatefulWidget {
  const LandingApp({super.key});

  @override
  State<LandingApp> createState() => _LandingAppState();
}

class _LandingAppState extends State<LandingApp> {
  static final _light = AppTheme.light();
  static final _dark = AppTheme.dark();

  // Light first, like the app.
  var _isLight = true;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Switchly: every switch your phone forgot',
      theme: _light,
      darkTheme: _dark,
      themeMode: _isLight ? ThemeMode.light : ThemeMode.dark,
      builder: (context, child) => PaperGrainOverlay(child: child!),
      home: LandingPage(
        isLight: _isLight,
        onLightChanged: (isLight) => setState(() => _isLight = isLight),
      ),
    );
  }
}
