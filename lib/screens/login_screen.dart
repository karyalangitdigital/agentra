import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/locale_service.dart';
import '../widgets/gradient_background.dart';
import 'home_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FocusNode _usernameFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _rememberMe = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    _usernameFocusNode.dispose();
    _passwordFocusNode.dispose();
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

  void _handleSignIn() async {
    final input = _usernameController.text.trim();
    final password = _passwordController.text.trim();

    if (input.isEmpty) {
      _showError(LocaleService.tr('auth_enter_email_username_err'));
      return;
    }

    if (password.isEmpty) {
      _showError(LocaleService.tr('auth_enter_password_err'));
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    try {
      final result = await AuthService().login(
        email: input,
        password: password,
      );

      if (!mounted) return;
      setState(() => _isLoading = false);

      if (result.success && result.user != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${LocaleService.tr('auth_welcome_back')}, ${result.user!.name}!'),
            backgroundColor: AppTheme.primaryPink,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        );
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (ctx) => HomeScreen(userProfile: result.user!),
          ),
        );
      } else {
        _showError(result.message ?? LocaleService.tr('auth_login_failed'));
      }
    } catch (e) {
      debugPrint('[LoginScreen] Login exception: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Kendala saat masuk: $e');
      }
    }
  }

  void _handleSocialLogin(String provider) async {
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    final email = 'user_${provider.toLowerCase()}@chatai.com';
    final password = 'SocialAuth#${provider.toLowerCase()}2026';

    // Try login or register with social identity via Go backend / local
    var result = await AuthService().login(email: email, password: password);
    if (!result.success) {
      result = await AuthService().register(
        name: '$provider User',
        email: email,
        password: password,
      );
    }

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result.success && result.user != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (ctx) => HomeScreen(userProfile: result.user!),
        ),
      );
    } else {
      _showError(result.message ?? 'Gagal masuk dengan $provider');
    }
  }

  void _showForgotPasswordModal() {
    HapticFeedback.lightImpact();
    final emailCtrl =
        TextEditingController(text: _usernameController.text.trim());
    final newPassCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    bool obscureNew = true;
    bool obscureConfirm = true;
    bool isResetting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Container(
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 20,
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 28,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
            boxShadow: [
              BoxShadow(
                color: Color(0x1AE500AC),
                blurRadius: 30,
                offset: Offset(0, -8),
              ),
            ],
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  LocaleService.tr('auth_reset_password_title'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  LocaleService.tr('auth_reset_password_sub'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 20),

                // Email / Username Field
                _buildModalInputField(
                  controller: emailCtrl,
                  hintText: LocaleService.tr('auth_username_email_hint'),
                  icon: LucideIcons.mail,
                ),
                const SizedBox(height: 12),

                // New Password Field
                _buildModalInputField(
                  controller: newPassCtrl,
                  hintText: LocaleService.tr('auth_new_password_hint'),
                  icon: LucideIcons.lock,
                  isPassword: true,
                  obscureText: obscureNew,
                  onToggleObscure: () =>
                      setModalState(() => obscureNew = !obscureNew),
                ),
                const SizedBox(height: 12),

                // Confirm New Password Field
                _buildModalInputField(
                  controller: confirmPassCtrl,
                  hintText: LocaleService.tr('auth_confirm_new_password_hint'),
                  icon: LucideIcons.lock,
                  isPassword: true,
                  obscureText: obscureConfirm,
                  onToggleObscure: () =>
                      setModalState(() => obscureConfirm = !obscureConfirm),
                ),
                const SizedBox(height: 22),

                // Action Button: Simpan & Masuk
                Container(
                  width: double.infinity,
                  height: 52,
                  decoration: BoxDecoration(
                    gradient: AppTheme.primaryButtonGradient,
                    borderRadius: BorderRadius.circular(26),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.primaryPink.withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(26),
                      onTap: isResetting
                          ? null
                          : () async {
                              final email = emailCtrl.text.trim();
                              final newPass = newPassCtrl.text.trim();
                              final confirmPass = confirmPassCtrl.text.trim();

                              if (email.isEmpty) {
                                _showError(
                                    LocaleService.tr('auth_enter_email_username_err'));
                                return;
                              }
                              if (newPass.length < 6) {
                                _showError(
                                    LocaleService.tr('auth_password_length_err'));
                                return;
                              }
                              if (newPass != confirmPass) {
                                _showError(
                                    LocaleService.tr('auth_password_mismatch_err'));
                                return;
                              }

                              setModalState(() => isResetting = true);
                              final result = await AuthService().resetPassword(
                                emailOrUsername: email,
                                newPassword: newPass,
                              );

                              if (modalCtx.mounted) {
                                Navigator.pop(modalCtx);
                              }

                              if (!mounted) return;

                              if (result.success && result.user != null) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Kata sandi untuk $email berhasil diperbarui!'),
                                    backgroundColor: AppTheme.primaryPink,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                );
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (ctx) => HomeScreen(
                                        userProfile: result.user!),
                                  ),
                                );
                              }
                            },
                      child: Center(
                        child: isResetting
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.4,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                LocaleService.tr('auth_save_and_login_btn'),
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModalInputField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onToggleObscure,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
      ),
      child: TextField(
        controller: controller,
        obscureText: isPassword ? obscureText : false,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppTheme.textDark,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: const TextStyle(
            color: Color(0xFF94A3B8),
            fontSize: 13.5,
          ),
          prefixIcon: Icon(icon, color: AppTheme.primaryPink, size: 18),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: InputBorder.none,
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(
                    obscureText ? LucideIcons.eye : LucideIcons.eyeOff,
                    size: 18,
                    color: const Color(0xFF94A3B8),
                  ),
                  onPressed: onToggleObscure,
                )
              : null,
        ),
      ),
    );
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

                  // Headline: Login to your account
                  Text(
                    LocaleService.tr('auth_login_headline'),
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

                  const SizedBox(height: 28),

                  // Username / Email Input Field
                  _buildInputField(
                    controller: _usernameController,
                    focusNode: _usernameFocusNode,
                    hintText: LocaleService.tr('auth_username_email_hint'),
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) {
                      _passwordFocusNode.requestFocus();
                    },
                  )
                      .animate()
                      .fadeIn(delay: 250.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 14),

                  // Password Input Field with Eye toggle
                  _buildInputField(
                    controller: _passwordController,
                    focusNode: _passwordFocusNode,
                    hintText: LocaleService.tr('auth_password_hint'),
                    isPassword: true,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      _passwordFocusNode.unfocus();
                      _handleSignIn();
                    },
                    onToggleObscure: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  )
                      .animate()
                      .fadeIn(delay: 350.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 12),

                  // Remember me & Forgot password Row
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Remember me checkbox
                        GestureDetector(
                          onTap: () {
                            setState(() {
                              _rememberMe = !_rememberMe;
                            });
                          },
                          child: Row(
                            children: [
                              Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: _rememberMe
                                      ? AppTheme.primaryPink
                                      : Colors.white,
                                  border: Border.all(
                                    color: _rememberMe
                                        ? AppTheme.primaryPink
                                        : Colors.black.withValues(alpha: 0.15),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.03),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: _rememberMe
                                    ? const Icon(
                                        LucideIcons.check,
                                        size: 11,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                LocaleService.tr('auth_remember_me'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: AppTheme.textMuted,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Forgot password
                        GestureDetector(
                          onTap: _showForgotPasswordModal,
                          child: Text(
                            LocaleService.tr('auth_forgot_password'),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF3B82F6),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 450.ms, duration: 500.ms),

                  const SizedBox(height: 24),

                  // Sign In Button (Pink Pill)
                  Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: AppTheme.primaryButtonGradient,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryPink.withValues(alpha: 0.38),
                          blurRadius: 18,
                          spreadRadius: 0,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(28),
                        onTap: _isLoading ? null : _handleSignIn,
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
                                  LocaleService.tr('auth_sign_in_btn'),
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
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 22),

                  // or Login with text
                  Text(
                    LocaleService.tr('auth_or_login_with'),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textMuted,
                    ),
                  )
                      .animate()
                      .fadeIn(delay: 600.ms, duration: 500.ms),

                  const SizedBox(height: 18),

                  // Login with Google Button
                  _buildSocialButton(
                    label: LocaleService.tr('auth_login_google'),
                    iconWidget: _buildGoogleLogo(),
                    onTap: () => _handleSocialLogin('Google'),
                    delayMs: 650,
                  ),

                  const SizedBox(height: 14),

                  // Login with Apple Button
                  _buildSocialButton(
                    label: LocaleService.tr('auth_login_apple'),
                    iconWidget: const Icon(
                      Icons.apple_rounded,
                      size: 22,
                      color: Color(0xFF1B1B22),
                    ),
                    onTap: () => _handleSocialLogin('Apple'),
                    delayMs: 700,
                  ),

                  const SizedBox(height: 20),

                  // Footer: Don't have an account? Create an Account
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        LocaleService.tr('auth_dont_have_account'),
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (ctx) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: Text(
                          LocaleService.tr('auth_create_account'),
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF3B82F6),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  )
                      .animate()
                      .fadeIn(delay: 750.ms, duration: 500.ms),

                  SizedBox(height: math.max(bottomPadding, 16.0) + 16.0),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInputField({
    required TextEditingController controller,
    required String hintText,
    FocusNode? focusNode,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? onToggleObscure,
  }) {
    return Container(
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE500AC).withValues(alpha: 0.03),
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
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted,
        obscureText: isPassword ? obscureText : false,
        style: const TextStyle(
          fontSize: 14.5,
          fontWeight: FontWeight.w500,
          color: AppTheme.textDark,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(
            color: AppTheme.textLight.withValues(alpha: 0.85),
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          border: InputBorder.none,
          suffixIcon: isPassword
              ? GestureDetector(
                  onTap: onToggleObscure,
                  child: Icon(
                    obscureText
                        ? LucideIcons.eye
                        : LucideIcons.eyeOff,
                    color: AppTheme.textLight,
                    size: 18,
                  ),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildSocialButton({
    required String label,
    required Widget iconWidget,
    required VoidCallback onTap,
    required int delayMs,
  }) {
    return Container(
      width: double.infinity,
      height: 52,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(28),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              iconWidget,
              const SizedBox(width: 10),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textDark,
                  letterSpacing: -0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(delay: delayMs.ms, duration: 500.ms)
        .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad);
  }

  Widget _buildGoogleLogo() {
    return const SizedBox(
      width: 21,
      height: 21,
      child: CustomPaint(
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 48.0;
    final sy = size.height / 48.0;

    // 1. Red Path (Top Arc)
    final redPaint = Paint()
      ..color = const Color(0xFFEA4335)
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;
    final redPath = Path()
      ..moveTo(24 * sx, 9.5 * sy)
      ..cubicTo(27.54 * sx, 9.5 * sy, 30.71 * sx, 10.72 * sy, 33.21 * sx, 13.1 * sy)
      ..lineTo(40.06 * sx, 6.25 * sy)
      ..cubicTo(35.9 * sx, 2.38 * sy, 30.47 * sx, 0, 24 * sx, 0)
      ..cubicTo(14.62 * sx, 0, 6.51 * sx, 5.38 * sy, 2.56 * sx, 13.22 * sy)
      ..lineTo(10.54 * sx, 19.41 * sy)
      ..cubicTo(12.43 * sx, 13.72 * sy, 17.74 * sx, 9.5 * sy, 24 * sx, 9.5 * sy)
      ..close();
    canvas.drawPath(redPath, redPaint);

    // 2. Blue Path (Right Crossbar & Arc)
    final bluePaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;
    final bluePath = Path()
      ..moveTo(46.98 * sx, 24.55 * sy)
      ..cubicTo(46.98 * sx, 22.98 * sy, 46.83 * sx, 21.46 * sy, 46.6 * sx, 20.0 * sy)
      ..lineTo(24 * sx, 20.0 * sy)
      ..lineTo(24 * sx, 29.02 * sy)
      ..lineTo(36.94 * sx, 29.02 * sy)
      ..cubicTo(36.36 * sx, 31.98 * sy, 34.68 * sx, 34.5 * sy, 32.16 * sx, 36.2 * sy)
      ..lineTo(39.89 * sx, 42.2 * sy)
      ..cubicTo(44.4 * sx, 38.02 * sy, 46.98 * sx, 31.84 * sy, 46.98 * sx, 24.55 * sy)
      ..close();
    canvas.drawPath(bluePath, bluePaint);

    // 3. Yellow Path (Left Arc)
    final yellowPaint = Paint()
      ..color = const Color(0xFFFBBC05)
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;
    final yellowPath = Path()
      ..moveTo(10.53 * sx, 28.59 * sy)
      ..cubicTo(10.05 * sx, 27.14 * sy, 9.77 * sx, 25.6 * sy, 9.77 * sx, 24.0 * sy)
      ..cubicTo(9.77 * sx, 22.4 * sy, 10.05 * sx, 20.86 * sy, 10.53 * sx, 19.41 * sy)
      ..lineTo(2.56 * sx, 13.22 * sy)
      ..cubicTo(0.92 * sx, 16.46 * sy, 0, 20.12 * sy, 0, 24.0 * sy)
      ..cubicTo(0, 27.88 * sy, 0.92 * sx, 31.54 * sy, 2.56 * sx, 34.78 * sy)
      ..lineTo(10.53 * sx, 28.59 * sy)
      ..close();
    canvas.drawPath(yellowPath, yellowPaint);

    // 4. Green Path (Bottom Arc)
    final greenPaint = Paint()
      ..color = const Color(0xFF34A853)
      ..isAntiAlias = true
      ..style = PaintingStyle.fill;
    final greenPath = Path()
      ..moveTo(24 * sx, 48 * sy)
      ..cubicTo(30.48 * sx, 48 * sy, 35.93 * sx, 45.87 * sy, 39.89 * sx, 42.19 * sy)
      ..lineTo(32.16 * sx, 36.19 * sy)
      ..cubicTo(30.01 * sx, 37.64 * sy, 27.24 * sx, 38.5 * sy, 24 * sx, 38.5 * sy)
      ..cubicTo(17.74 * sx, 38.5 * sy, 12.43 * sx, 34.28 * sy, 10.53 * sx, 28.59 * sy)
      ..lineTo(2.56 * sx, 34.78 * sy)
      ..cubicTo(6.51 * sx, 42.62 * sy, 14.62 * sx, 48 * sy, 24 * sx, 48 * sy)
      ..close();
    canvas.drawPath(greenPath, greenPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
