import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_theme.dart';

/// Top Logo with soft glowing halo and centered pink 'C' badge
class AppLogoBadge extends StatelessWidget {
  final double size;

  const AppLogoBadge({super.key, this.size = 90});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft ambient outer halo
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.65),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFFFB6DF).withValues(alpha: 0.4),
                  blurRadius: 36,
                  spreadRadius: 10,
                ),
                BoxShadow(
                  color: Colors.white.withValues(alpha: 0.9),
                  blurRadius: 20,
                  spreadRadius: 4,
                ),
              ],
            ),
          ),
          // Inner vivid pink circle with 'C'
          Container(
            width: size * 0.58,
            height: size * 0.58,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFFFF4E9E), Color(0xFFE500AC)],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryPink.withValues(alpha: 0.45),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: EdgeInsets.all(size * 0.08),
            child: Center(
              child: Image.asset(
                'assets/images/logo_agentra.png',
                width: size * 0.42,
                height: size * 0.42,
                fit: BoxFit.contain,
                errorBuilder: (ctx, err, stack) => Text(
                  'A',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: size * 0.32,
                    fontWeight: FontWeight.w900,
                    fontFamily: 'sans-serif',
                    height: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Feature Icon 1: Quotation Marks
class InstantAnswersIcon extends StatelessWidget {
  final double size;

  const InstantAnswersIcon({super.key, this.size = 38});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF3E9E), Color(0xFFC70094)],
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.46, size * 0.36),
          painter: _QuotesPainter(),
        ),
      ),
    );
  }
}

class _QuotesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // First quote
    final path1 = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.25, h * 0.4), radius: h * 0.32),
      )
      ..moveTo(w * 0.35, h * 0.45)
      ..lineTo(w * 0.20, h * 0.95)
      ..lineTo(w * 0.10, h * 0.95)
      ..lineTo(w * 0.15, h * 0.5)
      ..close();
    canvas.drawPath(path1, paint);

    // Second quote
    final path2 = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(w * 0.75, h * 0.4), radius: h * 0.32),
      )
      ..moveTo(w * 0.85, h * 0.45)
      ..lineTo(w * 0.70, h * 0.95)
      ..lineTo(w * 0.60, h * 0.95)
      ..lineTo(w * 0.65, h * 0.5)
      ..close();
    canvas.drawPath(path2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Feature Icon 2: Personalized Advice (Interlocking rings / loop badge)
class PersonalizedAdviceIcon extends StatelessWidget {
  final double size;

  const PersonalizedAdviceIcon({super.key, this.size = 38});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF3E9E), Color(0xFFC70094)],
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.5, size * 0.35),
          painter: _InterlockedRingsPainter(),
        ),
      ),
    );
  }
}

class _InterlockedRingsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;

    // Draw infinity-style interconnected pill loop
    final path = Path();
    path.moveTo(w * 0.3, h * 0.2);
    path.cubicTo(w * 0.05, h * 0.2, w * 0.05, h * 0.8, w * 0.3, h * 0.8);
    path.cubicTo(w * 0.5, h * 0.8, w * 0.5, h * 0.2, w * 0.7, h * 0.2);
    path.cubicTo(w * 0.95, h * 0.2, w * 0.95, h * 0.8, w * 0.7, h * 0.8);
    path.cubicTo(w * 0.5, h * 0.8, w * 0.5, h * 0.2, w * 0.3, h * 0.2);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Feature Icon 3: Inspiration Anytime (3 white dots / spark cluster in pink circle)
class InspirationAnytimeIcon extends StatelessWidget {
  final double size;

  const InspirationAnytimeIcon({super.key, this.size = 38});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF3E9E), Color(0xFFC70094)],
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.48, size * 0.48),
          painter: _DotsClusterPainter(),
        ),
      ),
    );
  }
}

