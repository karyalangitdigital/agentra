import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';
import '../widgets/custom_icons.dart';
import '../widgets/gradient_background.dart';
import '../services/locale_service.dart';
import '../models/user_profile.dart';
import 'chat_screen.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  void _openLogin(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => const LoginScreen(),
      ),
    );
  }

  void _openRegister(BuildContext context) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => const RegisterScreen(),
      ),
    );
  }

  void _openChatWithPrompt(BuildContext context, String initialPrompt) {
    HapticFeedback.selectionClick();
    final guestProfile = UserProfile(
      id: 'guest_${DateTime.now().millisecondsSinceEpoch}',
      name: LocaleService().isIndonesian ? 'Sahabat Cerdas' : 'Smart Companion',
      email: 'guest@chatai.com',
      isGuest: true,
      preferredLanguage: LocaleService().currentLanguage,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ChatScreen(
          userProfile: guestProfile,
          initialPrompt: initialPrompt,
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
        final isId = LocaleService().isIndonesian;

        return Scaffold(
          backgroundColor: Colors.transparent,
          body: GradientBackground(
            child: Column(
              children: [
                // Main scrollable content extending under status bar
                Expanded(
                  child: SingleChildScrollView(
                    clipBehavior: Clip.none,
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Top spacing preserving exact position of all elements below
                        SizedBox(height: math.max(topPadding, 16.0) + 116.0),

                        // Headline Title
                        Text(
                          LocaleService.tr('onboarding_headline'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 22.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textDark,
                            height: 1.25,
                            letterSpacing: -0.4,
                          ),
                        )
                            .animate()
                            .fadeIn(delay: 200.ms, duration: 600.ms)
                            .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                        const SizedBox(height: 14),

                        // 3. Subtitle / Description Text
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Text(
                            LocaleService.tr('onboarding_subtitle'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              color: AppTheme.textMuted.withValues(alpha: 0.95),
                              height: 1.45,
                              letterSpacing: -0.1,
                            ),
                          ),
                        )
                            .animate()
                            .fadeIn(delay: 350.ms, duration: 600.ms)
                            .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                        const SizedBox(height: 28),

                        // 4. Feature Cards
                        // Card 1: Instant Answers
                        _buildFeatureCard(
                          context: context,
                          iconWidget: const InstantAnswersIcon(size: 38),
                          title: LocaleService.tr('onboarding_card1_title'),
                          subtitle: LocaleService.tr('onboarding_card1_sub'),
                          delayMs: 450,
                          onTap: () => _openChatWithPrompt(
                            context,
                            isId
                                ? 'Berikan saya jawaban cepat mengenai cara kerja kecerdasan buatan.'
                                : 'Give me a quick answer on how artificial intelligence works.',
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Card 2: Personalized Advice
                        _buildFeatureCard(
                          context: context,
                          iconWidget: const PersonalizedAdviceIcon(size: 38),
                          title: LocaleService.tr('onboarding_card2_title'),
                          subtitle: LocaleService.tr('onboarding_card2_sub'),
                          delayMs: 550,
                          onTap: () => _openChatWithPrompt(
                            context,
                            isId
                                ? 'Saya ingin mendapatkan saran perencanaan harian untuk meningkatkan produktivitas.'
                                : 'I would like some personalized daily planning advice to boost productivity.',
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Card 3: Inspiration Anytime
                        _buildFeatureCard(
                          context: context,
                          iconWidget: const InspirationAnytimeIcon(size: 38),
                          title: LocaleService.tr('onboarding_card3_title'),
                          subtitle: LocaleService.tr('onboarding_card3_sub'),
                          delayMs: 650,
                          onTap: () => _openChatWithPrompt(
                            context,
                            isId
                                ? 'Berikan saya 5 ide kreatif untuk proyek aplikasi mobile.'
                                : 'Give me 5 creative ideas for a mobile application project.',
                          ),
                        ),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),

                // 5. Bottom Action Buttons Bar
                Container(
                  padding: EdgeInsets.only(
                    left: 24,
                    right: 24,
                    top: 14,
                    bottom: math.max(bottomPadding, 16.0) + 12.0,
                  ),
                  child: Row(
                    children: [
                      // Login Button (White Pill)
                      Expanded(
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(28),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 14,
                                spreadRadius: 0,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(28),
                              onTap: () => _openLogin(context),
                              child: Center(
                                child: Text(
                                  LocaleService.tr('onboarding_login_btn'),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textDark,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 14),

                      // Register Button (Pink Pill)
                      Expanded(
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: AppTheme.primaryButtonGradient,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(28),
                              onTap: () => _openRegister(context),
                              child: Center(
                                child: Text(
                                  LocaleService.tr('onboarding_register_btn'),
                                  style: const TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    letterSpacing: -0.1,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(delay: 750.ms, duration: 600.ms)
                    .slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeatureCard({
    required BuildContext context,
    required Widget iconWidget,
    required String title,
    required String subtitle,
    required int delayMs,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        splashColor: AppTheme.primaryPink.withValues(alpha: 0.08),
        highlightColor: AppTheme.primaryPink.withValues(alpha: 0.04),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE500AC).withValues(alpha: 0.035),
                blurRadius: 18,
                spreadRadius: 0,
                offset: const Offset(0, 6),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                spreadRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Icon
              iconWidget,
              const SizedBox(width: 16),

              // Texts
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textDark,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.2,
                        fontWeight: FontWeight.w400,
                        color: AppTheme.textMuted.withValues(alpha: 0.95),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(delay: delayMs.ms, duration: 600.ms)
        .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad);
  }
}
