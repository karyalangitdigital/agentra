import 'dart:io';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../services/locale_service.dart';
import 'edit_profile_screen.dart';
import 'subscription_screen.dart';
import 'data_control_screen.dart';
import 'help_center_screen.dart';
import 'notification_screen.dart';
import 'app_language_screen.dart';
import 'onboarding_screen.dart';
import '../widgets/custom_icons.dart';

class SettingsScreen extends StatefulWidget {
  final UserProfile userProfile;
  final Function(UserProfile updatedProfile) onProfileUpdated;
  final VoidCallback onClearHistory;

  const SettingsScreen({
    super.key,
    required this.userProfile,
    required this.onProfileUpdated,
    required this.onClearHistory,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late UserProfile _profile = widget.userProfile;
  late String _currentLanguage = widget.userProfile.preferredLanguage;
  String _currentTheme = 'Light mode';

  final List<String> _models = [
    'Agentra Neural Core 4.0 (Default)',
    'Agentra Quantum Ultra (Deep Reasoning)',
    'Agentra Vision Engine (Multimodal)',
    'Agentra Local Engine (RTX Node)',
  ];

  @override
  void initState() {
    super.initState();
    _profile = widget.userProfile;
    _currentLanguage = widget.userProfile.preferredLanguage;
    if (_currentLanguage.isNotEmpty) {
      LocaleService().setLanguage(_currentLanguage);
    }
  }

  void _openEditProfileScreen() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => EditProfileScreen(
          userProfile: _profile,
          onProfileUpdated: (updated) {
            setState(() => _profile = updated);
            widget.onProfileUpdated(updated);
          },
        ),
      ),
    );
  }

  void _openSubscriptionScreen() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => SubscriptionScreen(
          userProfile: _profile,
          onProfileUpdated: (updated) {
            setState(() => _profile = updated);
            widget.onProfileUpdated(updated);
          },
        ),
      ),
    );
  }

  void _openDataControlScreen() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => DataControlScreen(
          onClearHistory: widget.onClearHistory,
        ),
      ),
    );
  }

  void _openHelpCenterScreen() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => const HelpCenterScreen(),
      ),
    );
  }

  void _openNotificationScreen() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => const NotificationScreen(),
      ),
    );
  }

  void _openAppLanguageScreen() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => AppLanguageScreen(
          currentLanguage: _profile.preferredLanguage,
          userProfile: _profile,
          onLanguageChanged: (newLang) {
            setState(() {
              _currentLanguage = newLang;
              _profile = _profile.copyWith(preferredLanguage: newLang);
            });
          },
          onProfileUpdated: (updated) {
            setState(() {
              _profile = updated;
              _currentLanguage = updated.preferredLanguage;
            });
            widget.onProfileUpdated(updated);
          },
        ),
      ),
    );
  }

  void _handleLogout() {
    HapticFeedback.heavyImpact();
    final isId = LocaleService().isIndonesian;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        title: Text(
          isId ? 'Keluar dari Akun?' : 'Log Out?',
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: Color(0xFF1E293B),
          ),
        ),
        content: Text(
          isId
              ? 'Apakah Anda yakin ingin keluar dari sesi akun ini?'
              : 'Are you sure you want to log out from this account?',
          style: const TextStyle(color: Color(0xFF64748B), fontSize: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              LocaleService.tr('cancel'),
              style: const TextStyle(color: Color(0xFF64748B)),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await StorageService().logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: Text(
              isId ? 'Keluar' : 'Log Out',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openAiModelModal() {
    HapticFeedback.lightImpact();
    String tempModel = _models.contains(_profile.selectedModel)
        ? _profile.selectedModel
        : _models.first;
    final lmStudioUrlController = TextEditingController(
        text: _profile.lmStudioUrl ?? 'http://192.168.18.8:1234');
    final apiKeyController =
        TextEditingController(text: _profile.openAiApiKey ?? '');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final mediaQuery = MediaQuery.of(ctx);
        final bottomInset = mediaQuery.viewInsets.bottom;
        final bottomNavPadding = mediaQuery.padding.bottom;

        return StatefulBuilder(
          builder: (modalCtx, setModalState) => Container(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 20,
              bottom: math.max(bottomNavPadding, 24.0) + bottomInset + 16.0,
            ),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SafeArea(
              top: false,
              bottom: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E8F0),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                LocaleService.tr('settings_ai_engine_title'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 16),
              // Model Dropdown
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: tempModel,
                    icon: const Icon(LucideIcons.chevronDown,
                        color: Color(0xFF64748B), size: 18),
                    items: _models.map((m) {
                      return DropdownMenuItem(
                        value: m,
                        child: Text(
                          m,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() => tempModel = val);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // LM Studio Server URL Input
              TextField(
                controller: lmStudioUrlController,
                decoration: InputDecoration(
                  labelText: LocaleService.tr('settings_server_url'),
                  hintText: 'http://192.168.18.8:1234',
                  prefixIcon: const Icon(LucideIcons.server, size: 18, color: Color(0xFFE500AC)),
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        const BorderSide(color: Color(0xFFE500AC), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // API Key Input
              TextField(
                controller: apiKeyController,
                decoration: InputDecoration(
                  labelText: LocaleService.tr('settings_api_key'),
                  labelStyle: const TextStyle(color: Color(0xFF64748B)),
                  filled: true,
                  fillColor: const Color(0xFFF8FAFC),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        const BorderSide(color: Color(0xFFE500AC), width: 1.5),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () async {
                    final updated = _profile.copyWith(
                      selectedModel: tempModel,
                      lmStudioUrl: lmStudioUrlController.text.trim().isEmpty
                          ? 'http://192.168.18.8:1234'
                          : lmStudioUrlController.text.trim(),
                      openAiApiKey: apiKeyController.text.trim().isEmpty
                          ? _profile.openAiApiKey
                          : apiKeyController.text.trim(),
                    );
                    setState(() => _profile = updated);
                    await StorageService().saveProfile(updated);
                    widget.onProfileUpdated(updated);
                    if (modalCtx.mounted) Navigator.pop(modalCtx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE500AC),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    elevation: 0,
                  ),
                  child: Text(
                    LocaleService.tr('settings_save_btn'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  },
);
}

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.languageNotifier,
      builder: (context, currentLang, _) {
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top spacing
                    SizedBox(height: math.max(topPadding, 16.0) + 12.0),

                    // Fixed Top Navigation Header with Back Button
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        children: [
                          InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(12),
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(
                                LucideIcons.chevronLeft,
                                size: 24,
                                color: Color(0xFF1E293B),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            LocaleService.tr('settings_title'),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                              letterSpacing: -0.3,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Scrollable Content
                    Expanded(
                      child: SingleChildScrollView(
                        clipBehavior: Clip.hardEdge,
                        physics: const ClampingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // User Profile Card
                            _buildUserProfileCard()
                                .animate()
                                .fadeIn(duration: 400.ms)
                                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                            const SizedBox(height: 18),

                            // APPLICATION Section
                            _buildSectionTitle(LocaleService.tr('settings_app_section'))
                                .animate()
                                .fadeIn(delay: 100.ms, duration: 400.ms),
                            const SizedBox(height: 6),
                            _buildApplicationCard()
                                .animate()
                                .fadeIn(delay: 200.ms, duration: 500.ms)
                                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                            const SizedBox(height: 20),

                            // ABOUT Section
                            _buildSectionTitle(LocaleService.tr('settings_about_section'))
                                .animate()
                                .fadeIn(delay: 300.ms, duration: 400.ms),
                            const SizedBox(height: 6),
                            _buildAboutCard()
                                .animate()
                                .fadeIn(delay: 400.ms, duration: 500.ms)
                                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                            const SizedBox(height: 28),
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

  // Section Header Title (e.g. APPLICATION, ABOUT)
  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF94A3B8),
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildAvatarImageWidget({
    required double size,
    required double fontSize,
  }) {
    final avatar = _profile.avatarUrl;
    final displayName = _profile.name.isNotEmpty ? _profile.name : 'User';

    Widget buildInitial() {
      return Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE500AC), Color(0xFF9333EA)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Text(
            displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U',
            style: TextStyle(
              color: Colors.white,
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
    }

    if (avatar != null && avatar.isNotEmpty) {
      if (avatar.startsWith('http://') || avatar.startsWith('https://')) {
        return Image.network(
          avatar,
          fit: BoxFit.cover,
          width: size,
          height: size,
          errorBuilder: (context, error, stackTrace) => buildInitial(),
        );
      } else {
        final file = File(avatar);
        if (file.existsSync()) {
          return Image.file(
            file,
            fit: BoxFit.cover,
            width: size,
            height: size,
            errorBuilder: (context, error, stackTrace) => buildInitial(),
          );
        }
      }
    }

    return Image.asset(
      'assets/images/user_avatar.jpg',
      fit: BoxFit.cover,
      width: size,
      height: size,
      errorBuilder: (context, error, stackTrace) => buildInitial(),
    );
  }

  // Top User Profile Card
  Widget _buildUserProfileCard() {
    final displayName = _profile.name.isNotEmpty ? _profile.name : 'User';
    final displayEmail = _profile.email.isNotEmpty ? _profile.email : 'user@chatai.com';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // Circle Avatar
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFF1F5F9), width: 1.5),
            ),
            child: ClipOval(
              child: _buildAvatarImageWidget(size: 44, fontSize: 17),
            ),
          ),

          const SizedBox(width: 12),

          // User Name & Email
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  displayEmail,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w400,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),

          // Magenta Pink Circular Edit Button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openEditProfileScreen,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFE500AC),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: SvgPicture.string(
                    '''<svg width="16" height="16" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M11.4925 2.78857H7.75349C4.67849 2.78857 2.75049 4.96557 2.75049 8.04757V16.3616C2.75049 19.4436 4.66949 21.6206 7.75349 21.6206H16.5775C19.6625 21.6206 21.5815 19.4436 21.5815 16.3616V12.3336" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/><path fill-rule="evenodd" clip-rule="evenodd" d="M8.828 10.9205L16.301 3.4475C17.232 2.5175 18.741 2.5175 19.672 3.4475L20.889 4.6645C21.82 5.5955 21.82 7.1055 20.889 8.0355L13.38 15.5445C12.973 15.9515 12.421 16.1805 11.845 16.1805H8.099L8.193 12.4005C8.207 11.8445 8.434 11.3145 8.828 10.9205Z" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/><path d="M15.1654 4.60205L19.7314 9.16805" stroke="#FFFFFF" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>''',
                    width: 16,
                    height: 16,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Application Settings Card
  Widget _buildApplicationCard() {
    final themeLabel = _currentTheme == 'Light mode'
        ? LocaleService.tr('settings_light_mode')
        : LocaleService.tr('settings_dark_mode');

    final subLabel = (_profile.isPremium == true)
        ? (_profile.subscriptionPlan ?? LocaleService.tr('settings_pro_plan'))
        : LocaleService.tr('settings_free_plan');

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
        children: [
          // 1. Theme
          _buildMenuItem(
            icon: LucideIcons.sun,
            title: LocaleService.tr('settings_theme'),
            trailingText: themeLabel,
            showChevron: true,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _currentTheme = _currentTheme == 'Light mode' ? 'Dark mode' : 'Light mode';
              });
            },
          ),
          _buildDivider(),

          // 2. Subscription
          _buildMenuItem(
            customIcon: const SubscriptionCustomIcon(size: 20, color: Color(0xFFE500AC)),
            title: LocaleService.tr('settings_subscription'),
            trailingText: subLabel,
            showChevron: true,
            onTap: _openSubscriptionScreen,
          ),
          _buildDivider(),

          // 3. AI Model
          _buildMenuItem(
            icon: LucideIcons.bot,
            title: LocaleService.tr('settings_ai_model'),
            trailingText: _profile.selectedModel.split('/').last,
            showChevron: true,
            onTap: _openAiModelModal,
          ),
          _buildDivider(),

          // 4. Notification
          _buildMenuItem(
            icon: LucideIcons.bell,
            title: LocaleService.tr('settings_notification'),
            showChevron: true,
            onTap: _openNotificationScreen,
          ),
          _buildDivider(),

          // 5. Data Controls
          _buildMenuItem(
            icon: LucideIcons.database,
            title: LocaleService.tr('settings_data_controls'),
            showChevron: true,
            onTap: _openDataControlScreen,
          ),
          _buildDivider(),

          // 6. App Language
          _buildMenuItem(
            icon: LucideIcons.languages,
            title: LocaleService.tr('settings_app_language'),
            trailingText: _currentLanguage,
            showChevron: true,
            onTap: _openAppLanguageScreen,
          ),
        ],
      ),
    );
  }

  // About Settings Card
  Widget _buildAboutCard() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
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
        children: [
          // 1. Help Center
          _buildMenuItem(
            icon: LucideIcons.messageCircleQuestion,
            title: LocaleService.tr('settings_help_center'),
            showChevron: true,
            onTap: _openHelpCenterScreen,
          ),
          _buildDivider(),

          // 2. Terms of Use
          _buildMenuItem(
            icon: LucideIcons.fileText,
            title: LocaleService.tr('settings_terms'),
            showChevron: true,
            onTap: () {
              HapticFeedback.lightImpact();
            },
          ),
          _buildDivider(),

          // 3. Privacy Policy
          _buildMenuItem(
            icon: LucideIcons.lock,
            title: LocaleService.tr('settings_privacy'),
            showChevron: true,
            onTap: () {
              HapticFeedback.lightImpact();
            },
          ),
          _buildDivider(),

          // 4. License
          _buildMenuItem(
            icon: LucideIcons.bookOpen,
            title: LocaleService.tr('settings_license'),
            showChevron: true,
            onTap: () {
              HapticFeedback.lightImpact();
            },
          ),
          _buildDivider(),

          // 5. Log Out
          _buildMenuItem(
            icon: LucideIcons.logOut,
            title: LocaleService().isIndonesian ? 'Keluar dari Akun' : 'Log Out',
            textColor: const Color(0xFFEF4444),
            iconColor: const Color(0xFFEF4444),
            showChevron: false,
            onTap: _handleLogout,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    IconData? icon,
    Widget? customIcon,
    required String title,
    String? trailingText,
    Widget? customTrailing,
    Color? textColor,
    Color? iconColor,
    bool showChevron = true,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          child: Row(
            children: [
              // Icon
              SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: customIcon ??
                      (icon != null
                          ? Icon(
                              icon,
                              size: 20,
                              color: iconColor ?? const Color(0xFFE500AC),
                            )
                          : const SizedBox.shrink()),
                ),
              ),

              const SizedBox(width: 14),

              // Title
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textColor ?? const Color(0xFF1E293B),
                  ),
                ),
              ),

              // Trailing Content
              if (customTrailing != null)
                customTrailing
              else ...[
                if (trailingText != null) ...[
                  Text(
                    trailingText,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (showChevron)
                  const Icon(
                    LucideIcons.chevronRight,
                    size: 16,
                    color: Color(0xFFCBD5E1),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 18),
      child: Divider(
        height: 1,
        thickness: 1,
        color: Color(0xFFF8FAFC),
      ),
    );
  }
}
