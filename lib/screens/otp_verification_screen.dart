import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../services/auth_service.dart';
import '../services/locale_service.dart';
import '../services/in_app_notification_service.dart';
import '../widgets/gradient_background.dart';
import 'enable_permission_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final String email;
  final String username;
  final String? initialOtpCode;

  const OtpVerificationScreen({
    super.key,
    required this.email,
    required this.username,
    this.initialOtpCode,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final List<TextEditingController> _controllers =
      List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  int _resendCountdown = 10;
  Timer? _timer;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _startTimer();

    // Trigger in-app notification for OTP if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.initialOtpCode != null && widget.initialOtpCode!.isNotEmpty) {
        _triggerOtpNotification(widget.initialOtpCode!);
      }
    });
  }

  void _triggerOtpNotification(String code) {
    final isId = LocaleService().isIndonesian;
    InAppNotificationService.show(
      context: context,
      title: isId ? 'Kode Verifikasi Akun' : 'Account Verification Code',
      message: isId
          ? 'Kode OTP verifikasi email Anda telah dikirim.'
          : 'Your email verification OTP has been sent.',
      otpCode: code,
      actionLabel: isId ? 'Isi Otomatis' : 'Auto Fill',
      onAction: () => _autoFillOtp(code),
      onTap: () => _autoFillOtp(code),
      duration: const Duration(seconds: 8),
      type: NotificationType.otp,
    );
  }

  void _autoFillOtp(String code) {
    if (code.length < 4) return;
    HapticFeedback.heavyImpact();

    for (int i = 0; i < 4 && i < code.length; i++) {
      _controllers[i].text = code[i];
    }
    for (final node in _focusNodes) {
      node.unfocus();
    }

    final isId = LocaleService().isIndonesian;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isId
              ? 'Kode OTP $code otomatis terisi!'
              : 'OTP code $code auto-filled!',
        ),
        backgroundColor: AppTheme.primaryPink,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );

    // Auto trigger verification after slight delay for smooth visual feedback
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted && !_isLoading) {
        _handleContinue();
      }
    });
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _resendCountdown = 10);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resendCountdown > 0) {
        setState(() => _resendCountdown--);
      } else {
        t.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  void _handleContinue() async {
    final code = _controllers.map((c) => c.text.trim()).join();

    if (code.length < 4) {
      _showError(LocaleService.tr('auth_otp_enter_code_err'));
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    final result = await AuthService().verifyOtp(
      email: widget.email,
      code: code,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success) {
      var profile = await StorageService().loadProfile();
      if (profile.isGuest || profile.email != widget.email) {
        final account = await StorageService().findAccount(widget.email);
        if (account != null) {
          profile = StorageService.accountToProfile(account);
        } else {
          profile = UserProfile(
            id: 'user_${DateTime.now().millisecondsSinceEpoch}',
            name: widget.username.isNotEmpty ? widget.username : 'User',
            email: widget.email,
            isGuest: false,
            preferredLanguage: LocaleService().currentLanguage,
          );
        }
        await StorageService().saveProfile(profile);
      }

      final token = await StorageService().getToken();
      if (token == null || token.isEmpty) {
        await StorageService()
            .saveToken('local_token_${DateTime.now().millisecondsSinceEpoch}');
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              Text(LocaleService.tr('auth_otp_success')),
            ],
          ),
          backgroundColor: AppTheme.primaryPink,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (ctx) => EnablePermissionScreen(userProfile: profile),
        ),
      );
    } else {
      _showError(result.message ?? LocaleService.tr('auth_otp_invalid_err'));
    }
  }

  void _handleResend() async {
    if (_resendCountdown == 0) {
      HapticFeedback.lightImpact();
      _startTimer();

      final result = await AuthService().sendOtp(widget.email);
      if (!mounted) return;

      if (result.otpCode != null && result.otpCode!.isNotEmpty) {
        _triggerOtpNotification(result.otpCode!);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.mark_email_read_rounded,
                    color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Text(LocaleService.tr('auth_otp_new_sent')),
              ],
            ),
            backgroundColor: AppTheme.primaryPink,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.languageNotifier,
      builder: (context, currentLang, _) {
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: GradientBackground(
            child: SingleChildScrollView(
              clipBehavior: Clip.none,
              physics: const ClampingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Top insets spacing preserving exact position of all elements below
                  SizedBox(height: math.max(topPadding, 16.0) + 128.0),

                  // Title: Confirm your email
                  Text(
                    LocaleService.tr('auth_otp_title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textDark,
                      letterSpacing: -0.3,
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 150.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 12),

                  // Subtitle: Please enter the 4-digit code...
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      LocaleService.tr('auth_otp_sub'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.textMuted.withValues(alpha: 0.95),
                        height: 1.42,
                        letterSpacing: -0.1,
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 250.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 36),

                  // 4-Digit OTP Code Input Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      return Container(
                        margin: EdgeInsets.symmetric(
                          horizontal:
                              MediaQuery.of(context).size.width > 360
                                  ? 8
                                  : 5,
                        ),
                        child: _buildOtpDigitBox(index),
                      );
                    }),
                  )
                      .animate()
                      .fadeIn(delay: 350.ms, duration: 500.ms)
                      .scale(
                        begin: const Offset(0.95, 0.95),
                        end: const Offset(1, 1),
                        curve: Curves.easeOutCubic,
                      ),

                  const SizedBox(height: 28),

                  // Resend in 10s / Resend Code
                  GestureDetector(
                    onTap: _handleResend,
                    child: Text(
                      _resendCountdown > 0
                          ? '${LocaleService.tr('auth_otp_resend_in')} ${_resendCountdown}s'
                          : LocaleService.tr('auth_otp_resend_code'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: _resendCountdown == 0
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: _resendCountdown == 0
                            ? AppTheme.primaryPink
                            : AppTheme.textMuted,
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 450.ms, duration: 500.ms),

                  const SizedBox(height: 10),

                  // Bottom Continue Button (Pink Pill)
                  Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryButtonGradient,
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(28),
                        onTap: _isLoading ? null : _handleContinue,
                        child: Center(
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  LocaleService.tr('auth_otp_continue_btn'),
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 550.ms, duration: 500.ms)
                      .slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad),

                  SizedBox(height: math.max(bottomPadding, 16.0) + 16.0),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOtpDigitBox(int index) {
    return Container(
      width: 62,
      height: 58,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE500AC).withValues(alpha: 0.035),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Center(
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [
            LengthLimitingTextInputFormatter(4),
            FilteringTextInputFormatter.digitsOnly,
          ],
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textDark,
          ),
          decoration: const InputDecoration(
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          onChanged: (value) {
            if (value.length > 1) {
              _autoFillOtp(value);
              return;
            }
            if (value.isNotEmpty) {
              if (index < 3) {
                _focusNodes[index + 1].requestFocus();
              } else {
                _focusNodes[index].unfocus();
              }
            } else if (value.isEmpty && index > 0) {
              _focusNodes[index - 1].requestFocus();
            }
          },
        ),
      ),
    );
  }
}
