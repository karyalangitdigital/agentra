import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_theme.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../services/locale_service.dart';
import '../widgets/permission_icons.dart';
import '../widgets/gradient_background.dart';
import 'home_screen.dart';

class EnablePermissionScreen extends StatefulWidget {
  final UserProfile userProfile;

  const EnablePermissionScreen({
    super.key,
    required this.userProfile,
  });

  @override
  State<EnablePermissionScreen> createState() => _EnablePermissionScreenState();
}

class _EnablePermissionScreenState extends State<EnablePermissionScreen> {
  bool _isLoading = false;

  void _requestAllPermissions() async {
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    try {
      // Request system permissions using permission_handler
      await [
        Permission.notification,
        Permission.calendarFullAccess,
        Permission.locationWhenInUse,
        Permission.photos,
        Permission.storage,
        Permission.manageExternalStorage,
      ].request();
    } catch (_) {}

    // Save final user profile
    await StorageService().saveProfile(widget.userProfile);

    if (mounted) {
      setState(() => _isLoading = false);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (ctx) => HomeScreen(userProfile: widget.userProfile),
        ),
        (route) => false,
      );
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
            child: Column(
              children: [
                // Scrollable Content starting from top edge (y = 0)
                Expanded(
                  child: SingleChildScrollView(
                    clipBehavior: Clip.none,
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Top insets spacing preserving exact position of all elements below
                        SizedBox(height: math.max(topPadding, 16.0) + 124.0),

                        // Headline: Enable Permission
                        Text(
                          LocaleService.tr('auth_perm_headline'),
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

                        const SizedBox(height: 10),

                        // Subtitle
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            LocaleService.tr('auth_perm_sub'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                              color: AppTheme.textMuted.withValues(alpha: 0.95),
                              height: 1.4,
                              letterSpacing: -0.1,
                            ),
                          ),
                        )
                            .animate()
                            .fadeIn(delay: 250.ms, duration: 500.ms)
                            .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                        const SizedBox(height: 22),

                        // 1. Notification Access Card
                        _buildPermissionCard(
                          icon: LucideIcons.bellRing,
                          title: LocaleService.tr('auth_perm_notif_title'),
                          subtitle: LocaleService.tr('auth_perm_notif_sub'),
                          delayMs: 350,
                        ),

                        const SizedBox(height: 10),

                        // 2. Calendar Access Card
                        _buildPermissionCard(
                          icon: LucideIcons.calendarDays,
                          title: LocaleService.tr('auth_perm_cal_title'),
                          subtitle: LocaleService.tr('auth_perm_cal_sub'),
                          delayMs: 450,
                        ),

                        const SizedBox(height: 10),

                        // 3. Location Access Card
                        _buildPermissionCard(
                          icon: LucideIcons.mapPin,
                          title: LocaleService.tr('auth_perm_loc_title'),
                          subtitle: LocaleService.tr('auth_perm_loc_sub'),
                          delayMs: 550,
                        ),

                        const SizedBox(height: 10),

                        // 4. Gallery or File Access Card
                        _buildPermissionCard(
                          icon: LucideIcons.imagePlus,
                          title: LocaleService.tr('auth_perm_file_title'),
                          subtitle: LocaleService.tr('auth_perm_file_sub'),
                          delayMs: 650,
                        ),

                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),

                // Bottom Action Button: Enable Permission
                Padding(
                  padding: EdgeInsets.only(
                    left: 24,
                    right: 24,
                    top: 8,
                    bottom: math.max(bottomPadding, 16.0) + 12.0,
                  ),
                  child: Container(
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
                        onTap: _isLoading ? null : _requestAllPermissions,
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
                                  LocaleService.tr('auth_perm_btn'),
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
                  ),
                )
                    .animate()
                    .fadeIn(delay: 750.ms, duration: 500.ms)
                    .slideY(begin: 0.2, end: 0, curve: Curves.easeOutQuad),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPermissionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required int delayMs,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE500AC).withValues(alpha: 0.035),
            blurRadius: 14,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            spreadRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Pink Badge Icon
          PermissionBadgeIcon(icon: icon, size: 34),
          const SizedBox(width: 14),

          // Texts
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textDark,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w400,
                    color: AppTheme.textMuted.withValues(alpha: 0.95),
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(delay: delayMs.ms, duration: 500.ms)
        .slideY(begin: 0.12, end: 0, curve: Curves.easeOutQuad);
  }
}
