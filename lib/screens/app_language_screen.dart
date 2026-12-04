import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../services/locale_service.dart';
import '../services/in_app_notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/app_toggle_switch.dart';

class AppLanguageScreen extends StatefulWidget {
  final String currentLanguage;
  final UserProfile? userProfile;
  final ValueChanged<String>? onLanguageChanged;
  final ValueChanged<UserProfile>? onProfileUpdated;

  const AppLanguageScreen({
    super.key,
    this.currentLanguage = 'Indonesia',
    this.userProfile,
    this.onLanguageChanged,
    this.onProfileUpdated,
  });

  @override
  State<AppLanguageScreen> createState() => _AppLanguageScreenState();
}

class _AppLanguageScreenState extends State<AppLanguageScreen> {
  bool _isAutomatic = false;
  String _selectedLanguage = 'Indonesia';
  bool _useAppLanguage = true;
  bool _autoTranslate = true;

  final List<Map<String, String>> _languages = const [
    {'name': 'Indonesia', 'flag': '🇮🇩', 'native': 'Bahasa Indonesia'},
    {'name': 'English', 'flag': '🇬🇧', 'native': 'English'},
  ];

  @override
  void initState() {
    super.initState();
    final initialLang = widget.userProfile?.preferredLanguage ?? widget.currentLanguage;
    _autoTranslate = widget.userProfile?.autoTranslate ?? true;

    if (initialLang == 'Automatic (English)') {
      _isAutomatic = true;
      _selectedLanguage = 'English';
    } else if (initialLang == 'English') {
      _isAutomatic = false;
      _selectedLanguage = 'English';
    } else {
      _isAutomatic = false;
      _selectedLanguage = initialLang.isNotEmpty ? initialLang : 'Indonesia';
    }
    LocaleService().setLanguage(initialLang);
  }

  bool get _isIndonesian =>
      !_isAutomatic && _selectedLanguage.toLowerCase() == 'indonesia';

  void _saveLanguagePreference({
    required String language,
    required bool autoTranslate,
  }) async {
    LocaleService().setLanguage(language);
    widget.onLanguageChanged?.call(language);

    if (widget.userProfile != null) {
      final updated = widget.userProfile!.copyWith(
        preferredLanguage: language,
        autoTranslate: autoTranslate,
      );
      await StorageService().saveProfile(updated);
      widget.onProfileUpdated?.call(updated);
    }
  }

  void _selectLanguage(String language) {
    HapticFeedback.selectionClick();
    setState(() {
      _isAutomatic = false;
      _selectedLanguage = language;
    });

    _saveLanguagePreference(
      language: language,
      autoTranslate: _autoTranslate,
    );

    final noticeMsg = language == 'Indonesia'
        ? 'Bahasa aplikasi diubah ke Bahasa Indonesia. Terjemahan otomatis aktif.'
        : 'App language set to $language. Automatic translation active.';

    InAppNotificationService.showNotice(
      message: noticeMsg,
      type: NotificationType.success,
    );
  }

  void _toggleAutomatic(bool value) {
    HapticFeedback.selectionClick();
    setState(() {
      _isAutomatic = value;
      if (value) {
        _selectedLanguage = 'English';
      } else {
        _selectedLanguage = 'Indonesia';
      }
    });

    final lang = value ? 'Automatic (English)' : 'Indonesia';
    _saveLanguagePreference(
      language: lang,
      autoTranslate: _autoTranslate,
    );

    final noticeMsg = value
        ? 'Automatic mode enabled (English default). Auto-translation active.'
        : 'Pengaturan otomatis dinonaktifkan. Bahasa Indonesia aktif.';

    InAppNotificationService.showNotice(
      message: noticeMsg,
      type: NotificationType.success,
    );
  }

