import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../services/auth_service.dart';
import '../services/locale_service.dart';
import '../widgets/gradient_background.dart';
import '../widgets/country_picker_modal.dart';
import 'login_screen.dart';
import 'otp_verification_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  final FocusNode _usernameFocusNode = FocusNode();
  final FocusNode _emailFocusNode = FocusNode();
  final FocusNode _phoneFocusNode = FocusNode();
  final FocusNode _passwordFocusNode = FocusNode();
  final FocusNode _confirmPasswordFocusNode = FocusNode();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  String _selectedCountryCode = '+62';
  String _selectedCountryFlag = '🇮🇩';

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();

    _usernameFocusNode.dispose();
    _emailFocusNode.dispose();
    _phoneFocusNode.dispose();
    _passwordFocusNode.dispose();
    _confirmPasswordFocusNode.dispose();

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

  void _handleRegister() async {
    final username = _usernameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final password = _passwordController.text.trim();
    var confirmPassword = _confirmPasswordController.text.trim();

    if (username.isEmpty) {
      _showError(LocaleService.tr('auth_enter_email_username_err'));
      return;
    }

    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      _showError(LocaleService.tr('auth_valid_email_err'));
      return;
    }

    if (password.length < 6) {
      _showError(LocaleService.tr('auth_password_length_err'));
      return;
    }

    if (confirmPassword.isEmpty) {
      confirmPassword = password;
      _confirmPasswordController.text = password;
    }

    if (password != confirmPassword) {
      _showError(LocaleService.tr('auth_password_mismatch_err'));
      return;
    }

    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    try {
      final phoneNumber = phone.isNotEmpty ? '$_selectedCountryCode$phone' : null;

      final result = await AuthService().register(
        name: username,
        email: email,
        password: password,
        phoneNumber: phoneNumber,
      );

      if (!mounted) return;

      if (result.success) {
        // Send OTP to user email (fallback local if offline)
        final otpRes = await AuthService().sendOtp(email);
        setState(() => _isLoading = false);

        if (!mounted) return;

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => OtpVerificationScreen(
              email: email,
              username: username,
              initialOtpCode: otpRes.otpCode,
            ),
          ),
        );
      } else {
        setState(() => _isLoading = false);
        _showError(result.message ?? LocaleService.tr('auth_register_failed'));
      }
    } catch (e) {
      debugPrint('[RegisterScreen] Registration exception: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        _showError('Kendala saat mendaftar: $e');
      }
    }
  }

  void _selectCountryCode() {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CountryPickerModal(
        selectedCode: _selectedCountryCode,
        onSelect: (flag, code, name) {
          setState(() {
            _selectedCountryFlag = flag;
            _selectedCountryCode = code;
          });
        },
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
                  SizedBox(height: math.max(topPadding, 16.0) + 124.0),

                  // Headline: Create new account
                  Text(
                    LocaleService.tr('auth_register_headline'),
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

                  const SizedBox(height: 24),

                  // 3. Username Field
                  _buildInputField(
                    controller: _usernameController,
                    focusNode: _usernameFocusNode,
                    hintText: LocaleService.tr('auth_register_username_hint'),
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) {
                      _emailFocusNode.requestFocus();
                    },
                  )
                      .animate()
                      .fadeIn(delay: 200.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 13),

                  // 4. Email Field
                  _buildInputField(
                    controller: _emailController,
                    focusNode: _emailFocusNode,
                    hintText: LocaleService.tr('auth_register_email_hint'),
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) {
                      _phoneFocusNode.requestFocus();
                    },
                  )
                      .animate()
                      .fadeIn(delay: 280.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 13),

                  // 5. Phone Number Field with Country Picker
                  _buildPhoneInputField(
                    focusNode: _phoneFocusNode,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) {
                      _passwordFocusNode.requestFocus();
                    },
                  )
                      .animate()
                      .fadeIn(delay: 360.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 13),

                  // 6. Password Field
                  _buildInputField(
                    controller: _passwordController,
                    focusNode: _passwordFocusNode,
                    hintText: LocaleService.tr('auth_password_hint'),
                    isPassword: true,
                    obscureText: _obscurePassword,
                    textInputAction: TextInputAction.next,
                    onSubmitted: (_) {
                      _confirmPasswordFocusNode.requestFocus();
                    },
                    onToggleObscure: () {
                      setState(() {
                        _obscurePassword = !_obscurePassword;
                      });
                    },
                  )
                      .animate()
                      .fadeIn(delay: 440.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 13),

                  // 7. Confirm Password Field
                  _buildInputField(
                    controller: _confirmPasswordController,
                    focusNode: _confirmPasswordFocusNode,
                    hintText: LocaleService.tr('auth_register_confirm_password_hint'),
                    isPassword: true,
                    obscureText: _obscureConfirmPassword,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) {
                      _confirmPasswordFocusNode.unfocus();
                      _handleRegister();
                    },
                    onToggleObscure: () {
                      setState(() {
                        _obscureConfirmPassword = !_obscureConfirmPassword;
                      });
                    },
                  )
                      .animate()
                      .fadeIn(delay: 520.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 24),

                  // 8. Register Button (Pink Pill)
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
                        onTap: _isLoading ? null : _handleRegister,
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
                                  LocaleService.tr('auth_register_btn'),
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
                      .fadeIn(delay: 600.ms, duration: 500.ms)
                      .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                  const SizedBox(height: 20),

                  // 9. Footer: Already have an account? Login
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        LocaleService.tr('auth_already_have_account'),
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
                              builder: (ctx) => const LoginScreen(),
                            ),
                          );
                        },
                        child: Text(
                          LocaleService.tr('auth_login_link'),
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
                      .fadeIn(delay: 680.ms, duration: 500.ms),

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
    TextInputType keyboardType = TextInputType.text,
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
        keyboardType: keyboardType,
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
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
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

  Widget _buildPhoneInputField({
    FocusNode? focusNode,
    TextInputAction textInputAction = TextInputAction.next,
    ValueChanged<String>? onSubmitted,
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
      child: Row(
        children: [
          // Country Selector (Flag + Code + Down arrow)
          GestureDetector(
            onTap: _selectCountryCode,
            child: Container(
              padding: const EdgeInsets.only(left: 18, right: 8),
              child: Row(
                children: [
                  Text(
                    _selectedCountryFlag,
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _selectedCountryCode,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textDark,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    LucideIcons.chevronDown,
                    size: 16,
                    color: AppTheme.textLight,
                  ),
                ],
              ),
            ),
          ),

          // Vertical subtle divider
          Container(
            width: 1,
            height: 24,
            color: Colors.black.withValues(alpha: 0.08),
          ),

          // Phone Number Input
          Expanded(
            child: TextField(
              controller: _phoneController,
              focusNode: focusNode,
              textInputAction: textInputAction,
              onSubmitted: onSubmitted,
              keyboardType: TextInputType.phone,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: AppTheme.textDark,
              ),
              decoration: InputDecoration(
                hintText: LocaleService.tr('auth_register_phone_hint'),
                hintStyle: TextStyle(
                  color: AppTheme.textLight.withValues(alpha: 0.85),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
