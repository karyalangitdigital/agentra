import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../models/user_profile.dart';
import '../services/locale_service.dart';
import '../widgets/custom_icons.dart';
import 'chat_screen.dart';
import 'topic_detail_screen.dart';

class TrendingSearchScreen extends StatefulWidget {
  final UserProfile userProfile;

  const TrendingSearchScreen({
    super.key,
    required this.userProfile,
  });

  @override
  State<TrendingSearchScreen> createState() => _TrendingSearchScreenState();
}

class _TrendingSearchScreenState extends State<TrendingSearchScreen> {
  final Set<String> _likedCards = {};

  List<Map<String, dynamic>> get _topFeatured {
    final isId = LocaleService().isIndonesian;
    if (isId) {
      return [
        {
          'title': 'Penerjemahan Bahasa',
          'subtitle': 'Terjemahkan teks ke berbagai bahasa dunia dengan akurat dan cepat.',
          'icon': LucideIcons.languages,
          'iconColor': const Color(0xFFE500AC),
          'badgeColor': const Color(0xFFFDF2F8),
          'prompt': 'Bantu saya menerjemahkan dan memperbaiki tata bahasa teks ini ke dalam berbagai bahasa.',
        },
        {
          'title': 'Bantuan Pemrograman',
          'subtitle': 'Solusi koding, penjelasan logika program, dan perbaikan bug efisien.',
          'icon': LucideIcons.codeXml,
          'iconColor': const Color(0xFF7C3AED),
          'badgeColor': const Color(0xFFF5F3FF),
          'prompt': 'Bantu saya menulis kode, menemukan bug, dan optimasi arsitektur pemrograman.',
        },
        {
          'title': 'Latihan Percakapan',
          'subtitle': 'Simulasi obrolan interaktif dan roleplay untuk melatih komunikasi.',
          'icon': LucideIcons.messagesSquare,
          'iconColor': const Color(0xFF2563EB),
          'badgeColor': const Color(0xFFEFF6FF),
          'prompt': 'Mari lakukan simulasi percakapan interaktif dan roleplay untuk melatih kemampuan komunikasi.',
        },
        {
          'title': 'Tutor Pendidikan',
          'subtitle': 'Panduan belajar materi akademik dengan langkah mudah dipahami.',
          'icon': LucideIcons.graduationCap,
          'iconColor': const Color(0xFF059669),
          'badgeColor': const Color(0xFFECFDF5),
          'prompt': 'Jelaskan konsep materi edukasi ini secara bertahap dan mudah dipahami.',
        },
        {
          'title': 'Generasi Ide Kreatif',
          'subtitle': 'Brainstorming ide konten, kampanye promosi, dan konsep bisnis baru.',
          'icon': LucideIcons.lightbulb,
          'iconColor': const Color(0xFFD97706),
          'badgeColor': const Color(0xFFFFFBEB),
          'prompt': 'Berikan ide-ide kreatif dan inovatif untuk konten, pemasaran, dan proyek baru.',
        },
      ];
    } else {
      return [
        {
          'title': 'Language Translation',
          'subtitle': 'Accurately translates text into multiple languages with ease and clarity.',
          'icon': LucideIcons.languages,
          'iconColor': const Color(0xFFE500AC),
          'badgeColor': const Color(0xFFFDF2F8),
          'prompt': 'Please help me translate and refine grammar across multiple languages.',
        },
        {
          'title': 'Coding Help',
          'subtitle': 'Offers coding solutions, explanations, and debugging support for programmers.',
          'icon': LucideIcons.codeXml,
          'iconColor': const Color(0xFF7C3AED),
          'badgeColor': const Color(0xFFF5F3FF),
          'prompt': 'Help me write code, discover bugs, and optimize software architecture.',
        },
        {
          'title': 'Conversational Practice',
          'subtitle': 'Simulates real conversations or roleplay for language and communication practice.',
          'icon': LucideIcons.messagesSquare,
          'iconColor': const Color(0xFF2563EB),
          'badgeColor': const Color(0xFFEFF6FF),
          'prompt': "Let's conduct an interactive dialogue simulation and roleplay to practice communication.",
        },
        {
          'title': 'Educational Tutoring',
          'subtitle': 'Guides users through learning concepts with step-by-step educational support.',
          'icon': LucideIcons.graduationCap,
          'iconColor': const Color(0xFF059669),
          'badgeColor': const Color(0xFFECFDF5),
          'prompt': 'Explain this educational concept step-by-step in a simple, intuitive manner.',
        },
        {
          'title': 'Idea Generation',
          'subtitle': 'Brainstorms ideas for content, marketing, and projects.',
          'icon': LucideIcons.lightbulb,
          'iconColor': const Color(0xFFD97706),
          'badgeColor': const Color(0xFFFFFBEB),
          'prompt': 'Brainstorm creative, innovative ideas for content, marketing, and new projects.',
        },
      ];
    }
  }