  void _toggleAutoTranslate(bool value) {
    HapticFeedback.selectionClick();
    setState(() {
      _autoTranslate = value;
    });

    _saveLanguagePreference(
      language: _isAutomatic ? 'Automatic (English)' : _selectedLanguage,
      autoTranslate: value,
    );

    final noticeMsg = _isIndonesian
        ? (value
            ? 'Fitur terjemahan otomatis percakapan diaktifkan.'
            : 'Fitur terjemahan otomatis dinonaktifkan.')
        : (value
            ? 'Auto-translation for chat conversations enabled.'
            : 'Auto-translation for chat conversations disabled.');

    InAppNotificationService.showNotice(
      message: noticeMsg,
      type: NotificationType.message,
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.languageNotifier,
      builder: (context, currentLang, _) {
        final screenTitle = LocaleService.tr('lang_title');
        final autoTitle = LocaleService.tr('lang_auto_title');
        final autoDesc = LocaleService.tr('lang_auto_desc');
        final useAppLangTitle = LocaleService.tr('lang_use_app_lang');
        final autoTranslateTitle = LocaleService.tr('lang_auto_translate');
        final autoTranslateSubtitle = LocaleService.tr('lang_auto_translate_desc');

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
                                  LucideIcons.chevronLeft,
                                  size: 20,
                                  color: AppTheme.textDark,
                                ),
                              ),
                            ),
                          ),

                          // Screen Title
                          Text(
                            screenTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E293B),
                              letterSpacing: -0.3,
                            ),
                          ),

                          // Spacing placeholder for balanced centering
                          const SizedBox(width: 38),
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
                            // 1. Automatic Switch Card
                            Container(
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
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => _toggleAutomatic(!_isAutomatic),
                                  borderRadius: BorderRadius.circular(22),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 13,
                                    ),
                                    child: Row(
                                      children: [
                                        // UK Circular Flag Badge
                                        _buildFlagCircle('🇬🇧'),

                                        const SizedBox(width: 14),

                                        // Title
                                        Expanded(
                                          child: Text(
                                            autoTitle,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF1E293B),
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                        ),

                                        // App Toggle Switch
                                        AppToggleSwitch(
                                          value: _isAutomatic,
                                          onChanged: _toggleAutomatic,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 250.ms)
                                .slideY(begin: 0.05, end: 0, duration: 250.ms),

                            const SizedBox(height: 10),

                            // Description
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(
                                autoDesc,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1.45,
                                  color: Color(0xFF64748B),
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ),

                            const SizedBox(height: 20),

                            // 2. Language Selection Card
                            Container(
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
                                children: List.generate(_languages.length, (index) {
                                  final lang = _languages[index];
                                  final langName = lang['name'] ?? '';
                                  final langFlag = lang['flag'] ?? '🌐';
                                  final langNative = lang['native'] ?? langName;
                                  final isSelected = !_isAutomatic &&
                                      _selectedLanguage == langName;
                                  final isLast = index == _languages.length - 1;

                                  return Column(
                                    children: [
                                      Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          onTap: () => _selectLanguage(langName),
                                          borderRadius: BorderRadius.circular(22),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 18,
                                              vertical: 13,
                                            ),
                                            child: Row(
                                              children: [
                                                _buildFlagCircle(langFlag),
                                                const SizedBox(width: 14),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        langName,
                                                        style: const TextStyle(
                                                          fontSize: 15.5,
                                                          fontWeight: FontWeight.w600,
                                                          color: Color(0xFF1E293B),
                                                          letterSpacing: -0.2,
                                                        ),
                                                      ),
                                                      if (langNative != langName)
                                                        Text(
                                                          langNative,
                                                          style: const TextStyle(
                                                            fontSize: 12,
                                                            color: Color(0xFF94A3B8),
                                                            fontWeight: FontWeight.w400,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                                // Radio Circle Indicator
                                                Container(
                                                  width: 22,
                                                  height: 22,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: isSelected
                                                          ? const Color(0xFFE500AC)
                                                          : const Color(0xFFE2E8F0),
                                                      width: isSelected ? 6 : 1.5,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (!isLast)
                                        const Divider(
                                          height: 1,
                                          thickness: 1,
                                          indent: 68,
                                          endIndent: 18,
                                          color: Color(0xFFF8FAFC),
                                        ),
                                    ],
                                  );
                                }),
                              ),
                            )
                                .animate()
                                .fadeIn(delay: 100.ms, duration: 250.ms)
                                .slideY(begin: 0.05, end: 0, duration: 250.ms),

                            const SizedBox(height: 20),

                            // 3. Auto-Translate Chat Messages Card
                            Container(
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
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () => _toggleAutoTranslate(!_autoTranslate),
                                  borderRadius: BorderRadius.circular(22),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 13,
                                    ),
                                    child: Row(
                                      children: [
                                        // Pink Language/Translate Icon
                                        const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: Center(
                                            child: Icon(
                                              LucideIcons.languages,
                                              size: 20,
                                              color: Color(0xFFE500AC),
                                            ),
                                          ),
                                        ),

                                        const SizedBox(width: 14),

                                        // Title & Subtitle
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                autoTranslateTitle,
                                                style: const TextStyle(
                                                  fontSize: 15.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: Color(0xFF1E293B),
                                                  letterSpacing: -0.2,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                autoTranslateSubtitle,
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  color: Color(0xFF94A3B8),
                                                  fontWeight: FontWeight.w400,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),

                                        const SizedBox(width: 8),

                                        // App Toggle Switch
                                        AppToggleSwitch(
                                          value: _autoTranslate,
                                          onChanged: _toggleAutoTranslate,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                                .animate()
                                .fadeIn(delay: 150.ms, duration: 250.ms)
                                .slideY(begin: 0.05, end: 0, duration: 250.ms),

                            const SizedBox(height: 14),

                            // 4. Use App Language Card
                            Container(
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
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    setState(() => _useAppLanguage = !_useAppLanguage);
                                  },
                                  borderRadius: BorderRadius.circular(22),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 13,
                                    ),
                                    child: Row(
                                      children: [
                                        // Pink Audio Waveform Icon without circle background
                                        const SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: Center(
                                            child: Icon(
                                              LucideIcons.audioLines,
                                              size: 20,
                                              color: Color(0xFFE500AC),
                                            ),
                                          ),
                                        ),

                                        const SizedBox(width: 14),

                                        // Title
                                        Expanded(
                                          child: Text(
                                            useAppLangTitle,
                                            style: const TextStyle(
                                              fontSize: 15.5,
                                              fontWeight: FontWeight.w600,
                                              color: Color(0xFF1E293B),
                                              letterSpacing: -0.2,
                                            ),
                                          ),
                                        ),

                                        // App Toggle Switch
                                        AppToggleSwitch(
                                          value: _useAppLanguage,
                                          onChanged: (val) {
                                            setState(() => _useAppLanguage = val);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            )
                                .animate()
                                .fadeIn(delay: 200.ms, duration: 250.ms)
                                .slideY(begin: 0.05, end: 0, duration: 250.ms),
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

  Widget _buildFlagCircle(String flagEmoji) {
    return Container(
      width: 36,
      height: 36,
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Text(
          flagEmoji,
          style: const TextStyle(fontSize: 20),
        ),
      ),
    );
  }
}
