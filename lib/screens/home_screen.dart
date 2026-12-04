import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../models/chat_session.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../services/locale_service.dart';
import '../services/in_app_notification_service.dart';
import '../widgets/custom_icons.dart';
import '../widgets/gradient_background.dart';
import 'automation_gallery_screen.dart';
import 'chat_screen.dart';
import 'recently_chat_screen.dart';
import 'saved_chats_screen.dart';
import 'register_screen.dart';
import 'voice_stt_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserProfile userProfile;

  const HomeScreen({
    super.key,
    required this.userProfile,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  late UserProfile _currentProfile = widget.userProfile;

  List<Map<String, dynamic>> get _automationCards =>
      LocaleService.getAutomationCards();

  // Real Recent Chat Sessions per User
  List<ChatSession> _recentSessions = [];
  StreamSubscription? _sessionUpdatesSub;

  @override
  void initState() {
    super.initState();
    _currentProfile = widget.userProfile;
    if (_currentProfile.preferredLanguage.isNotEmpty) {
      LocaleService().setLanguage(_currentProfile.preferredLanguage);
    }
    _loadRecentChats();

    // Listen for real-time chat updates across the app
    _sessionUpdatesSub = StorageService().sessionUpdatesStream.listen((userKey) {
      if (mounted) {
        _loadRecentChats();
      }
    });
  }

  Future<void> _loadRecentChats() async {
    try {
      final active = await StorageService().loadProfile();
      if (active.email.isNotEmpty && !active.isGuest) {
        _currentProfile = active;
      }
    } catch (_) {}

    final userKey = StorageService.getUserStorageKey(_currentProfile);
    final sessions = await StorageService().getUserChatSessions(userKey);
    if (mounted) {
      setState(() {
        _recentSessions = sessions;
      });
    }
  }

  @override
  void dispose() {
    _sessionUpdatesSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _openChat({
    String? initialPrompt,
    bool isNewChat = false,
    String? sessionId,
  }) async {
    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ChatScreen(
          userProfile: _currentProfile,
          initialPrompt: initialPrompt,
          isNewChat: isNewChat,
          sessionId: sessionId,
        ),
      ),
    );
    _loadRecentChats();
  }

  void _openGallery() async {
    HapticFeedback.lightImpact();
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => ChatScreen(
              userProfile: _currentProfile,
              isNewChat: true,
              initialImagePath: image.path,
            ),
          ),
        );
        _loadRecentChats();
      }
    } catch (e) {
      if (mounted) {
        InAppNotificationService.showNotice(
          message: LocaleService().isIndonesian
              ? 'Gagal memilih foto: $e'
              : 'Failed to pick image: $e',
          type: NotificationType.alert,
        );
      }
    }
  }

  void _openVoiceSTT() async {
    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => VoiceSttScreen(
          userProfile: _currentProfile,
        ),
      ),
    );
    _loadRecentChats();
  }

  void _openRegister() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => const RegisterScreen(),
      ),
    );
  }

  void _openRecentlyChat() async {
    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => RecentlyChatScreen(
          userProfile: _currentProfile,
        ),
      ),
    );
    _loadRecentChats();
  }

  void _openSavedChats() async {
    HapticFeedback.lightImpact();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => SavedChatsScreen(
          userProfile: _currentProfile,
          onProfileUpdated: (updated) => setState(() => _currentProfile = updated),
        ),
      ),
    );
    _loadRecentChats();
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
            backgroundColor: Colors.transparent,
            extendBodyBehindAppBar: true,
            body: GradientBackground(
              child: SafeArea(
                top: false,
                bottom: true,
                child: SizedBox(
                  width: double.infinity,
                  height: double.infinity,
                  child: Stack(
                    children: [
                      // Layer 1: Scrollable Content
                      Positioned.fill(
                        child: SingleChildScrollView(
                          clipBehavior: Clip.hardEdge,
                          physics: const ClampingScrollPhysics(),
                          padding: EdgeInsets.only(
                            left: 20,
                            right: 20,
                            top: math.max(topPadding, 16.0) + 58.0,
                            bottom: 24.0,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              // Hero Logo Agentra (Pink Circle)
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  gradient: AppTheme.primaryButtonGradient,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primaryPink.withValues(alpha: 0.35),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(9.0),
                                    child: ClipOval(
                                      child: Image.asset(
                                        'assets/images/logo_agentra.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (context, error, stackTrace) => const Icon(
                                          LucideIcons.bot,
                                          size: 26,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              )
                                  .animate()
                                  .fadeIn(duration: 450.ms)
                                  .scale(begin: const Offset(0.8, 0.8), end: const Offset(1, 1), curve: Curves.easeOutBack),

                              const SizedBox(height: 14),

                              // Headline Title
                              Text(
                                LocaleService.tr('home_headline'),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textDark,
                                  letterSpacing: -0.2,
                                ),
                              )
                                  .animate()
                                  .fadeIn(duration: 500.ms)
                                  .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

                              const SizedBox(height: 18),

                              // 1. Main Action Card (Input + Quick Chips + New Chat Button)
                              _buildMainCard()
                                  .animate()
                                  .fadeIn(delay: 250.ms, duration: 500.ms)
                                  .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),

                              const SizedBox(height: 16),

                              // 2. Automation Section
                              _buildSectionHeader(
                                title: LocaleService.tr('home_automation'),
                                onSeeAll: () {
                                  HapticFeedback.lightImpact();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (ctx) => AutomationGalleryScreen(
                                          userProfile: _currentProfile),
                                    ),
                                  );
                                },
                              ).animate().fadeIn(delay: 350.ms, duration: 500.ms),

                              const SizedBox(height: 12),

                              _buildAutomationList()
                                  .animate()
                                  .fadeIn(delay: 450.ms, duration: 500.ms)
                                  .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                              const SizedBox(height: 16),

                              // 3. Recently Chat Section
                              _buildSectionHeader(
                                title: LocaleService.tr('home_recently_chat'),
                                onSeeAll: _openRecentlyChat,
                              ).animate().fadeIn(delay: 550.ms, duration: 500.ms),

                              const SizedBox(height: 12),

                              _buildRecentlyChatList()
                                  .animate()
                                  .fadeIn(delay: 650.ms, duration: 500.ms)
                                  .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                              // Bottom spacing
                              const SizedBox(height: 24.0),
                            ],
                          ),
                        ),
                      ),

                      // Layer 2: Floating Top Navigation Bar (Menu & Register)
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Container(
                          padding: EdgeInsets.only(
                            top: math.max(topPadding, 16.0) + 6.0,
                            bottom: 8.0,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                // Sidebar Menu Button (Opens Saved Chats)
                                InkWell(
                                  onTap: _openSavedChats,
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
                                        LucideIcons.menu,
                                        size: 19,
                                        color: AppTheme.textDark,
                                      ),
                                    ),
                                  ),
                                ),

                                // Top Right: If user is logged in -> New Chat Icon Button (opens new chat)
                                // Otherwise (Guest) -> Register Button
                                if (!_currentProfile.isGuest &&
                                    _currentProfile.email.isNotEmpty)
                                  InkWell(
                                    onTap: () => _openChat(isNewChat: true),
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
                                        child: NewChatSquareIcon(
                                          size: 19,
                                          color: AppTheme.textDark,
                                        ),
                                      ),
                                    ),
                                  )
                                else
                                  InkWell(
                                    onTap: _openRegister,
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 7.5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE500AC),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Text(
                                        LocaleService.tr('home_register'),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                          letterSpacing: -0.2,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  // Main Card with Input, Quick Category Chips, and New Chat button
  Widget _buildMainCard() {
    final hint = LocaleService.tr('home_input_hint');
    final brainstormLabel = LocaleService.tr('home_chip_brainstorm');
    final imageLabel = LocaleService.tr('home_chip_image');
    final codeLabel = LocaleService.tr('home_chip_code');
    final newChatBtn = LocaleService.tr('home_new_chat');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE500AC).withValues(alpha: 0.04),
            blurRadius: 20,
            spreadRadius: 0,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            spreadRadius: 0,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search / Input Box
          Container(
            height: 44,
            padding: const EdgeInsets.only(left: 14, right: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFAFAFA),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    textAlignVertical: TextAlignVertical.center,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textDark,
                      height: 1.2,
                    ),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (text) {
                      if (text.trim().isNotEmpty) {
                         final query = text.trim();
                        _searchController.clear();
                        _openChat(initialPrompt: query);
                      }
                    },
                    decoration: InputDecoration(
                      hintText: hint,
                      hintStyle: const TextStyle(
                        fontSize: 14,
                        color: Color(0xFFB0BEC5),
                        fontWeight: FontWeight.w400,
                        height: 1.2,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Gallery / Image Icon
                InkWell(
                  onTap: _openGallery,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(4.0),
                    child: PhotoLibraryCustomIcon(
                      size: 20,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // Mic Icon (STT)
                InkWell(
                  onTap: _openVoiceSTT,
                  borderRadius: BorderRadius.circular(12),
                  child: const Padding(
                    padding: EdgeInsets.all(4.0),
                    child: MicCustomIcon(
                      size: 20,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Quick Category Chips: Brainstorm, Image, Code
          Row(
            children: [
              Expanded(
                child: _buildQuickChip(
                  icon: LucideIcons.lightbulb,
                  iconColor: const Color(0xFFF59E0B), // Orange/Amber
                  label: brainstormLabel,
                  onTap: () => _openChat(
                    initialPrompt: LocaleService().isIndonesian
                        ? 'Bantu saya mencari dan mengembangkan ide-ide kreatif dan inovatif.'
                        : "Let's brainstorm creative and innovative ideas.",
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuickChip(
                  customIcon: const PhotoLibraryCustomIcon(
                    size: 15,
                    color: Color(0xFF10B981),
                  ),
                  label: imageLabel,
                  onTap: () => _openChat(
                    initialPrompt: LocaleService().isIndonesian
                        ? 'Buat prompt gambar visual yang menarik dan estetik.'
                        : 'Create an engaging and aesthetic visual image prompt.',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildQuickChip(
                  customIcon: const CodeCustomIcon(
                    size: 15,
                    color: Color(0xFF3B82F6),
                  ),
                  label: codeLabel,
                  onTap: () => _openChat(
                    initialPrompt: LocaleService().isIndonesian
                        ? 'Bantu saya menulis kode program yang efisien dan clean.'
                        : 'Help me write clean and efficient programming code.',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Primary 'New Chat' Button
          Container(
            width: double.infinity,
            height: 50,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(25),
                onTap: () => _openChat(isNewChat: true),
                child: Center(
                  child: Text(
                    newChatBtn,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Quick category pill button
  Widget _buildQuickChip({
    IconData? icon,
    Widget? customIcon,
    Color? iconColor,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (customIcon != null)
                customIcon
              else if (icon != null)
                Icon(icon, size: 15, color: iconColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Section Header: Title + See all
  Widget _buildSectionHeader({
    required String title,
    required VoidCallback onSeeAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
            letterSpacing: -0.2,
          ),
        ),
        InkWell(
          onTap: onSeeAll,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Text(
              LocaleService.tr('see_all'),
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFFE500AC),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Automation Cards (Horizontal Slideable List with up to 10 cards)
  Widget _buildAutomationList() {
    return SizedBox(
      height: 148,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        physics: const ClampingScrollPhysics(),
        itemCount: _automationCards.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final card = _automationCards[index];
          return SizedBox(
            width: 168,
            child: _buildAutomationCard(
              title: card['title']!,
              subtitle: card['subtitle']!,
              prompt: card['prompt']!,
            ),
          );
        },
      ),
    );
  }

  Widget _buildAutomationCard({
    required String title,
    required String subtitle,
    required String prompt,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 10,
            spreadRadius: 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openChat(initialPrompt: prompt),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Pink Quote Icon
              SvgPicture.string(
                '''<svg width="16" height="16" viewBox="0 0 24 24" fill="none" xmlns="http://www.w3.org/2000/svg">
<path d="M6.94664 18.1774C6.94624 18.1776 6.94586 18.1778 6.62567 17.5021L6.94664 18.1774C6.71429 18.2875 6.44096 18.2713 6.22368 18.1338C6.0064 17.9963 5.87469 17.7571 5.87469 17.5V14.9428C3.67613 14.5844 1.99805 12.6765 1.99805 10.3766C1.99805 7.82142 4.06947 5.75 6.62469 5.75C9.17992 5.75 11.2513 7.82142 11.2513 10.3766C11.2513 13.222 10.202 15.1727 9.13017 16.4114C8.59826 17.0262 8.06521 17.461 7.66099 17.7445C7.45857 17.8864 7.28741 17.9911 7.16329 18.062C7.1012 18.0974 7.05074 18.1245 7.01389 18.1437C6.99546 18.1532 6.98041 18.1608 6.969 18.1665L6.95462 18.1735L6.94953 18.176L6.94664 18.1774Z" fill="#E500AC"/>
<path d="M17.6966 18.1774C17.6962 18.1776 17.6959 18.1778 17.3747 17.5L17.6966 18.1774C17.4643 18.2875 17.191 18.2713 16.9737 18.1338C16.7564 17.9963 16.6247 17.7571 16.6247 17.5V14.9428C14.4261 14.5844 12.748 12.6765 12.748 10.3766C12.748 7.82142 14.8195 5.75 17.3747 5.75C19.9299 5.75 22.0013 7.82142 22.0013 10.3766C22.0013 13.222 20.952 15.1727 19.8802 16.4114C19.3483 17.0262 18.8152 17.461 18.411 17.7445C18.2086 17.8864 18.0374 17.9911 17.9133 18.062C17.8512 18.0974 17.8007 18.1245 17.7639 18.1437C17.7455 18.1532 17.7304 18.1608 17.719 18.1665L17.7046 18.1735L17.6995 18.176L17.6966 18.1774Z" fill="#E500AC"/>
</svg>''',
                width: 16,
                height: 16,
              ),
              const SizedBox(height: 6),

              // Title
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              const SizedBox(height: 3),

              // Subtitle / Question
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF64748B),
                  height: 1.25,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          // Generate Pill Button
          Container(
            width: double.infinity,
            height: 30,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(15),
                onTap: () => _openChat(initialPrompt: prompt),
                child: Center(
                  child: Text(
                    LocaleService.tr('generate_btn'),
                    style: const TextStyle(
                      fontSize: 12,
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

  // Recently Chat Items (Vertical List synced per user)
  Widget _buildRecentlyChatList() {
    if (_recentSessions.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFE500AC).withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: MessagesCustomIcon(
                  size: 19,
                  color: Color(0xFFE500AC),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              LocaleService.tr('home_no_recent_chats'),
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 3),
            Text(
              LocaleService().isIndonesian
                  ? 'Mulai obrolan pertama Anda dengan Agentra'
                  : 'Start your first conversation with Agentra',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _recentSessions.take(5).map((session) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFF1F5F9),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                spreadRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _openChat(sessionId: session.id),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    // Pink Rounded Chat Icon
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE500AC).withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(
                        child: MessagesCustomIcon(
                          size: 18,
                          color: Color(0xFFE500AC),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Title and Last Message Preview
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  session.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                session.formattedTime,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            session.lastMessage.isNotEmpty
                                ? session.lastMessage
                                : (LocaleService().isIndonesian
                                    ? 'Ketuk untuk melanjutkan percakapan'
                                    : 'Tap to continue conversation'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