  void _openChatWithPrompt(String prompt) {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ChatScreen(
          userProfile: widget.userProfile,
          initialPrompt: prompt,
        ),
      ),
    );
  }

  void _toggleLike(String id) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_likedCards.contains(id)) {
        _likedCards.remove(id);
      } else {
        _likedCards.add(id);
      }
    });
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
                    // Top insets spacing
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
                                color: AppTheme.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              LocaleService.tr('trending_search_title'),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: () => _openChatWithPrompt(
                              LocaleService().isIndonesian
                                  ? 'Tampilkan semua topik AI yang paling banyak dicari.'
                                  : 'Show all top trending AI topics.',
                            ),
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
                      ),
                    ).animate().fadeIn(duration: 400.ms),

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
                            // 1. Trending Search Banner Card
                            _buildTrendingBannerCard()
                                .animate()
                                .fadeIn(delay: 150.ms, duration: 500.ms)
                                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                            const SizedBox(height: 28),

                            // 2. Top Featured Section
                            _buildTopFeaturedSection()
                                .animate()
                                .fadeIn(delay: 300.ms, duration: 500.ms)
                                .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                            // Bottom spacing
                            const SizedBox(height: 28.0),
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

  void _openTopicDetail() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => TopicDetailScreen(
          userProfile: widget.userProfile,
          title: LocaleService().isIndonesian
              ? 'Pemahaman AI:'
              : 'Understanding of AI:',
          subtitle: LocaleService().isIndonesian
              ? '"Jelaskan apa itu Artificial Intelligence?"'
              : '"Tell me what Artificial Intelligence?"',
          heroImage: 'assets/images/ai_trending.jpg',
        ),
      ),
    );
  }

  // Trending Hologram Banner Card
  Widget _buildTrendingBannerCard() {
    final isLiked = _likedCards.contains('trending_banner');
    final isId = LocaleService().isIndonesian;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: const Color(0xFFF1F5F9),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            spreadRadius: 0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Framed Rounded Image
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              onTap: _openTopicDetail,
              child: Image.asset(
                'assets/images/ai_trending.jpg',
                width: double.infinity,
                height: 185,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  return Container(
                    width: double.infinity,
                    height: 185,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFFFCE7F3), Color(0xFFE0E7FF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                    ),
                    child: const Center(
                      child: Icon(
                        LucideIcons.sparkles,
                        size: 48,
                        color: Color(0xFFE500AC),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Title
          InkWell(
            onTap: _openTopicDetail,
            child: Text(
              isId ? 'Pemahaman AI:' : 'Understanding of AI:',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
                letterSpacing: -0.3,
              ),
            ),
          ),

          const SizedBox(height: 5),

          // Subtitle + Action Icons
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: InkWell(
                  onTap: _openTopicDetail,
                  child: Text(
                    isId
                        ? '"Jelaskan apa itu Artificial Intelligence?"'
                        : '"Tell me what Artificial Intelligence?"',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 8),

              // Action Icons: Heart, Comment, Share
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => _toggleLike('trending_banner'),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.all(4.0),
                      child: HeartCustomIcon(
                        isLiked: isLiked,
                        color: isLiked ? const Color(0xFFE500AC) : const Color(0xFF475569),
                        size: 21,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  InkWell(
                    onTap: () => _openChatWithPrompt(
                      isId
                          ? 'Jelaskan apa itu Artificial Intelligence dan cara kerjanya secara mendalam?'
                          : 'Tell me what Artificial Intelligence is and how it works in depth?',
                    ),
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: CommentCustomIcon(
                        color: Color(0xFF475569),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  InkWell(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Row(
                            children: [
                              const ShareActionIcon(color: Colors.white, size: 18),
                              const SizedBox(width: 8),
                              Text(isId
                                  ? 'Tautan topik telah disalin!'
                                  : 'Topic link copied to clipboard!'),
                            ],
                          ),
                          backgroundColor: AppTheme.primaryPink,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: const Padding(
                      padding: EdgeInsets.all(4.0),
                      child: ShareActionIcon(color: Color(0xFF475569), size: 18),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 2),
        ],
      ),
    );
  }

  // Top Featured Section
  Widget _buildTopFeaturedSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LocaleService.tr('top_featured_title'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
                letterSpacing: -0.2,
              ),
            ),
            InkWell(
              onTap: () => _openChatWithPrompt(
                LocaleService().isIndonesian
                    ? 'Tampilkan seluruh fitur unggulan AI Assistant.'
                    : 'Display all featured AI Assistant capabilities.',
              ),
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
        ),
        const SizedBox(height: 14),

        // List of Top Featured Items
        Column(
          children: _topFeatured.map((item) {
            return Container(
              margin: const EdgeInsets.only(bottom: 12),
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
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => _openChatWithPrompt(item['prompt'] as String),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Pastel Circular Icon Badge
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: item['badgeColor'] as Color,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Icon(
                              item['icon'] as IconData,
                              size: 21,
                              color: item['iconColor'] as Color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Title & Subtitle description
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['title'] as String,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF1E293B),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item['subtitle'] as String,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w400,
                                  color: Color(0xFF64748B),
                                  height: 1.3,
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
        ),
      ],
    );
  }
}
