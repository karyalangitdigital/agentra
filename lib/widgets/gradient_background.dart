import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class GradientBackground extends StatelessWidget {
  final Widget child;

  const GradientBackground({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Color(0x00000001),
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFFFF), // Pure white at top
              Color(0xFFFFE6FA), // Soft baby pink
              Color(0xFFFFD9F5), // Deeper pink layer
              Color(0xFFFFE4E6), // Pink to peach transition
              Color(0xFFFFF0D9), // Warm peach
              Color(0xFFFFF7E3), // Light cream base
            ],
            stops: [0.0, 0.15, 0.35, 0.60, 0.85, 1.0],
          ),
        ),
        child: child,
      ),
    );
  }
}
