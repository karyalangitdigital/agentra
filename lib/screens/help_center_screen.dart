import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../services/locale_service.dart';

class HelpCenterScreen extends StatefulWidget {
  const HelpCenterScreen({super.key});

  @override
  State<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends State<HelpCenterScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  List<Map<String, dynamic>> _getHelpTopics(bool isIndonesian) {
    if (isIndonesian) {
      return [
        {
          'title': 'Memulai dengan Chatia AI',
          'icon': LucideIcons.flag,
          'description':
              'Pelajari dasar-dasar berinteraksi dengan Chatia AI, memulai percakapan baru, dan mengoptimalkan prompt Anda.',
        },
        {
          'title': 'Mengelola Akun Chatia',
          'icon': LucideIcons.hexagon,
          'description':
              'Perbarui profil pribadi, alamat email, kata sandi, dan preferensi akun dengan mudah.',
        },
        {
          'title': 'Cara Menggunakan Fitur AI',
          'icon': LucideIcons.smile,
          'description':
              'Jelajahi respons cepat streaming, input suara, analisis foto, dan fitur terjemahan percakapan otomatis.',
        },
        {
          'title': 'Riwayat Obrolan & Manajemen Data',
          'icon': LucideIcons.messageSquare,
          'description':
              'Pahami bagaimana riwayat percakapan Anda disimpan, disematkan, diarsipkan, dan dihapus dengan aman.',
        },
        {
          'title': 'Mengatasi Masalah Umum',
          'icon': LucideIcons.triangleAlert,
          'description':
              'Solusi cepat untuk kendala koneksi, keterlambatan respons AI, izin mikrofon, dan sesi login.',
        },
        {
          'title': 'Paket Berlangganan & Pembayaran',
          'icon': LucideIcons.wallet,
          'description':
              'Informasi mengenai paket Gratis, Pro Bulanan, dan Pro Tahunan serta metode pembayaran.',
        },
        {
          'title': 'Privasi & Keamanan Data',
          'icon': LucideIcons.shieldCheck,
          'description':
              'Bagaimana kami melindungi kerahasiaan data Anda dengan enkripsi tingkat tinggi dan kontrol privasi mandiri.',
        },
      ];
    } else {
      return [
        {
          'title': 'Getting Started with Chatia',
          'icon': LucideIcons.flag,
          'description':
              'Learn the basics of interacting with Chatia AI, initiating conversations, and optimizing your prompt experience.',
        },
        {
          'title': 'Managing Your Chatia Account',
          'icon': LucideIcons.hexagon,
          'description':
              'Update your personal profile, email settings, password security, and account preferences seamlessly.',
        },
        {
          'title': 'How to Use AI Features',
          'icon': LucideIcons.smile,
          'description':
              'Explore streaming responses, voice commands, tone personas, and advanced AI language translation tools.',
        },
        {
          'title': 'Chat History & Data Management',
          'icon': LucideIcons.messageSquare,
          'description':
              'Understand how your conversation history is stored, archived, and cleared across devices securely.',
        },
        {
          'title': 'Troubleshooting Common Issues',
          'icon': LucideIcons.triangleAlert,
          'description':
              'Quick resolutions for connectivity hiccups, streaming delays, microphone permissions, and login issues.',
        },
        {
          'title': 'Subscription Plans and Billing',
          'icon': LucideIcons.wallet,
          'description':
              'Details on Basic, Pro, and Enterprise tiers, payment methods, renewals, and upgrade/downgrade policies.',
        },
        {
          'title': 'Privacy and Security Settings',
          'icon': LucideIcons.shieldCheck,
          'description':
              'How we protect your confidential data with high-grade encryption, ScyllaDB clustering, and zero-knowledge privacy.',
        },
      ];
    }
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openTopicDetail(Map<String, dynamic> topic) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 32,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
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
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: Color(0xFFFDF2F8),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      topic['icon'] as IconData,
                      size: 20,
                      color: const Color(0xFFE500AC),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    topic['title'] as String,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              topic['description'] as String,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Color(0xFF64748B),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFE500AC),
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
                child: Text(
                  LocaleService.tr('close'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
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
        final isIndonesian = LocaleService().isIndonesian;
        final allTopics = _getHelpTopics(isIndonesian);
        final filteredTopics = _searchQuery.isEmpty
            ? allTopics
            : allTopics
                .where((t) =>
                    (t['title'] as String).toLowerCase().contains(_searchQuery) ||
                    (t['description'] as String).toLowerCase().contains(_searchQuery))
                .toList();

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
                            LocaleService.tr('help_title'),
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
                            // Search Bar Container
                            Container(
                              height: 50,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(25),
                                border: Border.all(
                                  color: const Color(0xFFF1F5F9),
                                  width: 1.2,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.025),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    LucideIcons.search,
                                    size: 19,
                                    color: Color(0xFF64748B),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: TextField(
                                      controller: _searchController,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        color: Color(0xFF1E293B),
                                        fontWeight: FontWeight.w500,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: LocaleService.tr('help_search_hint'),
                                        hintStyle: const TextStyle(
                                          fontSize: 14,
                                          color: Color(0xFF94A3B8),
                                          fontWeight: FontWeight.w400,
                                        ),
                                        border: InputBorder.none,
                                        isDense: true,
                                        contentPadding: EdgeInsets.zero,
                                      ),
                                    ),
                                  ),
                                  if (_searchQuery.isNotEmpty)
                                    InkWell(
                                      onTap: () {
                                        _searchController.clear();
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4.0),
                                        child: Icon(
                                          LucideIcons.x,
                                          size: 16,
                                          color: Color(0xFF94A3B8),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            )
                                .animate()
                                .fadeIn(duration: 250.ms)
                                .slideY(begin: -0.05, end: 0, duration: 250.ms),

                            const SizedBox(height: 20),

                            // Section Title: HELP TOPICS
                            Padding(
                              padding: const EdgeInsets.only(left: 4, bottom: 10),
                              child: Text(
                                LocaleService.tr('help_topics'),
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF94A3B8),
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ),

                            // Card Container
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
                                children: [
                                  if (filteredTopics.isEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 36),
                                      child: Center(
                                        child: Text(
                                          isIndonesian
                                              ? 'Tidak ada topik bantuan yang cocok.'
                                              : 'No matching help topics found.',
                                          style: const TextStyle(
                                            fontSize: 14,
                                            color: Color(0xFF94A3B8),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    )
                                  else
                                    ...List.generate(filteredTopics.length, (index) {
                                      final topic = filteredTopics[index];
                                      final isLast = index == filteredTopics.length - 1;

                                      return Column(
                                        children: [
                                          _buildTopicItem(
                                            topic: topic,
                                            onTap: () => _openTopicDetail(topic),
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
                                ],
                              ),
                            )
                                .animate()
                                .fadeIn(delay: 150.ms, duration: 300.ms)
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

  Widget _buildTopicItem({
    required Map<String, dynamic> topic,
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
              // Direct pink icon without background circle
              SizedBox(
                width: 24,
                height: 24,
                child: Center(
                  child: Icon(
                    topic['icon'] as IconData,
                    size: 20,
                    color: const Color(0xFFE500AC),
                  ),
                ),
              ),

              const SizedBox(width: 14),

              // Title
              Expanded(
                child: Text(
                  topic['title'] as String,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.2,
                  ),
                ),
              ),

              // Trailing Chevron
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
}