class _DotsClusterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final w = size.width;
    final h = size.height;

    // Big dot (top right)
    canvas.drawCircle(Offset(w * 0.68, h * 0.32), w * 0.24, paint);

    // Medium dot (middle left)
    canvas.drawCircle(Offset(w * 0.26, h * 0.50), w * 0.16, paint);

    // Small dot (bottom right)
    canvas.drawCircle(Offset(w * 0.70, h * 0.78), w * 0.12, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Custom New Chat Icon (Square with Pencil edit) from reicon
class NewChatSquareIcon extends StatelessWidget {
  final double size;
  final Color color;

  const NewChatSquareIcon({
    super.key,
    this.size = 22,
    this.color = const Color(0xFF040404),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M11 2H9C4 2 2 4 2 9V15C2 20 4 22 9 22H15C20 22 22 20 22 15V13" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M16.04 3.02001L8.16 10.9C7.86 11.2 7.56 11.79 7.5 12.22L7.07 15.23C6.91 16.32 7.68 17.08 8.77 16.93L11.78 16.5C12.2 16.44 12.79 16.14 13.1 15.84L20.98 7.96001C22.34 6.60001 22.98 5.02001 20.98 3.02001C18.98 1.02001 17.4 1.66001 16.04 3.02001Z" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-miterlimit="10" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M14.91 4.1499C15.58 6.5399 17.45 8.4099 19.85 9.0899" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-miterlimit="10" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Share Icon from reicon (Box with diagonal arrow out)
class ShareActionIcon extends StatelessWidget {
  final double size;
  final Color color;

  const ShareActionIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF040404),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M13 11L21.2 2.80005" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M22 6.8V2H17.2" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M11 2H9C4 2 2 4 2 9V15C2 20 4 22 9 22H15C20 22 22 20 22 15V13" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Settings Gear Icon from user SVG
class SettingsGearIcon extends StatelessWidget {
  final double size;
  final Color color;

  const SettingsGearIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF323544),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M6.77577 5.51906C6.0659 5.10922 5.15808 5.35238 4.74824 6.06225L3.23225 8.68803C2.8225 9.39774 3.06567 10.3052 3.77537 10.715C4.76459 11.2861 4.7646 12.7139 3.77538 13.285C3.06568 13.6948 2.82252 14.6023 3.23227 15.312L4.74827 17.9378C5.15811 18.6476 6.06592 18.8908 6.77579 18.481C7.76511 17.9098 9.00194 18.6237 9.00194 19.766C9.00194 20.5856 9.66634 21.25 10.4859 21.25H13.5183C14.3377 21.25 15.0019 20.5856 15.0019 19.7663C15.0019 18.6243 16.2381 17.9104 17.2271 18.4813C17.9366 18.891 18.8439 18.6479 19.2535 17.9384L20.7699 15.3119C21.1796 14.6022 20.9365 13.6948 20.2268 13.285C19.2376 12.7139 19.2376 11.2861 20.2268 10.715C20.9365 10.3053 21.1797 9.39779 20.7699 8.6881L19.2536 6.06167C18.8439 5.35214 17.9366 5.10904 17.2271 5.51869C16.2381 6.08967 15.0019 5.37573 15.0019 4.23377C15.0019 3.41437 14.3377 2.75 13.5183 2.75L10.4859 2.75C9.66634 2.75 9.00194 3.41441 9.00194 4.23399C9.00194 5.37637 7.7651 6.09025 6.77577 5.51906Z" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M15.086 11.9999C15.086 13.7037 13.7048 15.0849 12.001 15.0849C10.2972 15.0849 8.91602 13.7037 8.91602 11.9999C8.91602 10.2961 10.2972 8.91493 12.001 8.91493C13.7048 8.91493 15.086 10.2961 15.086 11.9999Z" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Photo Library / Gallery Icon from reicon
class PhotoLibraryCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const PhotoLibraryCustomIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF040404),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path fill-rule="evenodd" clip-rule="evenodd" d="M16 6.75C15.3096 6.75 14.75 7.30964 14.75 8C14.75 8.69036 15.3096 9.25 16 9.25C16.6904 9.25 17.25 8.69036 17.25 8C17.25 7.30964 16.6904 6.75 16 6.75ZM13.25 8C13.25 6.48122 14.4812 5.25 16 5.25C17.5188 5.25 18.75 6.48122 18.75 8C18.75 9.51878 17.5188 10.75 16 10.75C14.4812 10.75 13.25 9.51878 13.25 8Z" fill="${_colorToHex(color)}"/>
<path fill-rule="evenodd" clip-rule="evenodd" d="M11.9426 1.25H12.0574C14.3658 1.24999 16.1748 1.24998 17.5863 1.43975C19.031 1.63399 20.1711 2.03933 21.0659 2.93414C21.9607 3.82895 22.366 4.96897 22.5603 6.41371C22.75 7.82519 22.75 9.63423 22.75 11.9426V12.0574C22.75 14.3658 22.75 16.1748 22.5603 17.5863C22.366 19.031 21.9607 20.1711 21.0659 21.0659C20.1711 21.9607 19.031 22.366 17.5863 22.5603C16.1748 22.75 14.3658 22.75 12.0574 22.75H11.9426C9.63423 22.75 7.82519 22.75 6.41371 22.5603C4.96897 22.366 3.82895 21.9607 2.93414 21.0659C2.03933 20.1711 1.63399 19.031 1.43975 17.5863C1.24998 16.1748 1.24999 14.3658 1.25 12.0574V11.9426C1.24999 9.63423 1.24998 7.82519 1.43975 6.41371C1.63399 4.96897 2.03933 3.82895 2.93414 2.93414C3.82895 2.03933 4.96897 1.63399 6.41371 1.43975C7.82519 1.24998 9.63423 1.24999 11.9426 1.25ZM3.9948 20.0052C3.42514 19.4355 3.09825 18.6648 2.92637 17.3864C2.77289 16.2449 2.75296 14.7885 2.75038 12.8401L4.24546 11.5319C4.85958 10.9946 5.78515 11.0254 6.36216 11.6024L10.6519 15.8922C11.5968 16.8371 13.0843 16.9659 14.1776 16.1975L14.4758 15.988C15.334 15.3849 16.4951 15.4547 17.2747 16.1564L20.4983 19.0576C20.5334 19.0892 20.5706 19.1168 20.6095 19.1406C20.4478 19.4815 20.2487 19.7617 20.0052 20.0052C19.4355 20.5749 18.6648 20.9018 17.3864 21.0736C16.0864 21.2484 14.3782 21.25 12 21.25C9.62177 21.25 7.91356 21.2484 6.61358 21.0736C5.33517 20.9018 4.56445 20.5749 3.9948 20.0052ZM6.61358 2.92637C5.33517 3.09825 4.56445 3.42514 3.9948 3.9948C3.42514 4.56445 3.09825 5.33517 2.92637 6.61358C2.78124 7.69307 2.75552 9.05407 2.75098 10.8465L3.25771 10.4031C4.46613 9.34572 6.28741 9.40636 7.42282 10.5418L11.7125 14.8315C12.1421 15.261 12.8182 15.3196 13.3152 14.9703L13.6134 14.7607C15.0437 13.7555 16.9788 13.872 18.2782 15.0415L21.0522 17.5381C21.0596 17.4883 21.0667 17.4378 21.0736 17.3864C21.2484 16.0864 21.25 14.3782 21.25 12C21.25 9.62177 21.2484 7.91356 21.0736 6.61358C20.9018 5.33517 20.5749 4.56445 20.0052 3.9948C19.4355 3.42514 18.6648 3.09825 17.3864 2.92637C16.0864 2.75159 14.3782 2.75 12 2.75C9.62177 2.75 7.91356 2.75159 6.61358 2.92637Z" fill="${_colorToHex(color)}"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Camera Icon from user SVG
class CameraCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CameraCustomIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF323544),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path fill-rule="evenodd" clip-rule="evenodd" d="M12 7.00195C9.37665 7.00195 7.25 9.1286 7.25 11.752C7.25 14.3753 9.37665 16.502 12 16.502C14.6234 16.502 16.75 14.3753 16.75 11.752C16.75 9.1286 14.6234 7.00195 12 7.00195ZM8.75 11.752C8.75 9.95703 10.2051 8.50195 12 8.50195C13.7949 8.50195 15.25 9.95703 15.25 11.752C15.25 13.5469 13.7949 15.002 12 15.002C10.2051 15.002 8.75 13.5469 8.75 11.752Z" fill="${_colorToHex(color)}"/>
<path fill-rule="evenodd" clip-rule="evenodd" d="M9.9939 2.75C9.28408 2.75 8.61587 3.08496 8.19114 3.65369L7.59735 4.4488C7.45577 4.63838 7.23304 4.75003 6.99643 4.75003H4.25C3.00736 4.75003 2 5.75739 2 7.00003V17.25C2 18.4927 3.00736 19.5 4.25 19.5H19.75C20.9926 19.5 22 18.4927 22 17.25V7.00003C22 5.75739 20.9926 4.75003 19.75 4.75003H17.0035C16.7669 4.75003 16.5442 4.63838 16.4026 4.4488L15.8088 3.65369C15.3841 3.08496 14.7159 2.75 14.006 2.75H9.9939ZM9.39298 4.55123C9.53456 4.36165 9.75729 4.25 9.9939 4.25H14.006C14.2426 4.25 14.4654 4.36165 14.607 4.55123L15.2008 5.34635C15.6255 5.91508 16.2937 6.25003 17.0035 6.25003H19.75C20.1642 6.25003 20.5 6.58582 20.5 7.00003V17.25C20.5 17.6642 20.1642 18 19.75 18H4.25C3.83579 18 3.5 17.6642 3.5 17.25V7.00003C3.5 6.58582 3.83579 6.25003 4.25 6.25003H6.99643C7.70625 6.25003 8.37446 5.91508 8.79919 5.34634L9.39298 4.55123Z" fill="${_colorToHex(color)}"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom File Document Icon from user SVG
class FileCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const FileCustomIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF040404),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M15.7162 16.2234H8.49622" stroke="${_colorToHex(color)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M15.7162 12.0369H8.49622" stroke="${_colorToHex(color)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M11.2513 7.86011H8.49634" stroke="${_colorToHex(color)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<path fill-rule="evenodd" clip-rule="evenodd" d="M15.9086 2.74982C15.9086 2.74982 8.23161 2.75382 8.21961 2.75382C5.45961 2.77082 3.75061 4.58682 3.75061 7.35682V16.5528C3.75061 19.3368 5.47261 21.1598 8.25661 21.1598C8.25661 21.1598 15.9326 21.1568 15.9456 21.1568C18.7056 21.1398 20.4156 19.3228 20.4156 16.5528V7.35682C20.4156 4.57282 18.6926 2.74982 15.9086 2.74982Z" stroke="${_colorToHex(color)}" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Pin Icon from reicon (Pushpin)
class PinCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const PinCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFF040404),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path fill-rule="evenodd" clip-rule="evenodd" d="M16.4514 2.03488C15.4019 0.985442 13.7004 0.985442 12.651 2.03488C12.4658 2.22005 12.3087 2.43128 12.1847 2.66188L11.1989 4.49405C11.101 4.67615 11.0625 4.74726 11.0218 4.81541C10.9839 4.8789 10.944 4.94124 10.9023 5.00234C10.8576 5.06792 10.8092 5.13268 10.6851 5.29808L10.5339 5.4996C9.81662 6.45546 9.53172 6.82609 9.18778 7.10278C8.86778 7.36022 8.50709 7.56248 8.12055 7.70126C7.70509 7.85041 7.24027 7.9002 6.05062 8.01369L5.72582 8.04467C5.15704 8.09891 4.67923 8.14448 4.31075 8.21361C3.94943 8.2814 3.53833 8.39558 3.23002 8.69659C2.8216 9.09536 2.61877 9.65949 2.67977 10.227C2.72582 10.6555 2.97009 11.0053 3.20553 11.2876C3.44563 11.5756 3.78503 11.9149 4.18906 12.3189L7.40362 15.5335L1.46967 21.4675C1.17678 21.7604 1.17678 22.2352 1.46967 22.5281C1.76256 22.821 2.23744 22.821 2.53033 22.5281L8.46428 16.5942L11.6732 19.8031C12.0767 20.2066 12.4158 20.5457 12.7035 20.7856C12.9856 21.0208 13.3351 21.2649 13.7633 21.311C14.3305 21.3722 14.8945 21.1697 15.2934 20.7618C15.5944 20.4538 15.7089 20.0432 15.777 19.6822C15.8465 19.3141 15.8925 18.8368 15.9472 18.2688L15.9786 17.943C16.0932 16.7542 16.1434 16.2897 16.2928 15.8747C16.4318 15.4885 16.6342 15.1281 16.8917 14.8085C17.1685 14.4649 17.539 14.1804 18.4946 13.4641L18.7016 13.3089C18.8657 13.1859 18.93 13.138 18.995 13.0936C19.0556 13.0522 19.1174 13.0127 19.1804 12.9751C19.248 12.9347 19.3185 12.8964 19.4991 12.7992L21.3343 11.8101C21.5643 11.6861 21.775 11.5293 21.9598 11.3446C23.0095 10.2949 23.0095 8.59299 21.9598 7.54331L16.4514 2.03488ZM13.7116 3.09554C14.1753 2.63189 14.927 2.63189 15.3907 3.09554L20.8991 8.60397C21.363 9.06787 21.363 9.82 20.8991 10.2839C20.8175 10.3655 20.7244 10.4348 20.6227 10.4896L18.7723 11.4869C18.6118 11.5734 18.5102 11.6281 18.4105 11.6877C18.322 11.7407 18.235 11.7962 18.1498 11.8544C18.0538 11.9199 17.9617 11.9889 17.8156 12.0984L17.5128 12.3254C16.6661 12.9599 16.1327 13.3596 15.7236 13.8675C15.3615 14.317 15.0769 14.8236 14.8815 15.3666C14.6605 15.9803 14.5967 16.6439 14.4953 17.697L14.4576 18.0887C14.3984 18.7025 14.3583 19.1111 14.303 19.4041C14.2599 19.6326 14.2206 19.7075 14.2142 19.7195C14.1396 19.7919 14.0372 19.829 13.9336 19.8206C13.921 19.8153 13.8426 19.7824 13.6641 19.6335C13.435 19.4425 13.1442 19.1527 12.7082 18.7167L5.27539 11.284C4.83891 10.8475 4.54877 10.5563 4.35757 10.327C4.20853 10.1482 4.17575 10.0702 4.17045 10.0576C4.1621 9.95393 4.19868 9.85127 4.27112 9.77669C4.28322 9.77034 4.35862 9.7308 4.58735 9.68789C4.88079 9.63283 5.28993 9.59306 5.90441 9.53444L6.29527 9.49717C7.34917 9.39679 8.01315 9.33356 8.6274 9.11303C9.17091 8.9179 9.67806 8.6335 10.128 8.27153C10.6365 7.86244 11.0368 7.3289 11.672 6.48203L11.8953 6.1845C12.0057 6.03738 12.0754 5.94449 12.1414 5.84769C12.2001 5.76178 12.2561 5.67413 12.3094 5.58485C12.3695 5.48426 12.4245 5.38207 12.5117 5.22008L13.5056 3.37256C13.5604 3.27068 13.6298 3.17735 13.7116 3.09554Z" fill="${_colorToHex(color)}"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Comment Icon from user SVG (Chat bubble with lines)
class CommentCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CommentCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFF64748B),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path fill-rule="evenodd" clip-rule="evenodd" d="M10.4606 1.25H13.5394C15.1427 1.24999 16.3997 1.24999 17.4039 1.34547C18.4274 1.44279 19.2655 1.64457 20.0044 2.09732C20.7781 2.57144 21.4286 3.22194 21.9027 3.99563C22.3554 4.73445 22.5572 5.57256 22.6545 6.59611C22.75 7.60029 22.75 8.85725 22.75 10.4606V11.5278C22.75 12.6691 22.75 13.564 22.7007 14.2868C22.6505 15.0223 22.5468 15.6344 22.3123 16.2004C21.7287 17.6093 20.6093 18.7287 19.2004 19.3123C18.3955 19.6457 17.4786 19.7197 16.2233 19.7413C15.7842 19.7489 15.5061 19.7545 15.2941 19.7779C15.096 19.7999 15.0192 19.832 14.9742 19.8582C14.9268 19.8857 14.8622 19.936 14.7501 20.0898C14.6287 20.2564 14.4916 20.4865 14.2742 20.8539L13.7321 21.7697C12.9585 23.0767 11.0415 23.0767 10.2679 21.7697L9.72579 20.8539C9.50835 20.4865 9.37122 20.2564 9.24985 20.0898C9.13772 19.936 9.07313 19.8857 9.02572 19.8582C8.98078 19.832 8.90399 19.7999 8.70588 19.7779C8.49387 19.7545 8.21575 19.7489 7.77666 19.7413C6.52138 19.7197 5.60454 19.6457 4.79957 19.3123C3.39066 18.7287 2.27128 17.6093 1.68769 16.2004C1.45323 15.6344 1.3495 15.0223 1.29932 14.2868C1.24999 13.564 1.25 12.6691 1.25 11.5278L1.25 10.4606C1.24999 8.85726 1.24999 7.60029 1.34547 6.59611C1.44279 5.57256 1.64457 4.73445 2.09732 3.99563C2.57144 3.22194 3.22194 2.57144 3.99563 2.09732C4.73445 1.64457 5.57256 1.44279 6.59611 1.34547C7.60029 1.24999 8.85726 1.24999 10.4606 1.25ZM6.73809 2.83873C5.82434 2.92561 5.24291 3.09223 4.77938 3.37628C4.20752 3.72672 3.72672 4.20752 3.37628 4.77938C3.09223 5.24291 2.92561 5.82434 2.83873 6.73809C2.75079 7.663 2.75 8.84876 2.75 10.5V11.5C2.75 12.6751 2.75041 13.5189 2.79584 14.1847C2.84081 14.8438 2.92737 15.2736 3.07351 15.6264C3.50486 16.6678 4.33223 17.4951 5.3736 17.9265C5.88923 18.1401 6.54706 18.2199 7.8025 18.2416L7.83432 18.2421C8.23232 18.249 8.58109 18.2549 8.87097 18.287C9.18246 18.3215 9.4871 18.3912 9.77986 18.5615C10.0702 18.7304 10.2795 18.9559 10.4621 19.2063C10.6307 19.4378 10.804 19.7306 11.0004 20.0623L11.5587 21.0057C11.7515 21.3313 12.2485 21.3313 12.4412 21.0057L12.9996 20.0623C13.1959 19.7306 13.3692 19.4378 13.5379 19.2063C13.7204 18.9559 13.9298 18.7304 14.2201 18.5615C14.5129 18.3912 14.8175 18.3215 15.129 18.287C15.4189 18.2549 15.7676 18.249 16.1656 18.2421L16.1975 18.2416C17.4529 18.2199 18.1108 18.1401 18.6264 17.9265C19.6678 17.4951 20.4951 16.6678 20.9265 15.6264C21.0726 15.2736 21.1592 14.8438 21.2042 14.1847C21.2496 13.5189 21.25 12.6751 21.25 11.5V10.5C21.25 8.84876 21.2492 7.663 21.1613 6.73809C21.0744 5.82434 20.9078 5.24291 20.6237 4.77938C20.2733 4.20752 19.7925 3.72672 19.2206 3.37628C18.7571 3.09223 18.1757 2.92561 17.2619 2.83873C16.337 2.75079 15.1512 2.75 13.5 2.75H10.5C8.84876 2.75 7.663 2.75079 6.73809 2.83873ZM7.25 9C7.25 8.58579 7.58579 8.25 8 8.25H16C16.4142 8.25 16.75 8.58579 16.75 9C16.75 9.41421 16.4142 9.75 16 9.75H8C7.58579 9.75 7.25 9.41421 7.25 9ZM7.25 12.5C7.25 12.0858 7.58579 11.75 8 11.75H13.5C13.9142 11.75 14.25 12.0858 14.25 12.5C14.25 12.9142 13.9142 13.25 13.5 13.25H8C7.58579 13.25 7.25 12.9142 7.25 12.5Z" fill="${_colorToHex(color)}"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Heart / Love Icon from reicon
class HeartCustomIcon extends StatelessWidget {
  final double size;
  final Color color;
  final bool isLiked;

  const HeartCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFF64748B),
    this.isLiked = false,
  });

  @override
  Widget build(BuildContext context) {
    final hexColor = _colorToHex(color);
    if (isLiked) {
      return SvgPicture.string(
        '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M12 4.45873C9.68795 2.39015 7.09896 2.10078 5.00076 3.05987C2.78471 4.07283 1.25 6.42494 1.25 9.13701C1.25 11.8025 2.3605 13.836 3.81672 15.4757C4.98287 16.7888 6.41022 17.8879 7.67083 18.8585C7.95659 19.0785 8.23378 19.292 8.49742 19.4998C9.00965 19.9036 9.55954 20.3342 10.1168 20.6598C10.6739 20.9853 11.3096 21.2499 12 21.2499C12.6904 21.2499 13.3261 20.9853 13.8832 20.6598C14.4405 20.3342 14.9903 19.9036 15.5026 19.4998C15.7662 19.292 16.0434 19.0785 16.3292 18.8585C17.5898 17.8879 19.0171 16.7888 20.1833 15.4757C21.6395 13.836 22.75 11.8025 22.75 9.13701C22.75 6.42494 21.2153 4.07283 18.9992 3.05987C16.901 2.10078 14.3121 2.39015 12 4.45873Z" fill="$hexColor"/>
</svg>''',
        width: size,
        height: size,
      );
    }

    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path fill-rule="evenodd" clip-rule="evenodd" d="M5.62436 4.4241C3.96537 5.18243 2.75 6.98614 2.75 9.13701C2.75 11.3344 3.64922 13.0281 4.93829 14.4797C6.00072 15.676 7.28684 16.6675 8.54113 17.6345C8.83904 17.8642 9.13515 18.0925 9.42605 18.3218C9.95208 18.7365 10.4213 19.1004 10.8736 19.3647C11.3261 19.6292 11.6904 19.7499 12 19.7499C12.3096 19.7499 12.6739 19.6292 13.1264 19.3647C13.5787 19.1004 14.0479 18.7365 14.574 18.3218C14.8649 18.0925 15.161 17.8642 15.4589 17.6345C16.7132 16.6675 17.9993 15.676 19.0617 14.4797C20.3508 13.0281 21.25 11.3344 21.25 9.13701C21.25 6.98614 20.0346 5.18243 18.3756 4.4241C16.7639 3.68739 14.5983 3.88249 12.5404 6.02065C12.399 6.16754 12.2039 6.25054 12 6.25054C11.7961 6.25054 11.601 6.16754 11.4596 6.02065C9.40166 3.88249 7.23607 3.68739 5.62436 4.4241ZM12 4.45873C9.68795 2.39015 7.09896 2.10078 5.00076 3.05987C2.78471 4.07283 1.25 6.42494 1.25 9.13701C1.25 11.8025 2.3605 13.836 3.81672 15.4757C4.98287 16.7888 6.41022 17.8879 7.67083 18.8585C7.95659 19.0785 8.23378 19.292 8.49742 19.4998C9.00965 19.9036 9.55954 20.3342 10.1168 20.6598C10.6739 20.9853 11.3096 21.2499 12 21.2499C12.6904 21.2499 13.3261 20.9853 13.8832 20.6598C14.4405 20.3342 14.9903 19.9036 15.5026 19.4998C15.7662 19.292 16.0434 19.0785 16.3292 18.8585C17.5898 17.8879 19.0171 16.7888 20.1833 15.4757C21.6395 13.836 22.75 11.8025 22.75 9.13701C22.75 6.42494 21.2153 4.07283 18.9992 3.05987C16.901 2.10078 14.3121 2.39015 12 4.45873Z" fill="$hexColor"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Code Icon from reicon
class CodeCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CodeCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFF3B82F6),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M14.0184 7.36446C14.1256 6.96436 13.8882 6.55311 13.4881 6.4459C13.088 6.3387 12.6767 6.57614 12.5695 6.97623L9.98131 16.6355C9.8741 17.0356 10.1115 17.4468 10.5116 17.5541C10.9117 17.6613 11.323 17.4238 11.4302 17.0237L14.0184 7.36446Z" fill="${_colorToHex(color)}"/>
<path d="M16.0303 8.46967C15.7374 8.17678 15.2626 8.17678 14.9697 8.46967C14.6768 8.76256 14.6768 9.23744 14.9697 9.53033L15.1412 9.7019C15.8229 10.3836 16.2797 10.8426 16.5753 11.2301C16.8577 11.6002 16.9216 11.8157 16.9216 12C16.9216 12.1843 16.8577 12.3998 16.5753 12.7699C16.2797 13.1574 15.8229 13.6164 15.1412 14.2981L14.9697 14.4697C14.6768 14.7626 14.6768 15.2374 14.9697 15.5303C15.2626 15.8232 15.7374 15.8232 16.0303 15.5303L16.2387 15.322C16.874 14.6867 17.4038 14.1569 17.7678 13.6798C18.1521 13.1762 18.4216 12.6441 18.4216 12C18.4216 11.3559 18.1521 10.8238 17.7678 10.3202C17.4038 9.84307 16.874 9.31331 16.2387 8.67801L16.0303 8.46967Z" fill="${_colorToHex(color)}"/>
<path d="M7.96986 8.46967C8.26275 8.17678 8.73762 8.17678 9.03052 8.46967C9.32341 8.76256 9.32341 9.23744 9.03052 9.53033L8.85894 9.7019C8.17729 10.3836 7.72052 10.8426 7.42488 11.2301C7.14245 11.6002 7.07861 11.8157 7.07861 12C7.07861 12.1843 7.14245 12.3998 7.42488 12.7699C7.72052 13.1574 8.17729 13.6164 8.85894 14.2981L9.03052 14.4697C9.32341 14.7626 9.32341 15.2374 9.03052 15.5303C8.73762 15.8232 8.26275 15.8232 7.96986 15.5303L7.76151 15.322C7.12618 14.6867 6.59637 14.1569 6.23235 13.6798C5.84811 13.1762 5.57861 12.6441 5.57861 12C5.57861 11.3559 5.84811 10.8238 6.23235 10.3202C6.59637 9.84307 7.12617 9.31332 7.7615 8.67802L7.96986 8.46967Z" fill="${_colorToHex(color)}"/>
<path fill-rule="evenodd" clip-rule="evenodd" d="M11.9426 1.25C9.63423 1.24999 7.82519 1.24998 6.41371 1.43975C4.96897 1.63399 3.82895 2.03933 2.93414 2.93414C2.03933 3.82895 1.63399 4.96897 1.43975 6.41371C1.24998 7.82519 1.24999 9.63423 1.25 11.9426V12.0574C1.24999 14.3658 1.24998 16.1748 1.43975 17.5863C1.63399 19.031 2.03933 20.1711 2.93414 21.0659C3.82895 21.9607 4.96897 22.366 6.41371 22.5603C7.82519 22.75 9.63423 22.75 11.9426 22.75H12.0574C14.3658 22.75 16.1748 22.75 17.5863 22.5603C19.031 22.366 20.1711 21.9607 21.0659 21.0659C21.9607 20.1711 22.366 19.031 22.5603 17.5863C22.75 16.1748 22.75 14.3658 22.75 12.0574V11.9426C22.75 9.63423 22.75 7.82519 22.5603 6.41371C22.366 4.96897 21.9607 3.82895 21.0659 2.93414C20.1711 2.03933 19.031 1.63399 17.5863 1.43975C16.1748 1.24998 14.3658 1.24999 12.0574 1.25H11.9426ZM3.9948 3.9948C4.56445 3.42514 5.33517 3.09825 6.61358 2.92637C7.91356 2.75159 9.62178 2.75 12 2.75C14.3782 2.75 16.0864 2.75159 17.3864 2.92637C18.6648 3.09825 19.4355 3.42514 20.0052 3.9948C20.5749 4.56445 20.9018 5.33517 21.0736 6.61358C21.2484 7.91356 21.25 9.62178 21.25 12C21.25 14.3782 21.2484 16.0864 21.0736 17.3864C20.9018 18.6648 20.5749 19.4355 20.0052 20.0052C19.4355 20.5749 18.6648 20.9018 17.3864 21.0736C16.0864 21.2484 14.3782 21.25 12 21.25C9.62178 21.25 7.91356 21.2484 6.61358 21.0736C5.33517 20.9018 4.56445 20.5749 3.9948 20.0052C3.42514 19.4355 3.09825 18.6648 2.92637 17.3864C2.75159 16.0864 2.75 14.3782 2.75 12C2.75 9.62178 2.75159 7.91356 2.92637 6.61358C3.09825 5.33517 3.42514 4.56445 3.9948 3.9948Z" fill="${_colorToHex(color)}"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Mic Icon from reicon
class MicCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const MicCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFF64748B),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<g transform="scale(1.33333)">
<rect x="5.75" y="1.75" width="6.5" height="9.5" rx="3.25" ry="3.25" fill="none" stroke="${_colorToHex(color)}" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"></rect>
<path d="M15.25,8c0,3.452-2.798,6.25-6.25,6.25h0c-3.452,0-6.25-2.798-6.25-6.25" fill="none" stroke="${_colorToHex(color)}" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"></path>
<line x1="9" y1="14.25" x2="9" y2="16.25" fill="none" stroke="${_colorToHex(color)}" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5"></line>
</g>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Recent Chat / Double Message Bubbles Icon from reicon
class MessagesCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const MessagesCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFFE500AC),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M22 6.25V11.35C22 12.62 21.58 13.69 20.83 14.43C20.09 15.18 19.02 15.6 17.75 15.6V17.41C17.75 18.09 16.99 18.5 16.43 18.12L15.46 17.48C15.55 17.17 15.59 16.83 15.59 16.47V12.4C15.59 10.36 14.23 9 12.19 9H5.39999C5.25999 9 5.13 9.01002 5 9.02002V6.25C5 3.7 6.7 2 9.25 2H17.75C20.3 2 22 3.7 22 6.25Z" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-miterlimit="10" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M15.59 12.4V16.47C15.59 16.83 15.55 17.17 15.46 17.48C15.09 18.95 13.87 19.87 12.19 19.87H9.47L6.45 21.88C6 22.19 5.39999 21.86 5.39999 21.32V19.87C4.37999 19.87 3.53 19.53 2.94 18.94C2.34 18.34 2 17.49 2 16.47V12.4C2 10.5 3.18 9.19002 5 9.02002C5.13 9.01002 5.25999 9 5.39999 9H12.19C14.23 9 15.59 10.36 15.59 12.4Z" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-miterlimit="10" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Stop / Square Icon
class StopCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const StopCustomIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFFE500AC),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<rect x="3.5" y="3.5" width="17" height="17" rx="4.5" fill="${_colorToHex(color)}"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Subscription / Award Medal Icon from reicon
class SubscriptionCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const SubscriptionCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFFE500AC),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24" fill="none"><path fill-rule="evenodd" clip-rule="evenodd" d="M10.948 1.25H13.052C13.9505 1.24997 14.6997 1.24995 15.2945 1.32991C15.9223 1.41432 16.4891 1.59999 16.9445 2.05546C17.4 2.51093 17.5857 3.07773 17.6701 3.70552C17.7501 4.30031 17.75 5.04953 17.75 5.94801L17.75 7.40438C19.5884 9.00842 20.75 11.3686 20.75 14C20.75 18.8325 16.8325 22.75 12 22.75C7.16751 22.75 3.25 18.8325 3.25 14C3.25 11.3686 4.4116 9.00842 6.25 7.40438L6.25 5.948C6.24997 5.04952 6.24994 4.3003 6.32991 3.70552C6.41432 3.07773 6.59999 2.51093 7.05546 2.05546C7.51093 1.59999 8.07773 1.41432 8.70552 1.32991C9.3003 1.24995 10.0495 1.24997 10.948 1.25ZM7.75 6.34965C9.00837 5.6491 10.4576 5.25 12 5.25C13.5424 5.25 14.9916 5.6491 16.25 6.34965V6C16.25 5.03599 16.2484 4.38843 16.1835 3.90539C16.1214 3.44393 16.0142 3.24644 15.8839 3.11612C15.7536 2.9858 15.5561 2.87858 15.0946 2.81654C14.6116 2.7516 13.964 2.75 13 2.75H11C10.036 2.75 9.38843 2.7516 8.90539 2.81654C8.44393 2.87858 8.24643 2.9858 8.11612 3.11612C7.9858 3.24644 7.87858 3.44393 7.81653 3.90539C7.75159 4.38843 7.75 5.03599 7.75 6V6.34965ZM12 6.75C7.99594 6.75 4.75 9.99594 4.75 14C4.75 18.0041 7.99594 21.25 12 21.25C16.0041 21.25 19.25 18.0041 19.25 14C19.25 9.99594 16.0041 6.75 12 6.75ZM12 12.0345C11.9419 12.1351 11.8772 12.251 11.801 12.3877L11.7027 12.564C11.6958 12.5765 11.6884 12.5901 11.6804 12.6047C11.6019 12.7483 11.4718 12.9861 11.255 13.1507C11.0336 13.3188 10.7673 13.3766 10.6116 13.4104C10.596 13.4138 10.5815 13.4169 10.5683 13.4199L10.3774 13.4631C10.2022 13.5028 10.0595 13.5351 9.9375 13.5658C10.0169 13.6634 10.1199 13.7847 10.254 13.9415L10.3842 14.0937C10.3934 14.1045 10.4035 14.1161 10.4141 14.1284C10.5221 14.2527 10.6963 14.4535 10.7769 14.7126C10.8566 14.9687 10.8291 15.2324 10.8118 15.3988C10.81 15.4154 10.8084 15.431 10.807 15.4456L10.7873 15.6487C10.7691 15.8369 10.7549 15.9872 10.7455 16.1094C10.8497 16.0635 10.9682 16.0089 11.109 15.9441L11.2878 15.8618C11.3001 15.8561 11.3136 15.8498 11.3281 15.8429C11.4716 15.7752 11.7213 15.6575 12 15.6575C12.2787 15.6575 12.5284 15.7752 12.6719 15.8429C12.6864 15.8498 12.6999 15.8561 12.7122 15.8618L12.891 15.9441C13.0318 16.0089 13.1503 16.0635 13.2545 16.1094C13.2451 15.9872 13.2309 15.8369 13.2127 15.6487L13.193 15.4456C13.1916 15.4311 13.19 15.4154 13.1882 15.3988C13.1709 15.2324 13.1434 14.9687 13.2231 14.7126C13.3037 14.4535 13.4779 14.2527 13.5859 14.1284C13.5965 14.1161 13.6066 14.1045 13.6158 14.0937L13.746 13.9415C13.8801 13.7847 13.9831 13.6634 14.0625 13.5658C13.9405 13.5351 13.7978 13.5028 13.6226 13.4631L13.4317 13.4199C13.4185 13.4169 13.404 13.4138 13.3884 13.4104C13.2327 13.3766 12.9664 13.3188 12.745 13.1507C12.5282 12.9861 12.3981 12.7483 12.3196 12.6047C12.3116 12.5901 12.3042 12.5765 12.2973 12.564L12.199 12.3877C12.1228 12.251 12.0581 12.1351 12 12.0345ZM11.0135 10.7996C11.1857 10.5748 11.4983 10.25 12 10.25C12.5017 10.25 12.8143 10.5748 12.9865 10.7996C13.1508 11.0142 13.3163 11.3112 13.486 11.6158C13.4937 11.6296 13.5014 11.6435 13.5091 11.6573L13.6075 11.8337C13.6303 11.8746 13.6482 11.9068 13.6639 11.9343C13.6912 11.9407 13.723 11.9479 13.7627 11.9569L13.9536 12.0001C13.9693 12.0036 13.9849 12.0072 14.0006 12.0107C14.3284 12.0848 14.6542 12.1584 14.9042 12.257C15.1804 12.3658 15.5547 12.5777 15.6989 13.0416C15.8407 13.4973 15.6618 13.8834 15.5056 14.1315C15.3611 14.3611 15.1414 14.6179 14.9165 14.8808C14.9063 14.8926 14.8961 14.9045 14.886 14.9164L14.7558 15.0686C14.7213 15.1089 14.6953 15.1394 14.6735 15.1657C14.6764 15.202 14.6805 15.2443 14.686 15.3009L14.7057 15.504C14.7072 15.5195 14.7087 15.5349 14.7102 15.5504C14.7444 15.9023 14.7774 16.2424 14.7653 16.5145C14.7526 16.7997 14.6841 17.2315 14.2969 17.5254C13.8975 17.8286 13.4564 17.7626 13.1767 17.6824C12.9189 17.6086 12.6144 17.4682 12.3077 17.3269C12.293 17.3201 12.2783 17.3134 12.2636 17.3066L12.0849 17.2243C12.0514 17.2089 12.024 17.1963 12 17.1854C11.976 17.1963 11.9486 17.2089 11.9151 17.2243L11.7364 17.3066C11.7217 17.3134 11.707 17.3201 11.6923 17.3269C11.3856 17.4682 11.081 17.6086 10.8233 17.6824C10.5436 17.7626 10.1025 17.8286 9.70306 17.5254C9.31589 17.2315 9.24743 16.7997 9.23473 16.5145C9.22261 16.2424 9.25563 15.9023 9.28981 15.5504C9.29131 15.5349 9.29281 15.5195 9.29432 15.504L9.31399 15.3009C9.31948 15.2443 9.32356 15.202 9.32655 15.1657C9.30465 15.1394 9.27866 15.1089 9.24418 15.0686L9.11403 14.9164C9.10385 14.9045 9.09367 14.8926 9.08351 14.8807C8.85859 14.6179 8.63891 14.3611 8.49436 14.1315C8.33817 13.8834 8.15934 13.4973 8.30105 13.0416C8.44532 12.5777 8.81962 12.3658 9.09576 12.257C9.34584 12.1584 9.67163 12.0848 9.99943 12.0107C10.0151 12.0072 10.0307 12.0036 10.0463 12.0001L10.2373 11.9569C10.277 11.9479 10.3088 11.9407 10.3361 11.9343C10.3518 11.9068 10.3697 11.8746 10.3925 11.8337L10.4909 11.6573C10.4986 11.6435 10.5063 11.6296 10.514 11.6158C10.6837 11.3112 10.8492 11.0142 11.0135 10.7996Z" fill="${_colorToHex(color)}"/></svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Arrow Back Icon from reicon
class ArrowBackCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const ArrowBackCustomIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFF040404),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24" fill="none"><path fill-rule="evenodd" clip-rule="evenodd" d="M10.5303 5.46967C10.8232 5.76256 10.8232 6.23744 10.5303 6.53033L5.81066 11.25H20C20.4142 11.25 20.75 11.5858 20.75 12C20.75 12.4142 20.4142 12.75 20 12.75H5.81066L10.5303 17.4697C10.8232 17.7626 10.8232 18.2374 10.5303 18.5303C10.2374 18.8232 9.76256 18.8232 9.46967 18.5303L3.46967 12.5303C3.17678 12.2374 3.17678 11.7626 3.46967 11.4697L9.46967 5.46967C9.76256 5.17678 10.2374 5.17678 10.5303 5.46967Z" fill="${_colorToHex(color)}"/></svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Trash / Delete Icon from reicon
class TrashCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const TrashCustomIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFFF43F5E),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg width="$size" height="$size" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M21 5.98C17.67 5.65 14.32 5.48 10.98 5.48C9 5.48 7.02 5.58 5.04 5.78L3 5.98" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M8.5 4.97L8.72 3.66C8.88 2.71 9 2 10.69 2H13.31C15 2 15.13 2.75 15.28 3.67L15.5 4.97" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M18.85 9.14L18.2 19.21C18.09 20.78 18 22 15.21 22H8.79C6 22 5.91 20.78 5.8 19.21L5.15 9.14" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M10.33 16.5H13.66" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M9.5 12.5H14.5" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"/>
</svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Copy Icon from user SVG
class CopyCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const CopyCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFFE500AC),
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24" fill="none"><path d="M16 12.9V17.1C16 20.6 14.6 22 11.1 22H6.9C3.4 22 2 20.6 2 17.1V12.9C2 9.4 3.4 8 6.9 8H11.1C14.6 8 16 9.4 16 12.9Z" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"></path><path d="M22 6.9V11.1C22 14.6 20.6 16 17.1 16H16V12.9C16 9.4 14.6 8 11.1 8H8V6.9C8 3.4 9.4 2 12.9 2H17.1C20.6 2 22 3.4 22 6.9Z" stroke="${_colorToHex(color)}" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"></path></svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Like / Thumbs Up Icon from user SVG
class LikeCustomIcon extends StatelessWidget {
  final double size;
  final Color color;
  final bool isLiked;

  const LikeCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFFE500AC),
    this.isLiked = false,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24" fill="none"><path fill-rule="evenodd" clip-rule="evenodd" d="M7.40475 9.30402L11.6004 2.05704C11.8897 1.55741 12.4237 1.25037 13.001 1.25171C14.7775 1.25142 16.1478 2.81612 15.913 4.5773L15.3566 8.7494H17.7236C18.5366 8.74939 19.1959 8.74938 19.7236 8.7956C20.2651 8.84304 20.7517 8.94426 21.1855 9.20018C21.8557 9.59552 22.3618 10.2182 22.6118 10.9549C22.7737 11.4319 22.7733 11.9289 22.7091 12.4687C22.6465 12.9947 22.5118 13.64 22.3456 14.4359L21.6587 17.7264C21.4979 18.4967 21.3688 19.1152 21.2257 19.6133C21.0783 20.1265 20.903 20.5621 20.6257 20.9543C20.1763 21.59 19.561 22.09 18.8468 22.3998C18.4062 22.591 17.944 22.6735 17.4114 22.7128C16.8946 22.7509 16.2629 22.7507 15.4759 22.7505L14.7116 22.7503C13.3636 22.7501 12.6111 22.7499 11.8696 22.646C11.2113 22.5537 10.563 22.4006 9.93305 22.1886C9.28427 21.9702 8.66609 21.6702 7.64352 21.1597C7.61033 21.2824 7.56562 21.4038 7.50477 21.5232C7.28905 21.9466 6.94485 22.2908 6.52148 22.5065C6.2377 22.6511 5.94278 22.7046 5.64627 22.7288C5.36535 22.7517 5.02428 22.7517 4.62893 22.7517H4.37108C3.97572 22.7517 3.63466 22.7517 3.35373 22.7288C3.05722 22.7046 2.76231 22.6511 2.47852 22.5065C2.05516 22.2908 1.71095 21.9466 1.49524 21.5232C1.35064 21.2394 1.29715 20.9445 1.27293 20.648C1.24998 20.3671 1.24999 20.026 1.25 19.6306V11.3728C1.24999 10.9775 1.24998 10.6364 1.27293 10.3554C1.29715 10.0589 1.35064 9.76402 1.49524 9.48023C1.71095 9.05687 2.05516 8.71266 2.47852 8.49695C2.76231 8.35235 3.05722 8.29886 3.35373 8.27464C3.63466 8.25168 3.97573 8.2517 4.37109 8.2517H4.62891C5.02427 8.2517 5.36534 8.25168 5.64627 8.27464C5.94278 8.29886 6.2377 8.35235 6.52148 8.49695C6.88445 8.68189 7.18923 8.96128 7.40475 9.30402ZM12.8985 2.8086C12.919 2.77327 12.9568 2.75158 12.9976 2.75171L13 2.00171L13.0005 2.75171C13.8702 2.75115 14.5411 3.517 14.4261 4.37903L13.7566 9.40026C13.728 9.61456 13.7933 9.83077 13.9357 9.99343C14.0781 10.1561 14.2838 10.2494 14.5 10.2494H17.6887C18.5449 10.2494 19.1383 10.2501 19.5927 10.2899C20.0408 10.3291 20.2694 10.4013 20.4234 10.4921C20.7842 10.705 21.0567 11.0403 21.1914 11.437C21.2488 11.6063 21.2727 11.8448 21.2196 12.2915C21.1657 12.7444 21.0451 13.3254 20.8701 14.1636L20.1962 17.3917C20.0282 18.1967 19.9099 18.7607 19.784 19.1992C19.6607 19.6287 19.5433 19.887 19.4009 20.0884C19.1101 20.4997 18.7119 20.8233 18.2498 21.0237C18.0236 21.1219 17.7467 21.184 17.3011 21.2168C16.8461 21.2504 16.2698 21.2507 15.4474 21.2505L14.7753 21.2504C13.3473 21.25 12.7038 21.2482 12.0778 21.1605C11.5114 21.0811 10.9536 20.9493 10.4115 20.7669C9.81242 20.5653 9.23605 20.279 7.95886 19.6404L7.75 19.5359V11.7014L12.8985 2.8086ZM6.25 11.4985V11.4017C6.25 10.9693 6.24942 10.6901 6.23206 10.4776C6.21541 10.2738 6.18715 10.1983 6.16826 10.1612C6.09635 10.0201 5.98162 9.90536 5.84049 9.83346C5.80341 9.81456 5.72787 9.7863 5.52413 9.76966C5.31162 9.75229 5.03242 9.75171 4.6 9.75171H4.4C3.96759 9.75171 3.68838 9.75229 3.47588 9.76966C3.27213 9.7863 3.19659 9.81456 3.15951 9.83346C3.01839 9.90536 2.90365 10.0201 2.83175 10.1612C2.81285 10.1983 2.78459 10.2738 2.76795 10.4776C2.75059 10.6901 2.75 10.9693 2.75 11.4017V19.6017C2.75 20.0341 2.75059 20.3133 2.76795 20.5258C2.78459 20.7296 2.81285 20.8051 2.83175 20.8422C2.90365 20.9833 3.01839 21.0981 3.15951 21.17C3.19659 21.1889 3.27213 21.2171 3.47588 21.2338C3.68838 21.2511 3.96759 21.2517 4.4 21.2517H4.6C5.03242 21.2517 5.31162 21.2511 5.52413 21.2338C5.72787 21.2171 5.80341 21.1889 5.84049 21.17C5.98162 21.0981 6.09635 20.9833 6.16826 20.8422C6.18715 20.8051 6.21541 20.7296 6.23206 20.5258C6.24897 20.3188 6.24996 20.0484 6.25 19.6347V11.5C6.25 11.4995 6.25 11.499 6.25 11.4985Z" fill="${_colorToHex(color)}"/></svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Speaker / Audio Icon from user SVG
class SpeakerCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const SpeakerCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFFE500AC),
  });

  @override
  Widget build(BuildContext context) {
    final hexColor = _colorToHex(color);
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24" fill="none"><path d="M2 10V14C2 16 3 17 5 17H6.43C6.8 17 7.17 17.11 7.49 17.3L10.41 19.13C12.93 20.71 15 19.56 15 16.59V7.41003C15 4.43003 12.93 3.29003 10.41 4.87003L7.49 6.70003C7.17 6.89003 6.8 7.00003 6.43 7.00003H5C3 7.00003 2 8.00003 2 10Z" stroke="$hexColor" stroke-width="1.5"></path><path d="M18 8C19.78 10.37 19.78 13.63 18 16" stroke="$hexColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"></path><path d="M19.83 5.5C22.72 9.35 22.72 14.65 19.83 18.5" stroke="$hexColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"></path></svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Regenerate / Refresh Icon from user SVG
class RegenerateCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const RegenerateCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFFE500AC),
  });

  @override
  Widget build(BuildContext context) {
    final hexColor = _colorToHex(color);
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24" fill="none"><path d="M17.5496 4.59896C16.0037 3.43778 14.0832 2.75 12 2.75C6.89136 2.75 2.75 6.89137 2.75 12C2.75 17.1086 6.89136 21.25 12 21.25C16.1407 21.25 19.6478 18.5288 20.8267 14.7753C20.9508 14.3801 21.3718 14.1603 21.7669 14.2845C22.1621 14.4086 22.3819 14.8296 22.2577 15.2247C20.8881 19.5854 16.8146 22.75 12 22.75C6.06294 22.75 1.25 17.9371 1.25 12C1.25 6.06294 6.06294 1.25 12 1.25C14.4192 1.25 16.6537 2.05002 18.4505 3.39961C19.1955 3.95925 19.9847 4.75246 20.6497 5.52046C20.8599 5.76322 21.062 6.00856 21.25 6.24857V2.5C21.25 2.08579 21.5858 1.75 22 1.75C22.4142 1.75 22.75 2.08579 22.75 2.5V8C22.75 8.41421 22.4142 8.75 22 8.75H21.5575C21.5477 8.75019 21.538 8.75019 21.5282 8.75H16.5C16.0858 8.75 15.75 8.41421 15.75 8C15.75 7.58579 16.0858 7.25 16.5 7.25H20.1286C19.9443 7.01164 19.738 6.75904 19.5157 6.50232C18.8883 5.77778 18.1775 5.07064 17.5496 4.59896Z" fill="$hexColor"></path></svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}
class BarcodeCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const BarcodeCustomIcon({
    super.key,
    this.size = 24,
    this.color = const Color(0xFFE500AC),
  });

  @override
  Widget build(BuildContext context) {
    final hexColor = _colorToHex(color);
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24" fill="none"><path d="M5.12911 5.29493C5 5.47689 5 5.73459 5 6.25C5 6.76541 5 7.02311 5.12911 7.20507C5.17467 7.26928 5.23073 7.32534 5.29493 7.37089C5.47689 7.5 5.73459 7.5 6.25 7.5C6.76541 7.5 7.02311 7.5 7.20507 7.37089C7.26928 7.32534 7.32534 7.26928 7.37089 7.20507C7.5 7.02311 7.5 6.76541 7.5 6.25C7.5 5.73459 7.5 5.47689 7.37089 5.29493C7.32534 5.23073 7.26928 5.17467 7.20507 5.12911C7.02311 5 6.76541 5 6.25 5C5.73459 5 5.47689 5 5.29493 5.12911C5.23073 5.17467 5.17467 5.23073 5.12911 5.29493Z" fill="$hexColor"></path><path fill-rule="evenodd" clip-rule="evenodd" d="M8.70415 1.29021C9.14651 1.33227 9.55876 1.42353 9.93687 1.65524C10.3069 1.88199 10.618 2.1931 10.8448 2.56313C11.0765 2.94125 11.1677 3.35349 11.2098 3.79585C11.25 4.21899 11.25 4.73995 11.25 5.36422L11.25 6.552C11.25 7.45046 11.2501 8.19971 11.1701 8.79448C11.0857 9.42228 10.9 9.98908 10.4445 10.4445C9.98908 10.9 9.42228 11.0857 8.79448 11.1701C8.19971 11.2501 7.4505 11.25 6.55203 11.25L5.3643 11.25C4.74004 11.25 4.21899 11.25 3.79585 11.2098C3.35349 11.1677 2.94125 11.0765 2.56313 10.8448C2.1931 10.618 1.88199 10.3069 1.65524 9.93687C1.42353 9.55876 1.33227 9.14651 1.29021 8.70415C1.24997 8.281 1.24999 7.76 1.25 7.13571V7.06235C1.24999 6.11229 1.24998 5.34606 1.30863 4.72927C1.36911 4.09318 1.49721 3.53898 1.8026 3.04063C2.11181 2.53605 2.53605 2.11181 3.04063 1.8026C3.53898 1.49721 4.09318 1.36911 4.72927 1.30863C5.34607 1.24998 6.11227 1.24999 7.06233 1.25H7.13569C7.75999 1.24999 8.281 1.24997 8.70415 1.29021ZM8.56217 2.78347C8.21845 2.75079 7.76921 2.75 7.1 2.75C6.10345 2.75 5.4087 2.75079 4.87125 2.80189C4.34496 2.85193 4.04744 2.94487 3.82438 3.08156C3.52163 3.26709 3.26709 3.52163 3.08156 3.82438C2.94487 4.04744 2.85193 4.34496 2.80189 4.87125C2.75079 5.4087 2.75 6.10345 2.75 7.1C2.75 7.76921 2.75079 8.21845 2.78347 8.56217C2.81509 8.89473 2.87119 9.0503 2.9342 9.15312C3.03727 9.32132 3.17868 9.46273 3.34688 9.5658C3.4497 9.62881 3.60527 9.68491 3.93783 9.71653C4.28155 9.74921 4.73079 9.75 5.4 9.75H6.5C7.46401 9.75 8.11157 9.74841 8.59461 9.68347C9.05607 9.62142 9.25357 9.5142 9.38389 9.38389C9.5142 9.25357 9.62142 9.05607 9.68347 8.59461C9.74841 8.11157 9.75 7.46401 9.75 6.5V5.4C9.75 4.73079 9.74921 4.28155 9.71653 3.93783C9.68491 3.60527 9.62881 3.4497 9.5658 3.34688C9.46273 3.17868 9.32132 3.03727 9.15312 2.9342C9.0503 2.87119 8.89473 2.81509 8.56217 2.78347Z" fill="$hexColor"></path><path d="M16.6291 5.29493C16.5 5.47689 16.5 5.73459 16.5 6.25C16.5 6.76541 16.5 7.02311 16.6291 7.20507C16.6747 7.26928 16.7307 7.32534 16.7949 7.37089C16.9769 7.5 17.2346 7.5 17.75 7.5C18.2654 7.5 18.5231 7.5 18.7051 7.37089C18.7693 7.32534 18.8253 7.26928 18.8709 7.20507C19 7.02311 19 6.76541 19 6.25C19 5.73459 19 5.47689 18.8709 5.29493C18.8253 5.23073 18.7693 5.17467 18.7051 5.12911C18.5231 5 18.2654 5 17.75 5C17.2346 5 16.9769 5 16.7949 5.12911C16.7307 5.17467 16.6747 5.23073 16.6291 5.29493Z" fill="$hexColor"></path><path fill-rule="evenodd" clip-rule="evenodd" d="M16.8643 1.25H16.9377C17.8877 1.24999 18.6539 1.24998 19.2707 1.30863C19.9068 1.36911 20.461 1.49721 20.9594 1.8026C21.464 2.11181 21.8882 2.53605 22.1974 3.04063C22.5028 3.53898 22.6309 4.09318 22.6914 4.72927C22.75 5.34607 22.75 6.11227 22.75 7.06234V7.1357C22.75 7.76 22.75 8.281 22.7098 8.70415C22.6677 9.14651 22.5765 9.55876 22.3448 9.93687C22.118 10.3069 21.8069 10.618 21.4369 10.8448C21.0588 11.0765 20.6465 11.1677 20.2042 11.2098C19.781 11.25 19.2601 11.25 18.6359 11.25L17.448 11.25C16.5495 11.25 15.8003 11.2501 15.2055 11.1701C14.5777 11.0857 14.0109 10.9 13.5555 10.4445C13.1 9.98908 12.9143 9.42228 12.8299 8.79448C12.7499 8.1997 12.75 7.45048 12.75 6.552V5.36431C12.75 4.74001 12.75 4.21901 12.7902 3.79585C12.8323 3.35349 12.9235 2.94125 13.1552 2.56313C13.382 2.1931 13.6931 1.88199 14.0631 1.65524C14.4412 1.42353 14.8535 1.33227 15.2959 1.29021C15.719 1.24997 16.24 1.24999 16.8643 1.25ZM15.4378 2.78347C15.1053 2.81509 14.9497 2.87119 14.8469 2.9342C14.6787 3.03727 14.5373 3.17868 14.4342 3.34688C14.3712 3.4497 14.3151 3.60527 14.2835 3.93783C14.2508 4.28155 14.25 4.73079 14.25 5.4V6.5C14.25 7.46401 14.2516 8.11157 14.3165 8.59461C14.3786 9.05607 14.4858 9.25357 14.6161 9.38389C14.7464 9.5142 14.9439 9.62142 15.4054 9.68347C15.8884 9.74841 16.536 9.75 17.5 9.75H18.6C19.2692 9.75 19.7184 9.74921 20.0622 9.71653C20.3947 9.68491 20.5503 9.62881 20.6531 9.5658C20.8213 9.46273 20.9627 9.32132 21.0658 9.15312C21.1288 9.0503 21.1849 8.89473 21.2165 8.56217C21.2492 8.21845 21.25 7.76921 21.25 7.1C21.25 6.10345 21.2492 5.4087 21.1981 4.87125C21.1481 4.34496 21.0551 4.04744 20.9184 3.82438C20.7329 3.52163 20.4784 3.26709 20.1756 3.08156C19.9526 2.94487 19.655 2.85193 19.1288 2.80189C18.5913 2.75079 17.8966 2.75 16.9 2.75C16.2308 2.75 15.7816 2.75079 15.4378 2.78347Z" fill="$hexColor"></path><path d="M5 17.75C5 17.2346 5 16.9769 5.12911 16.7949C5.17467 16.7307 5.23073 16.6747 5.29493 16.6291C5.47689 16.5 5.73459 16.5 6.25 16.5C6.76541 16.5 7.02311 16.5 7.20507 16.6291C7.26928 16.6747 7.32534 16.7307 7.37089 16.7949C7.5 16.9769 7.5 17.2346 7.5 17.75C7.5 18.2654 7.5 18.5231 7.37089 18.7051C7.32534 18.7693 7.26928 18.8253 7.20507 18.8709C7.02311 19 6.76541 19 6.25 19C5.73459 19 5.47689 19 5.29493 18.8709C5.23073 18.8253 5.17467 18.7693 5.12911 18.7051C5 18.5231 5 18.2654 5 17.75Z" fill="$hexColor"></path><path fill-rule="evenodd" clip-rule="evenodd" d="M8.79448 12.8299C9.42228 12.9143 9.98908 13.1 10.4445 13.5555C10.9 14.0109 11.0857 14.5777 11.1701 15.2055C11.2501 15.8003 11.25 16.5495 11.25 17.448L11.25 18.6357C11.25 19.2599 11.25 19.781 11.2098 20.2042C11.1677 20.6465 11.0765 21.0588 10.8448 21.4369C10.618 21.8069 10.3069 22.118 9.93687 22.3448C9.55876 22.5765 9.14651 22.6677 8.70415 22.7098C8.281 22.75 7.76 22.75 7.1357 22.75H7.06234C6.11227 22.75 5.34607 22.75 4.72927 22.6914C4.09318 22.6309 3.53898 22.5028 3.04063 22.1974C2.53605 21.8882 2.11181 21.464 1.8026 20.9594C1.49721 20.461 1.36911 19.9068 1.30863 19.2707C1.24998 18.6539 1.24999 17.8877 1.25 16.9377V16.8643C1.24999 16.24 1.24997 15.719 1.29021 15.2959C1.33227 14.8535 1.42353 14.4412 1.65524 14.0631C1.88199 13.6931 2.1931 13.382 2.56313 13.1552C2.94125 12.9235 3.35349 12.8323 3.79585 12.7902C4.21901 12.75 4.74001 12.75 5.36431 12.75H6.552C7.45048 12.75 8.1997 12.7499 8.79448 12.8299ZM8.59461 14.3165C8.11157 14.2516 7.46401 14.25 6.5 14.25H5.4C4.73079 14.25 4.28155 14.2508 3.93783 14.2835C3.60527 14.3151 3.4497 14.3712 3.34688 14.4342C3.17868 14.5373 3.03727 14.6787 2.9342 14.8469C2.87119 14.9497 2.81509 15.1053 2.78347 15.4378C2.75079 15.7816 2.75 16.2308 2.75 16.9C2.75 17.8966 2.75079 18.5913 2.80189 19.1288C2.85193 19.655 2.94487 19.9526 3.08156 20.1756C3.26709 20.4784 3.52163 20.7329 3.82438 20.9184C4.04744 21.0551 4.34496 21.1481 4.87125 21.1981C5.4087 21.2492 6.10345 21.25 7.1 21.25C7.76921 21.25 8.21845 21.2492 8.56217 21.2165C8.89473 21.1849 9.0503 21.1288 9.15312 21.0658C9.32132 20.9627 9.46273 20.8213 9.5658 20.6531C9.62881 20.5503 9.68491 20.3947 9.71653 20.0622C9.74921 19.7184 9.75 19.2692 9.75 18.6V17.5C9.75 16.536 9.74841 15.8884 9.68347 15.4054C9.62142 14.9439 9.5142 14.7464 9.38389 14.6161C9.25357 14.4858 9.05607 14.3786 8.59461 14.3165Z" fill="$hexColor"></path><path d="M16.9617 12.75L19 12.75V14.25H17C16.2822 14.25 15.8002 14.2509 15.4328 14.2883C15.078 14.3244 14.914 14.3882 14.8055 14.4607C14.6691 14.5519 14.5519 14.6691 14.4607 14.8055C14.3882 14.914 14.3244 15.078 14.2883 15.4328C14.2509 15.8002 14.25 16.2822 14.25 17H12.75L12.75 16.9617C12.75 16.2921 12.75 15.7333 12.796 15.281C12.8442 14.8075 12.9489 14.3682 13.2135 13.9722C13.4141 13.6719 13.6719 13.4141 13.9722 13.2135C14.3682 12.9489 14.8075 12.8442 15.281 12.796C15.7333 12.75 16.2921 12.75 16.9617 12.75Z" fill="$hexColor"></path><path d="M12.75 22V19H14.25V22C14.25 22.4142 13.9142 22.75 13.5 22.75C13.0858 22.75 12.75 22.4142 12.75 22Z" fill="$hexColor"></path><path d="M22.75 13.5C22.75 13.0858 22.4142 12.75 22 12.75C21.5858 12.75 21.25 13.0858 21.25 13.5V17H22.75V13.5Z" fill="$hexColor"></path><path d="M21.25 19C21.25 19.4762 21.2496 19.7958 21.2327 20.0433C21.2163 20.284 21.1868 20.4012 21.1549 20.4784C21.028 20.7846 20.7846 21.028 20.4784 21.1549C20.4012 21.1868 20.284 21.2163 20.0433 21.2327C19.7958 21.2496 19.4762 21.25 19 21.25H17V22.75H19.0253C19.4697 22.75 19.8408 22.75 20.1454 22.7292C20.4625 22.7076 20.762 22.661 21.0524 22.5407C21.7262 22.2616 22.2616 21.7262 22.5407 21.0524C22.661 20.762 22.7076 20.4625 22.7292 20.1454C22.75 19.8408 22.75 19.4698 22.75 19.0253V19H21.25Z" fill="$hexColor"></path><path d="M16.1685 16.4444C16 16.6967 16 17.0478 16 17.75C16 18.4522 16 18.8033 16.1685 19.0556C16.2415 19.1648 16.3352 19.2585 16.4444 19.3315C16.6967 19.5 17.0478 19.5 17.75 19.5C18.4522 19.5 18.8033 19.5 19.0556 19.3315C19.1648 19.2585 19.2585 19.1648 19.3315 19.0556C19.5 18.8033 19.5 18.4522 19.5 17.75C19.5 17.0478 19.5 16.6967 19.3315 16.4444C19.2585 16.3352 19.1648 16.2415 19.0556 16.1685C18.8033 16 18.4522 16 17.75 16C17.0478 16 16.6967 16 16.4444 16.1685C16.3352 16.2415 16.2415 16.3352 16.1685 16.4444Z" fill="$hexColor"></path></svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

/// Custom Plus Icon from user SVG
class PlusCustomIcon extends StatelessWidget {
  final double size;
  final Color color;

  const PlusCustomIcon({
    super.key,
    this.size = 20,
    this.color = const Color(0xFF64748B),
  });

  @override
  Widget build(BuildContext context) {
    final hexColor = _colorToHex(color);
    return SvgPicture.string(
      '''<svg xmlns="http://www.w3.org/2000/svg" width="$size" height="$size" viewBox="0 0 24 24" fill="none"><path d="M11.25 20C11.25 20.4142 11.5858 20.75 12 20.75C12.4142 20.75 12.75 20.4142 12.75 20V12.75H20C20.4142 12.75 20.75 12.4142 20.75 12C20.75 11.5858 20.4142 11.25 20 11.25H12.75V4C12.75 3.58579 12.4142 3.25 12 3.25C11.5858 3.25 11.25 3.58579 11.25 4V11.25H4C3.58579 11.25 3.25 11.5858 3.25 12C3.25 12.4142 3.58579 12.75 4 12.75H11.25V20Z" fill="$hexColor"></path></svg>''',
      width: size,
      height: size,
    );
  }

  static String _colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2)}';
  }
}

