import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../theme/app_theme.dart';
import '../models/user_profile.dart';
import '../services/locale_service.dart';
import '../widgets/gradient_background.dart';
import 'chat_screen.dart';

class VoiceSttScreen extends StatefulWidget {
  final UserProfile userProfile;

  const VoiceSttScreen({
    super.key,
    required this.userProfile,
  });

  @override
  State<VoiceSttScreen> createState() => _VoiceSttScreenState();
}

class _VoiceSttScreenState extends State<VoiceSttScreen>
    with TickerProviderStateMixin {
  late final stt.SpeechToText _speechToText = stt.SpeechToText();
  bool _speechEnabled = false;
  bool _isListening = false;
  String _recognizedText = '';

  final ValueNotifier<double> _soundLevelNotifier = ValueNotifier<double>(0.0);

  late AnimationController _orbAnimController;
  late AnimationController _rippleAnimController;
  Timer? _soundDecayTimer;

  @override
  void initState() {
    super.initState();

    _orbAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();

    _rippleAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();

    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      _speechEnabled = await _speechToText.initialize(
        onError: (e) {
          debugPrint('STT Error: $e');
          if (mounted) setState(() => _isListening = false);
        },
        onStatus: (status) {
          debugPrint('STT Status: $status');
          if (status == 'done' || status == 'notListening') {
            if (mounted) setState(() => _isListening = false);
          }
        },
      );
      if (mounted) {
        setState(() {});
        _startListening();
      }
    } catch (e) {
      debugPrint('Speech init failed: $e');
    }
  }

  void _startListening() async {
    if (!_speechEnabled) {
      final initialized = await _speechToText.initialize();
      if (!initialized) return;
      _speechEnabled = true;
    }

    HapticFeedback.mediumImpact();
    setState(() {
      _isListening = true;
    });
    _soundLevelNotifier.value = 0.2;

    try {
      await _speechToText.listen(
        onResult: (result) {
          if (mounted && result.recognizedWords != _recognizedText) {
            setState(() {
              _recognizedText = result.recognizedWords;
            });
          }
        },
        onSoundLevelChange: (level) {
          if (_isListening) {
            final normalized = ((level + 10) / 20).clamp(0.0, 1.0);
            _soundLevelNotifier.value =
                math.max(_soundLevelNotifier.value * 0.7 + normalized * 0.3, 0.15);
          }
        },
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.dictation,
          cancelOnError: false,
          partialResults: true,
        ),
      );
    } catch (e) {
      debugPrint('Error starting listening: $e');
      if (mounted) setState(() => _isListening = false);
    }

    _soundDecayTimer?.cancel();
    _soundDecayTimer = Timer.periodic(const Duration(milliseconds: 80), (_) {
      if (!_isListening && _soundLevelNotifier.value > 0.0) {
        _soundLevelNotifier.value =
            math.max(0.0, _soundLevelNotifier.value - 0.08);
      }
    });
  }

  void _stopListening() async {
    HapticFeedback.lightImpact();
    try {
      await _speechToText.stop();
    } catch (_) {}
    if (mounted) {
      setState(() {
        _isListening = false;
      });
      _soundLevelNotifier.value = 0.0;
    }
  }

  void _toggleListening() {
    if (_isListening) {
      _stopListening();
    } else {
      _startListening();
    }
  }

  void _submitToChat() {
    _stopListening();
    HapticFeedback.lightImpact();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (ctx) => ChatScreen(
          userProfile: widget.userProfile,
          isNewChat: true,
          initialPrompt: _recognizedText.trim().isNotEmpty
              ? _recognizedText.trim()
              : null,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _soundDecayTimer?.cancel();
    _orbAnimController.dispose();
    _rippleAnimController.dispose();
    _soundLevelNotifier.dispose();
    try {
      _speechToText.stop();
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final isIndo = LocaleService().isIndonesian;

    final defaultPlaceholder = isIndo
        ? 'Hai, ceritakan apa yang ingin kamu tanyakan hari ini?\nSaya siap mendengarkan!'
        : "Hey, could you tell me what's on your mind?\nI'm curious to know!";

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GradientBackground(
        child: SafeArea(
          top: false,
          bottom: true,
          child: Column(
            children: [
              // Top Navigation Bar
              Container(
                padding: EdgeInsets.only(
                  top: math.max(topPadding, 16.0) + 8.0,
                  left: 20,
                  right: 20,
                  bottom: 8.0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Back button
                    _buildCircleButton(
                      icon: LucideIcons.arrowLeft,
                      onTap: () => Navigator.pop(context),
                    ),

                    // More options button
                    _buildCircleButton(
                      icon: LucideIcons.ellipsis,
                      onTap: () {
                        HapticFeedback.selectionClick();
                      },
                    ),
                  ],
                ),
              ),

              const Spacer(flex: 1),

              // Fixed Size Container for Glowing AI Orb (Eliminates layout shifting)
              SizedBox(
                width: 240,
                height: 240,
                child: Center(
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _orbAnimController,
                      _soundLevelNotifier,
                    ]),
                    builder: (context, child) {
                      final sound = _soundLevelNotifier.value;
                      final pulseScale = 1.0 + (sound * 0.12);
                      return Transform.scale(
                        scale: pulseScale,
                        child: CustomPaint(
                          size: const Size(220, 220),
                          painter: GlowingAiOrbPainter(
                            progress: _orbAnimController.value,
                            audioLevel: sound,
                            isListening: _isListening,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Live Transcribed Text / Prompt Display (Stable Container)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  _recognizedText.trim().isNotEmpty
                      ? _recognizedText.trim()
                      : defaultPlaceholder,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: _recognizedText.trim().isNotEmpty
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: _recognizedText.trim().isNotEmpty
                        ? const Color(0xFF1E293B)
                        : const Color(0xFF334155),
                    height: 1.35,
                    letterSpacing: -0.3,
                  ),
                ),
              ),

              const Spacer(flex: 2),

              // Bottom Controls (Keyboard, Stable Mic, Close)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Keyboard Button (Switch to text mode)
                    _buildActionCircle(
                      icon: LucideIcons.keyboard,
                      size: 52,
                      iconSize: 22,
                      onTap: _submitToChat,
                    ),

                    // Center Mic Button with fixed bounding box (prevents wobbling)
                    SizedBox(
                      width: 120,
                      height: 120,
                      child: GestureDetector(
                        onTap: _toggleListening,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            // Ripple ring 1
                            AnimatedBuilder(
                              animation: _rippleAnimController,
                              builder: (context, _) {
                                if (!_isListening) return const SizedBox.shrink();
                                final val = _rippleAnimController.value;
                                return Container(
                                  width: 82 + (val * 38),
                                  height: 82 + (val * 38),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFE500AC)
                                          .withValues(alpha: (1.0 - val) * 0.35),
                                      width: 1.5,
                                    ),
                                  ),
                                );
                              },
                            ),

                            // Outer soft pink background circle
                            Container(
                              width: 88,
                              height: 88,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFFFE6FA).withValues(alpha: 0.7),
                              ),
                            ),

                            // Center main mic container
                            Container(
                              width: 70,
                              height: 70,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: const Color(0xFFFDEAF8),
                                border: Border.all(
                                  color: const Color(0xFFFFD1F4),
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFE500AC)
                                        .withValues(alpha: _isListening ? 0.22 : 0.08),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Icon(
                                  _isListening
                                      ? LucideIcons.mic
                                      : LucideIcons.micOff,
                                  size: 28,
                                  color: const Color(0xFFE500AC),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Dynamic Right Button: Arrow Up (Send) when text is spoken, X (Close) when empty
                    _buildDynamicRightButton(
                      hasText: _recognizedText.trim().isNotEmpty,
                      onSend: _submitToChat,
                      onClose: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 36),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            icon,
            size: 20,
            color: const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }

  Widget _buildDynamicRightButton({
    required bool hasText,
    required VoidCallback onSend,
    required VoidCallback onClose,
  }) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 250),
      transitionBuilder: (child, animation) {
        return ScaleTransition(
          scale: animation,
          child: child,
        );
      },
      child: hasText
          ? InkWell(
              key: const ValueKey('send_button'),
              onTap: onSend,
              borderRadius: BorderRadius.circular(26),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  gradient: AppTheme.primaryButtonGradient,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryPink.withValues(alpha: 0.38),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    LucideIcons.arrowUp,
                    size: 24,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          : InkWell(
              key: const ValueKey('close_button'),
              onTap: onClose,
              borderRadius: BorderRadius.circular(26),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: const Color(0xFFF1F5F9),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    LucideIcons.x,
                    size: 22,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildActionCircle({
    required IconData icon,
    required double size,
    required double iconSize,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(size / 2),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: Icon(
            icon,
            size: iconSize,
            color: const Color(0xFF1E293B),
          ),
        ),
      ),
    );
  }
}

/// CustomPainter that renders a fluid, radiant, layered glowing AI Orb
class GlowingAiOrbPainter extends CustomPainter {
  final double progress;
  final double audioLevel;
  final bool isListening;

  GlowingAiOrbPainter({
    required this.progress,
    required this.audioLevel,
    required this.isListening,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    // 1. Outermost soft aura blur
    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFF52D0).withValues(alpha: 0.38 + (audioLevel * 0.15)),
          const Color(0xFFFF94E7).withValues(alpha: 0.22 + (audioLevel * 0.10)),
          const Color(0xFFFFD9F7).withValues(alpha: 0.08),
          Colors.transparent,
        ],
        stops: const [0.35, 0.65, 0.85, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, auraPaint);

    // 2. Middle iridescent rotating fluid petals
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(progress * 2 * math.pi);

    for (int i = 0; i < 3; i++) {
      final angle = (i * 2 * math.pi / 3);
      final offsetDist = 18.0 + (audioLevel * 14.0);
      final petalCenter = Offset(
        math.cos(angle + progress * math.pi) * offsetDist,
        math.sin(angle + progress * math.pi) * offsetDist,
      );

      final petalPaint = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFF52D0).withValues(alpha: 0.40),
            const Color(0xFFC084FC).withValues(alpha: 0.30),
            const Color(0xFFFFBEEF).withValues(alpha: 0.0),
          ],
          stops: const [0.2, 0.6, 1.0],
        ).createShader(Rect.fromCircle(center: petalCenter, radius: radius * 0.65));

      canvas.drawCircle(petalCenter, radius * 0.62, petalPaint);
    }
    canvas.restore();

    // 3. Warm luminous inner core (Peach/Amber star center)
    final coreGlowRadius = (radius * 0.35) + (audioLevel * 8.0);
    final corePaint = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFFFFFFF),
          const Color(0xFFFFF7D6),
          const Color(0xFFFFD666).withValues(alpha: 0.85),
          const Color(0xFFFF85C0).withValues(alpha: 0.45),
          Colors.transparent,
        ],
        stops: const [0.0, 0.25, 0.55, 0.82, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: coreGlowRadius));

    canvas.drawCircle(center, coreGlowRadius, corePaint);
  }

  @override
  bool shouldRepaint(covariant GlowingAiOrbPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.audioLevel != audioLevel ||
        oldDelegate.isListening != isListening;
  }
}
