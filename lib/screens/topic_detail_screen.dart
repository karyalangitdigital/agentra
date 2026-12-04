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

class TopicDetailScreen extends StatefulWidget {
  final UserProfile userProfile;
  final String title;
  final String subtitle;
  final String heroImage;
  final String authorName;
  final String authorAvatar;

  const TopicDetailScreen({
    super.key,
    required this.userProfile,
    this.title = 'Understanding of AI:',
    this.subtitle = '"Tell me what Artificial Intelligence?"',
    this.heroImage = 'assets/images/ai_trending.jpg',
    this.authorName = 'John McCarthy',
    this.authorAvatar = 'assets/images/john_mccarthy.jpg',
  });

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  bool _isLiked = false;

  void _openChatDiscuss() {
    HapticFeedback.lightImpact();
    final isId = LocaleService().isIndonesian;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => ChatScreen(
          userProfile: widget.userProfile,
          initialPrompt: isId
              ? 'Mari kita diskusikan lebih dalam tentang ${widget.title} (${widget.subtitle}).'
              : "Let's discuss more deeply about ${widget.title} (${widget.subtitle}).",
        ),
      ),
    );
  }

  void _toggleLike() {
    HapticFeedback.lightImpact();
    setState(() => _isLiked = !_isLiked);
  }

  void _shareTopic() {
    HapticFeedback.lightImpact();
    final isId = LocaleService().isIndonesian;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const ShareActionIcon(color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Text(isId
                ? 'Tautan artikel telah disalin ke papan klip!'
                : 'Article link copied to clipboard!'),
          ],
        ),
        backgroundColor: AppTheme.primaryPink,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.languageNotifier,
      builder: (context, currentLang, _) {
        final isId = LocaleService().isIndonesian;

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
                    SizedBox(height: math.max(topPadding, 16.0) + 10.0),

                    // Fixed Top Navigation Bar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Back Button
                          InkWell(
                            onTap: () => Navigator.pop(context),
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

                          // Title
                          Expanded(
                            child: Text(
                              widget.title,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                                letterSpacing: -0.2,
                              ),
                            ),
                          ),

                          // Spacing to keep title centered
                          const SizedBox(width: 38),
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
                            // Hero Image Banner
                            ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                widget.heroImage,
                                width: double.infinity,
                                height: 205,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    width: double.infinity,
                                    height: 205,
                                    decoration: const BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [Color(0xFFFCE7F3), Color(0xFFE0E7FF)],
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
                            )
                                .animate()
                                .fadeIn(duration: 350.ms),

                            const SizedBox(height: 18),

                            // Title & Subtitle
                            Text(
                              widget.title,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                                letterSpacing: -0.3,
                              ),
                            ).animate().fadeIn(delay: 150.ms, duration: 400.ms),

                            const SizedBox(height: 4),

                            Text(
                              widget.subtitle,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFF94A3B8),
                              ),
                            ).animate().fadeIn(delay: 200.ms, duration: 400.ms),

                            const SizedBox(height: 14),

                            // Paragraph 1
                            Text(
                              isId
                                  ? 'Artificial Intelligence, atau kecerdasan buatan, adalah cabang ilmu komputer yang berfokus pada perancangan mesin dan sistem yang mampu mensimulasikan proses berpikir, penalaran, dan pembelajaran manusia.'
                                  : 'Artificial Intelligence, often referred to as AI, is a branch of computer science aimed at creating machines and systems that can simulate human-like thinking, reasoning, and learning.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFF64748B),
                                height: 1.55,
                              ),
                            ).animate().fadeIn(delay: 250.ms, duration: 400.ms),

                            const SizedBox(height: 18),

                            // Heading: The Basics of Artificial Intelligence
                            Text(
                              isId
                                  ? 'Dasar-Dasar Artificial Intelligence'
                                  : 'The Basics of Artificial Intelligence',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ).animate().fadeIn(delay: 300.ms, duration: 400.ms),

                            const SizedBox(height: 8),

                            // Paragraph 2
                            Text(
                              isId
                                  ? 'AI dibangun di atas algoritma, yaitu seperangkat aturan dan instruksi matematis yang diikuti komputer untuk memproses informasi dan menyelesaikan tugas. Melalui data dan pelatihan mendalam, AI dapat meningkatkan kinerjanya secara mandiri melalui proses yang dinamakan machine learning.'
                                  : 'Artificial Intelligence is built on algorithms, which are sets of rules that machines follow to process information and solve tasks. With the right data and training, AI can improve its own performance over time—a process known as machine learning.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFF64748B),
                                height: 1.55,
                              ),
                            ).animate().fadeIn(delay: 350.ms, duration: 400.ms),

                            const SizedBox(height: 18),

                            // Image Collage
                            Row(
                              children: [
                                Expanded(
                                  flex: 1,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(16),
                                    child: Image.asset(
                                      'assets/images/ai_medical.jpg',
                                      height: 200,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Container(
                                        height: 200,
                                        color: const Color(0xFFE0E7FF),
                                        child: const Icon(LucideIcons.image, color: Color(0xFF6366F1)),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 1,
                                  child: Column(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Image.asset(
                                          'assets/images/ai_vision.jpg',
                                          height: 95,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => Container(
                                            height: 95,
                                            color: const Color(0xFFE0E7FF),
                                            child: const Icon(LucideIcons.image, color: Color(0xFF6366F1)),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Image.asset(
                                          'assets/images/ai_robotics.jpg',
                                          height: 95,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) => Container(
                                            height: 95,
                                            color: const Color(0xFFE0E7FF),
                                            child: const Icon(LucideIcons.image, color: Color(0xFF6366F1)),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ).animate().fadeIn(delay: 400.ms, duration: 500.ms),

                            const SizedBox(height: 18),

                            // Heading: How Does AI Work?
                            Text(
                              isId ? 'Bagaimana Cara Kerja AI?' : 'How Does AI Work?',
                              style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF1E293B),
                              ),
                            ).animate().fadeIn(delay: 450.ms, duration: 400.ms),

                            const SizedBox(height: 8),

                            // Paragraph 3
                            Text(
                              isId
                                  ? 'Sistem AI bekerja dengan menggabungkan kumpulan data dalam skala masif dengan pemrosesan berulang berkecepatan tinggi serta algoritma cerdas, memungkinkan software belajar secara otomatis dari pola atau karakteristik unik dalam data.'
                                  : 'AI systems work by combining massive amounts of data with fast, iterative processing and intelligent algorithms, allowing the software to learn automatically from patterns or features in the data.',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFF64748B),
                                height: 1.55,
                              ),
                            ).animate().fadeIn(delay: 500.ms, duration: 400.ms),

                            const SizedBox(height: 14),

                            // Bottom Author Row with Action Icons
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Row(
                                children: [
                                  ClipOval(
                                    child: Image.asset(
                                      widget.authorAvatar,
                                      width: 32,
                                      height: 32,
                                      fit: BoxFit.cover,
                                      errorBuilder: (context, error, stackTrace) => Container(
                                        width: 32,
                                        height: 32,
                                        color: const Color(0xFFE500AC).withValues(alpha: 0.1),
                                        child: const Center(
                                          child: Text(
                                            'JM',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Color(0xFFE500AC),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),

                                  Text(
                                    widget.authorName,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),

                                  const Spacer(),

                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      InkWell(
                                        onTap: _toggleLike,
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.all(4.0),
                                          child: HeartCustomIcon(
                                            isLiked: _isLiked,
                                            color: _isLiked ? const Color(0xFFE500AC) : const Color(0xFF64748B),
                                            size: 21,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        onTap: _openChatDiscuss,
                                        borderRadius: BorderRadius.circular(8),
                                        child: const Padding(
                                          padding: EdgeInsets.all(4.0),
                                          child: CommentCustomIcon(
                                            color: Color(0xFF64748B),
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      InkWell(
                                        onTap: _shareTopic,
                                        borderRadius: BorderRadius.circular(8),
                                        child: const Padding(
                                          padding: EdgeInsets.all(4.0),
                                          child: ShareActionIcon(
                                            color: Color(0xFF64748B),
                                            size: 18,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ).animate().fadeIn(delay: 550.ms, duration: 400.ms),

                            // Bottom spacing
                            const SizedBox(height: 16.0),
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
}
