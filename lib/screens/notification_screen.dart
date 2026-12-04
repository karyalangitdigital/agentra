import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../services/in_app_notification_service.dart';
import '../services/locale_service.dart';
import '../widgets/app_toggle_switch.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  // Permission toggles
  bool _showBadges = false;
  bool _soundAndVibration = true;
  bool _useCurrentLocation = true;

  void _showNotice(String title, String message) {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title: $message'),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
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
        final isIndonesian = LocaleService().isIndonesian;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: const SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: Colors.white,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.dark,
            systemNavigationBarContrastEnforced: true,
          ),
          child: Scaffold(
            backgroundColor: Colors.white,
            body: SafeArea(
              top: false,
              bottom: true,
              child: Container(
                width: double.infinity,
                height: double.infinity,
                color: Colors.white,
                child: Column(
                  children: [
                    SizedBox(height: math.max(topPadding, 16.0) + 10.0),

                    // Top Navigation Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Circular Back Button
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              Navigator.pop(context);
                            },
                            borderRadius: BorderRadius.circular(19),
                            child: Container(
                              width: 38,
                              height: 38,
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
                              child: const Center(
                                child: Icon(
                                  LucideIcons.arrowLeft,
                                  size: 18,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ),

                          // Screen Title
                          Text(
                            LocaleService.tr('notif_title'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                              letterSpacing: -0.3,
                            ),
                          ),

                          // Circular More Options Button
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                            },
                            borderRadius: BorderRadius.circular(19),
                            child: Container(
                              width: 38,
                              height: 38,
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
                              child: const Center(
                                child: Icon(
                                  LucideIcons.moreHorizontal,
                                  size: 20,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Content Area
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.only(
                          left: 20,
                          right: 20,
                          top: 6,
                          bottom: math.max(bottomPadding, 16.0) + 24,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Section 1: PERMISSION
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 10),
                              child: Text(
                                isIndonesian ? 'PERIZINAN' : 'PERMISSION',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),

                            _buildCard([
                              // 1. Show Badges
                              _buildSwitchItem(
                                icon: LucideIcons.menu,
                                iconBg: const Color(0xFFE500AC),
                                title: LocaleService.tr('notif_badges'),
                                value: _showBadges,
                                onChanged: (val) {
                                  setState(() => _showBadges = val);
                                },
                              ),
                              _buildDivider(),

                              // 2. Sound & Vibration
                              _buildSwitchItem(
                                icon: LucideIcons.volume2,
                                iconBg: const Color(0xFFE500AC),
                                title: LocaleService.tr('notif_sound'),
                                value: _soundAndVibration,
                                onChanged: (val) {
                                  setState(() => _soundAndVibration = val);
                                },
                              ),
                              _buildDivider(),

                              // 3. Use Current Location
                              _buildSwitchItem(
                                icon: LucideIcons.crosshair,
                                iconBg: const Color(0xFFE500AC),
                                title: LocaleService.tr('notif_location'),
                                value: _useCurrentLocation,
                                onChanged: (val) {
                                  setState(() => _useCurrentLocation = val);
                                },
                              ),
                            ])
                                .animate()
                                .fadeIn(duration: 300.ms)
                                .slideY(begin: 0.05, end: 0, duration: 300.ms),

                            const SizedBox(height: 24),

                            // Section 2: PREFERENCES
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 10),
                              child: Text(
                                LocaleService.tr('notif_pref_section'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),

                            _buildCard([
                              // 1. Marketing & Updates
                              _buildNavigationItem(
                                icon: LucideIcons.users,
                                iconBg: const Color(0xFFE500AC),
                                title: isIndonesian ? 'Pembaruan Teman & Komunitas' : 'Friend & Connection Updates',
                                onTap: () => _showNotice(
                                  isIndonesian ? 'Pembaruan Teman' : 'Friend & Connection',
                                  isIndonesian
                                      ? 'Menerima pemberitahuan saat pengguna lain berinteraksi.'
                                      : 'Receive notifications when friends interact or share prompts.',
                                ),
                              ),
                              _buildDivider(),

                              // 2. Custom Keywords
                              _buildNavigationItem(
                                icon: LucideIcons.type,
                                iconBg: const Color(0xFFE500AC),
                                title: isIndonesian ? 'Kata Kunci Khusus' : 'Custom Keywords',
                                onTap: () => _showNotice(
                                  isIndonesian ? 'Kata Kunci Khusus' : 'Custom Keywords',
                                  isIndonesian
                                      ? 'Atur pemicu notifikasi berdasarkan topik tertentu.'
                                      : 'Configure notification triggers for specific topics and phrases.',
                                ),
                              ),
                              _buildDivider(),

                              // 3. Topic Highlights
                              _buildNavigationItem(
                                icon: LucideIcons.sparkles,
                                iconBg: const Color(0xFFE500AC),
                                title: isIndonesian ? 'Sorotan Topik AI' : 'Topic Highlights',
                                onTap: () => _showNotice(
                                  isIndonesian ? 'Sorotan Topik AI' : 'Topic Highlights',
                                  isIndonesian
                                      ? 'Ringkasan mingguan topik kecerdasan buatan terpopuler.'
                                      : 'Weekly curated summaries of trending AI innovations and workflows.',
                                ),
                              ),
                            ])
                                .animate()
                                .fadeIn(delay: 150.ms, duration: 300.ms)
                                .slideY(begin: 0.05, end: 0, duration: 300.ms),

                            const SizedBox(height: 24),

                            // Section 3: TEST & RECENT NOTIFICATIONS
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(left: 4),
                                  child: Text(
                                    LocaleService.tr('notif_in_app'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF94A3B8),
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () {
                                    final randomCode =
                                        (1000 + math.Random().nextInt(9000)).toString();
                                    InAppNotificationService.show(
                                      context: context,
                                      title: isIndonesian ? 'Simulasi Kode OTP' : 'OTP Code Simulation',
                                      message: isIndonesian
                                          ? 'Ini adalah simulasi notifikasi kode verifikasi in-app.'
                                          : 'This is an in-app verification code test notification.',
                                      otpCode: randomCode,
                                      actionLabel: isIndonesian ? '⚡ Salin Kode' : '⚡ Copy Code',
                                      onAction: () {
                                        Clipboard.setData(
                                            ClipboardData(text: randomCode));
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isIndonesian
                                                  ? 'Kode $randomCode disalin ke clipboard!'
                                                  : 'Code $randomCode copied to clipboard!',
                                            ),
                                            backgroundColor: AppTheme.primaryPink,
                                            behavior: SnackBarBehavior.floating,
                                            shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14)),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 4),
                                    child: Text(
                                      LocaleService.tr('notif_test'),
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primaryPink,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),

                            StreamBuilder<List<InAppNotificationItem>>(
                              stream: InAppNotificationService().historyStream,
                              initialData: InAppNotificationService().history,
                              builder: (context, snapshot) {
                                final notifs = snapshot.data ?? [];
                                if (notifs.isEmpty) {
                                  return _buildCard([
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 18, vertical: 16),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF1F5F9),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: const Icon(
                                              LucideIcons.bell,
                                              size: 18,
                                              color: Color(0xFF94A3B8),
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Text(
                                              isIndonesian
                                                  ? 'Belum ada notifikasi tersimpan'
                                                  : 'No saved notifications yet',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                                color: Color(0xFF64748B),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ]);
                                }

                                return _buildCard(
                                  notifs.take(5).map((item) {
                                    final isLast = item == notifs.take(5).last;
                                    return Column(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16, vertical: 12),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Container(
                                                width: 36,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  gradient:
                                                      AppTheme.primaryButtonGradient,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: const Center(
                                                  child: Icon(
                                                    LucideIcons.bellRing,
                                                    size: 17,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      children: [
                                                        Text(
                                                          item.title,
                                                          style: const TextStyle(
                                                            fontSize: 13.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: Color(0xFF1E293B),
                                                          ),
                                                        ),
                                                        const Spacer(),
                                                        if (item.otpCode != null)
                                                          Container(
                                                            padding: const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 6,
                                                                vertical: 2),
                                                            decoration: BoxDecoration(
                                                              color: const Color(
                                                                  0xFFFFF0F8),
                                                              borderRadius:
                                                                  BorderRadius
                                                                      .circular(6),
                                                            ),
                                                            child: Text(
                                                              item.otpCode!,
                                                              style: const TextStyle(
                                                                fontSize: 11,
                                                                fontWeight:
                                                                    FontWeight.w800,
                                                                color:
                                                                    Color(0xFFE500AC),
                                                                fontFamily:
                                                                    'monospace',
                                                              ),
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 3),
                                                    Text(
                                                      item.message,
                                                      style: const TextStyle(
                                                        fontSize: 12,
                                                        color: Color(0xFF64748B),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (!isLast) _buildDivider(),
                                      ],
                                    );
                                  }).toList(),
                                );
                              },
                            )
                                .animate()
                                .fadeIn(delay: 200.ms, duration: 300.ms)
                                .slideY(begin: 0.05, end: 0, duration: 300.ms),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSwitchItem({
    required IconData icon,
    required Color iconBg,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onChanged(!value);
        },
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Row(
            children: [
              // Pink Icon without circle background
              SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: Icon(
                    icon,
                    size: 20,
                    color: const Color(0xFFE500AC),
                  ),
                ),
              ),

              const SizedBox(width: 14),

              // Title
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),
              ),

              // App Toggle Switch
              AppToggleSwitch(
                value: value,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavigationItem({
    required IconData icon,
    Color? iconBg,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          child: Row(
            children: [
              // Pink Icon without circle background
              SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: Icon(
                    icon,
                    size: 20,
                    color: const Color(0xFFE500AC),
                  ),
                ),
              ),

              const SizedBox(width: 14),

              // Title
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),
              ),

              // Chevron
              const Icon(
                LucideIcons.chevronRight,
                size: 19,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Divider(
      height: 1,
      thickness: 1,
      indent: 68,
      endIndent: 18,
      color: Color(0xFFF8FAFC),
    );
  }
}
