import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import '../theme/app_theme.dart';
import '../models/chat_session.dart';
import '../models/chat_message.dart';
import '../models/user_profile.dart';
import '../services/storage_service.dart';
import '../services/locale_service.dart';
import '../services/in_app_notification_service.dart';
import '../widgets/custom_icons.dart';
import 'chat_screen.dart';
import 'trending_search_screen.dart';
import 'topic_detail_screen.dart';
import 'settings_screen.dart';

enum GeneratedMediaType { image, music }

class GeneratedMediaItem {
  final String id;
  final GeneratedMediaType type;
  final String title;
  final String? genre;
  final String mediaUrl;
  final String? coverUrl;
  final String prompt;
  final DateTime timestamp;
  final String? sessionId;
  final String? sessionTitle;

  GeneratedMediaItem({
    required this.id,
    required this.type,
    required this.title,
    this.genre,
    required this.mediaUrl,
    this.coverUrl,
    required this.prompt,
    required this.timestamp,
    this.sessionId,
    this.sessionTitle,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type == GeneratedMediaType.music ? 'music' : 'image',
        'title': title,
        'genre': genre,
        'mediaUrl': mediaUrl,
        'coverUrl': coverUrl,
        'prompt': prompt,
        'timestamp': timestamp.toIso8601String(),
        'sessionId': sessionId,
        'sessionTitle': sessionTitle,
      };

  factory GeneratedMediaItem.fromJson(Map<String, dynamic> json) =>
      GeneratedMediaItem(
        id: json['id'] as String? ??
            'media_${DateTime.now().millisecondsSinceEpoch}',
        type: (json['type'] as String? ?? '') == 'music'
            ? GeneratedMediaType.music
            : GeneratedMediaType.image,
        title: json['title'] as String? ?? 'Media AI',
        genre: json['genre'] as String?,
        mediaUrl: json['mediaUrl'] as String? ?? '',
        coverUrl: json['coverUrl'] as String?,
        prompt: json['prompt'] as String? ?? '',
        timestamp: json['timestamp'] != null
            ? (DateTime.tryParse(json['timestamp'] as String) ??
                DateTime.now())
            : DateTime.now(),
        sessionId: json['sessionId'] as String?,
        sessionTitle: json['sessionTitle'] as String?,
      );

  String get formattedTime {
    final isId = LocaleService().isIndonesian;
    final now = DateTime.now();
    final diff = now.difference(timestamp);

    if (diff.inMinutes < 1) return isId ? 'Baru saja' : 'Just now';
    if (diff.inMinutes < 60) return isId ? '${diff.inMinutes}m lalu' : '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return isId ? '${diff.inHours}j lalu' : '${diff.inHours}h ago';
    if (diff.inDays == 1) return isId ? 'Kemarin' : 'Yesterday';
    if (diff.inDays < 7) return isId ? '${diff.inDays}h lalu' : '${diff.inDays}d ago';
    return '${timestamp.day}/${timestamp.month}';
  }
}

class SavedChatsScreen extends StatefulWidget {
  final UserProfile userProfile;
  final Function(UserProfile updatedProfile)? onProfileUpdated;

  const SavedChatsScreen({
    super.key,
    required this.userProfile,
    this.onProfileUpdated,
  });

  @override
  State<SavedChatsScreen> createState() => _SavedChatsScreenState();
}

class _SavedChatsScreenState extends State<SavedChatsScreen> {
  UserProfile? _profileOverride;
  UserProfile get _currentProfile => _profileOverride ?? widget.userProfile;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  List<ChatSession> _allSessions = [];
  List<GeneratedMediaItem> _vaultMediaItems = [];
  StreamSubscription? _sessionSub;

  String get _userKey => StorageService.getUserStorageKey(_currentProfile);

  // Trending Topics with Images
  List<Map<String, dynamic>> get _trendingTopics =>
      LocaleService.getTrendingTopics();

  List<GeneratedMediaItem> get _generatedMediaItems => _vaultMediaItems;

  List<GeneratedMediaItem> _extractMediaFromSessions(List<ChatSession> sessions) {
    final List<GeneratedMediaItem> items = [];
    final Set<String> seenUrls = {};

    for (final session in sessions) {
      for (final msg in session.messages) {
        if (msg.sender != MessageSender.ai) continue;
        final text = msg.text;

        // 1. Check for AI Music: audio links (.mp3 / audiostream / tempfile / audio_url / suno)
        final audioRegex = RegExp(
            r'\[(.*?)\]\(((?:https?:\/\/[^\)\s]+?(?:\.mp3|audiostream|tempfile|audio_url|suno)[^\)\s]*?))\)');
        final audioMatches = audioRegex.allMatches(text);

        for (final match in audioMatches) {
          final titleRaw = match.group(1) ?? 'Musik AI';
          final audioUrl = match.group(2) ?? '';
          if (audioUrl.isNotEmpty && !seenUrls.contains(audioUrl)) {
            seenUrls.add(audioUrl);

            // Extract cover image and title from image markdown if present (e.g. ![I Am Not Yours](...))
            // Use a permissive regex that allows spaces and special chars in file paths
            final imgRegex = RegExp(r'!\[(.*?)\]\(([^\)]+)\)');
            final imgMatch = imgRegex.firstMatch(text);
            final coverUrl = imgMatch?.group(2)?.trim();
            final coverTitle = imgMatch?.group(1)?.trim();

            // Extract title from bold header (e.g. 🎵 **I Am Not Yours** or 🎶 Lagu: **...**)
            final boldTitleRegex = RegExp(r'🎵\s*\*\*([^\*\n]+)\*\*');
            final bMatch = boldTitleRegex.firstMatch(text);

            final titleHeaderRegex = RegExp(r'(?:🎵|🎶)?\s*(?:Lagu|Judul)?\s*:\s*\*\*([^\*\n]+)\*\*');
            final tMatch = titleHeaderRegex.firstMatch(text);

            var songTitle = '';
            if (bMatch != null && bMatch.group(1)!.trim().isNotEmpty) {
              songTitle = bMatch.group(1)!.trim();
            } else if (tMatch != null && tMatch.group(1)!.trim().isNotEmpty) {
              songTitle = tMatch.group(1)!.trim();
            } else if (coverTitle != null &&
                coverTitle.isNotEmpty &&
                coverTitle.toLowerCase() != 'audio' &&
                coverTitle.toLowerCase() != 'cover') {
              songTitle = coverTitle;
            } else if (titleRaw.isNotEmpty &&
                titleRaw.toLowerCase() != 'audio' &&
                !titleRaw.contains('Putar Musik') &&
                !titleRaw.contains('Versi Alternatif')) {
              songTitle = titleRaw.trim();
            } else {
              songTitle = session.title;
            }

            // Extract genre from text (e.g. 🏷️ **Genre:** Pop / Acoustic, or *Genre/Gaya:* Pop, or Genre: Pop)
            final genreRegex = RegExp(
                r'(?:🏷️\s*)?(?:Genre(?:\/Gaya)?|Style)\s*:\s*\*?\*?([^\*\n\r]+)\*?\*?',
                caseSensitive: false);
            final gMatch = genreRegex.firstMatch(text);
            String songGenre = '';
            if (gMatch != null && gMatch.group(1)!.trim().isNotEmpty) {
              songGenre = gMatch.group(1)!.trim();
            } else {
              // Try to find genre from user message / prompt or detect keywords
              final combinedText = '${session.title} $text'.toLowerCase();
              if (combinedText.contains('pop')) {
                songGenre = 'Pop';
              } else if (combinedText.contains('akustik') || combinedText.contains('acoustic')) {
                songGenre = 'Akustik';
              } else if (combinedText.contains('rock')) {
                songGenre = 'Rock';
              } else if (combinedText.contains('jazz')) {
                songGenre = 'Jazz';
              } else if (combinedText.contains('lofi') || combinedText.contains('lo-fi')) {
                songGenre = 'Lo-Fi';
              } else if (combinedText.contains('dangdut')) {
                songGenre = 'Dangdut';
              } else if (combinedText.contains('ballad') || combinedText.contains('balada')) {
                songGenre = 'Balada';
              } else if (combinedText.contains('edm') || combinedText.contains('elektronik')) {
                songGenre = 'EDM / Dance';
              } else if (combinedText.contains('r&b') || combinedText.contains('rnb')) {
                songGenre = 'R&B';
              } else if (combinedText.contains('klasik') || combinedText.contains('classical')) {
                songGenre = 'Klasik';
              } else if (combinedText.contains('cyberpunk')) {
                songGenre = 'Synthwave / Cyberpunk';
              } else {
                songGenre = 'Pop Modern';
              }
            }

            items.add(GeneratedMediaItem(
              id: 'music_${audioUrl.hashCode}',
              type: GeneratedMediaType.music,
              title: songTitle,
              genre: songGenre,
              mediaUrl: audioUrl,
              coverUrl: coverUrl,
              prompt: msg.text,
              timestamp: msg.timestamp,
              sessionId: session.id,
              sessionTitle: session.title,
            ));
          }
        }

        // 2. Check for AI Images: markdown image links or message imagePath
        final isAudioMessage = text.contains('.mp3') ||
            text.contains('audiostream') ||
            text.contains('suno');

        if (!isAudioMessage) {
          final imgRegex = RegExp(r'!\[(.*?)\]\((.*?)\)');
          final imgMatches = imgRegex.allMatches(text);

          for (final match in imgMatches) {
            final promptTitle = match.group(1)?.trim() ?? 'Gambar AI';
            final imageUrl = match.group(2)?.trim() ?? '';
            final isAudioLink = imageUrl.endsWith('.mp3') ||
                imageUrl.contains('audiostream') ||
                imageUrl.contains('tempfile') ||
                imageUrl.contains('suno');

            if (imageUrl.isNotEmpty && !isAudioLink && !seenUrls.contains(imageUrl)) {
              seenUrls.add(imageUrl);
              items.add(GeneratedMediaItem(
                id: 'image_${imageUrl.hashCode}',
                type: GeneratedMediaType.image,
                title: promptTitle.isNotEmpty
                    ? promptTitle
                    : (session.title.isNotEmpty ? session.title : 'Gambar AI'),
                mediaUrl: imageUrl,
                coverUrl: imageUrl,
                prompt: promptTitle,
                timestamp: msg.timestamp,
                sessionId: session.id,
                sessionTitle: session.title,
              ));
            }
          }

          if (msg.imagePath != null &&
              msg.imagePath!.isNotEmpty &&
              !seenUrls.contains(msg.imagePath!)) {
            final imgPath = msg.imagePath!;
            seenUrls.add(imgPath);
            items.add(GeneratedMediaItem(
              id: 'image_${imgPath.hashCode}',
              type: GeneratedMediaType.image,
              title: session.title.isNotEmpty ? session.title : 'Gambar AI',
              mediaUrl: imgPath,
              coverUrl: imgPath,
              prompt: msg.text,
              timestamp: msg.timestamp,
              sessionId: session.id,
              sessionTitle: session.title,
            ));
          }
        }
      }
    }

    return items;
  }

  @override
  void initState() {
    super.initState();
    _loadSessions();

    _sessionSub = StorageService().sessionUpdatesStream.listen((key) {
      if (mounted) {
        _loadSessions();
      }
    });
  }

  Future<void> _loadSessions() async {
    // Refresh latest active profile from storage
    try {
      final activeProfile = await StorageService().loadProfile();
      if (activeProfile.email.isNotEmpty && !activeProfile.isGuest) {
        _profileOverride = activeProfile;
      }
    } catch (_) {}

    final key = _userKey;
    final list = await StorageService().getUserChatSessions(key);

    // Auto-sync any media from current sessions into the permanent media vault
    final extracted = _extractMediaFromSessions(list);
    if (extracted.isNotEmpty) {
      final jsonList = extracted.map((e) => e.toJson()).toList();
      await StorageService().saveGeneratedMediaItemsBulk(key, jsonList);
    }

    // Load all items from permanent media vault
    final rawVault = await StorageService().getGeneratedMediaVault(key);
    final vaultItems = rawVault.map((m) => GeneratedMediaItem.fromJson(m)).toList();
    vaultItems.sort((a, b) => b.timestamp.compareTo(a.timestamp));

    if (mounted) {
      setState(() {
        _allSessions = list;
        _vaultMediaItems = vaultItems;
      });
    }
  }

  @override
  void dispose() {
    _sessionSub?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _openSettings() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => SettingsScreen(
          userProfile: _currentProfile,
          onProfileUpdated: (updated) {
            setState(() => _profileOverride = updated);
            widget.onProfileUpdated?.call(updated);
          },
          onClearHistory: () async {
            await StorageService().clearUserChatSessions(_userKey);
            _loadSessions();
          },
        ),
      ),
    );
  }

  void _togglePin(ChatSession session) async {
    HapticFeedback.selectionClick();
    await StorageService().togglePinChatSession(
      userKey: _userKey,
      sessionId: session.id,
    );
    _loadSessions();
  }

  void _deleteChat(ChatSession session) async {
    HapticFeedback.mediumImpact();
    await StorageService().deleteUserChatSession(
      userKey: _userKey,
      sessionId: session.id,
    );
    _loadSessions();

    if (!mounted) return;
    final deleteMsg = '${LocaleService.tr('saved_chats_deleted')}: ${session.title}';
    final undoLabel = LocaleService.tr('undo');

    InAppNotificationService.showNotice(
      message: deleteMsg,
      actionLabel: undoLabel,
      onAction: () async {
        await StorageService().saveUserChatSession(
          userKey: _userKey,
          session: session,
        );
        _loadSessions();
      },
      duration: const Duration(seconds: 4),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    final filteredPinned = _allSessions.where((s) => s.isPinned).where((chat) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return chat.title.toLowerCase().contains(q) ||
          chat.lastMessage.toLowerCase().contains(q);
    }).toList();

    final filteredHistory = _allSessions.where((s) => !s.isPinned).where((chat) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return chat.title.toLowerCase().contains(q) ||
          chat.lastMessage.toLowerCase().contains(q);
    }).toList();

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
              bottom: false,
              child: Column(
                children: [
                  SizedBox(height: math.max(topPadding, 16.0) + 12.0),

                  // Fixed Header: Back Button + Title + Settings
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: _buildHeader(),
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: SingleChildScrollView(
                      clipBehavior: Clip.hardEdge,
                      physics: const ClampingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Search Bar
                          _buildSearchBar(),

                          const SizedBox(height: 22),

                          // Trending Topics with Images Section
                          _buildTrendingTopicsSection(),

                          // Generated AI Media Gallery (Images & Music)
                          if (_generatedMediaItems.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            _buildGeneratedMediaSection(),
                          ],

                          const SizedBox(height: 24),

                          // PIN CHAT Section
                          if (filteredPinned.isNotEmpty) ...[
                            _buildSectionLabel(LocaleService.tr('saved_chats_pinned')),
                            const SizedBox(height: 10),
                            ...filteredPinned.map(
                              (chat) => _buildChatItem(chat, isPinned: true),
                            ),
                            const SizedBox(height: 18),
                          ],

                          // Date / Recent History Section
                          if (filteredHistory.isNotEmpty) ...[
                            _buildSectionLabel(LocaleService.tr('saved_chats_history')),
                            const SizedBox(height: 10),
                            ...filteredHistory.map(
                              (chat) => _buildChatItem(chat, isPinned: false),
                            ),
                          ],

                          if (filteredPinned.isEmpty && filteredHistory.isEmpty)
                            _buildEmptyState(),

                          SizedBox(height: bottomPadding + 32),
                        ],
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

  // 1. Top Header Row
  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Circular Back Button (38x38)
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
                    LucideIcons.arrowLeft,
                    size: 18,
                    color: AppTheme.textDark,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              LocaleService.tr('saved_chats_title'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
                letterSpacing: -0.3,
              ),
            ),
          ],
        ),

        // Settings Button (38x38)
        InkWell(
          onTap: _openSettings,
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
              child: SettingsGearIcon(
                size: 20,
                color: AppTheme.textDark,
              ),
            ),
          ),
        ),
      ],
    ).animate().fadeIn(duration: 350.ms);
  }

  // 2. Search Bar
  Widget _buildSearchBar() {
    return Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: const Color(0xFFE2E8F0),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.search,
            size: 17,
            color: Color(0xFF94A3B8),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              textAlignVertical: TextAlignVertical.center,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.trim();
                });
              },
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E293B),
                height: 1.2,
              ),
              decoration: InputDecoration(
                hintText: LocaleService.tr('saved_chats_search_hint'),
                hintStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF94A3B8),
                  height: 1.2,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          if (_searchQuery.isNotEmpty)
            InkWell(
              onTap: () {
                _searchController.clear();
                setState(() {
                  _searchQuery = '';
                });
              },
              borderRadius: BorderRadius.circular(12),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(
                  LucideIcons.x,
                  size: 16,
                  color: Color(0xFF94A3B8),
                ),
              ),
            ),
        ],
      ),
    ).animate().fadeIn(delay: 100.ms, duration: 400.ms);
  }

  // 3. Trending Topics Section with Rich Images
  Widget _buildTrendingTopicsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              LocaleService.tr('saved_chats_trending'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
                letterSpacing: -0.3,
              ),
            ),
            InkWell(
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => TrendingSearchScreen(userProfile: widget.userProfile),
                  ),
                );
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  LocaleService.tr('see_all'),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFE500AC),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const ClampingScrollPhysics(),
            itemCount: _trendingTopics.length,
            separatorBuilder: (context, index) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final topic = _trendingTopics[index];
              return _buildTrendingTopicCard(topic);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTrendingTopicCard(Map<String, dynamic> topic) {
    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => TopicDetailScreen(
              userProfile: _currentProfile,
              title: topic['title'],
              subtitle: topic['subtitle'],
              heroImage: topic['imageAsset'],
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                  child: Image.asset(
                    topic['imageAsset'],
                    height: 94,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stack) => Container(
                      height: 94,
                      color: const Color(0xFFFDF2F8),
                      child: const Center(
                        child: Icon(
                          LucideIcons.sparkles,
                          color: Color(0xFFE500AC),
                          size: 28,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.35),
                          Colors.transparent,
                        ],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      topic['category'],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic['title'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    topic['subtitle'],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 4. Generated AI Media Section (Images & Music)
  Widget _buildGeneratedMediaSection() {
    final mediaList = _generatedMediaItems;
    if (mediaList.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Text(
                  LocaleService.tr('saved_chats_media'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDF2F8),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${mediaList.length}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFE500AC),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 168,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const ClampingScrollPhysics(),
            itemCount: mediaList.length,
            separatorBuilder: (context, index) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final item = mediaList[index];
              return _buildMediaCard(item);
            },
          ),
        ),
      ],
    ).animate().fadeIn(delay: 200.ms, duration: 450.ms);
  }

  Widget _buildMediaCard(GeneratedMediaItem item) {
    final isMusic = item.type == GeneratedMediaType.music;

    return InkWell(
      onTap: () {
        HapticFeedback.lightImpact();
        if (isMusic) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (ctx) => ChatScreen(
                userProfile: _currentProfile,
                sessionId: item.sessionId,
              ),
            ),
          ).then((_) => _loadSessions());
        } else {
          _showImagePreviewDialog(item);
        }
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: 220,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFFF1F5F9),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.035),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                  child: SizedBox(
                    height: 94,
                    width: double.infinity,
                    child: isMusic
                        ? (item.coverUrl != null && item.coverUrl!.isNotEmpty
                            ? _buildMediaImageWidget(item.coverUrl!, item.title, isMusic: true)
                            : _buildMusicPlaceholderCover(item.title))
                        : _buildMediaImageWidget(item.mediaUrl, item.title, isMusic: false),
                  ),
                ),
                Positioned.fill(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                      gradient: LinearGradient(
                        colors: [
                          Colors.black.withValues(alpha: 0.35),
                          Colors.transparent,
                        ],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                    ),
                  ),
                ),
                // Badge on top-left (no icon, exactly matching trending topics style)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      isMusic
                          ? (LocaleService().isIndonesian ? 'Musik AI' : 'AI Music')
                          : (LocaleService().isIndonesian ? 'Gambar AI' : 'AI Image'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isMusic
                        ? (item.genre?.isNotEmpty == true ? item.genre! : 'Pop Modern')
                        : '${item.sessionTitle?.isNotEmpty == true ? item.sessionTitle! : "Kreasi AI"} • ${item.formattedTime}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaImageWidget(String rawUrl, String title, {bool isMusic = false}) {
    final fallback = isMusic ? _buildMusicPlaceholderCover(title) : _buildImagePlaceholderCover(title);
    final url = rawUrl.trim();
    if (url.isEmpty) return fallback;

    // base64 inline image
    if (url.startsWith('data:image') || url.contains(';base64,')) {
      try {
        final base64Data = url.contains(',') ? url.split(',').last : url;
        final bytes = base64Decode(base64Data.trim());
        return Image.memory(
          bytes,
          fit: BoxFit.cover,
          errorBuilder: (ctx, err, stack) => fallback,
        );
      } catch (_) {
        return fallback;
      }
    }

    // Local file path (Android: /data/..., iOS: /var/... , file:///..., Windows: C:\...)
    String cleanFilePath = url;
    if (cleanFilePath.startsWith('file:///')) {
      cleanFilePath = cleanFilePath.substring(7);
    } else if (cleanFilePath.startsWith('file://')) {
      cleanFilePath = cleanFilePath.substring(7);
    }
    try {
      cleanFilePath = Uri.decodeFull(cleanFilePath);
    } catch (_) {}

    final isLocalPath = !url.startsWith('http://') && !url.startsWith('https://') && !url.startsWith('data:');

    if (isLocalPath) {
      try {
        final file = File(cleanFilePath);
        if (file.existsSync()) {
          return Image.file(
            file,
            fit: BoxFit.cover,
            errorBuilder: (ctx, err, stack) => fallback,
          );
        }
      } catch (_) {}
      if (!url.startsWith('http')) {
        return fallback;
      }
    }

    // Network image
    if (url.startsWith('http')) {
      return Image.network(
        url,
        fit: BoxFit.cover,
        loadingBuilder: (c, child, prog) {
          if (prog == null) return child;
          return Container(
            color: const Color(0xFF1E1B4B),
            child: const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFE500AC),
                ),
              ),
            ),
          );
        },
        errorBuilder: (ctx, err, stack) => fallback,
      );
    }

    return fallback;
  }

  Widget _buildImagePlaceholderCover(String title) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF312E81), Color(0xFF4C1D95), Color(0xFF831843)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  LucideIcons.sparkles,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.2,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMusicPlaceholderCover(String title) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF1E1B4B), Color(0xFF831843)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(LucideIcons.music, color: Colors.white, size: 26),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showImagePreviewDialog(GeneratedMediaItem item) {
    Widget imageWidget;
    final url = item.mediaUrl;

    if (url.startsWith('data:image') || url.contains(';base64,')) {
      try {
        final base64Data = url.contains(',') ? url.split(',').last : url;
        final bytes = base64Decode(base64Data.trim());
        imageWidget = Image.memory(bytes, fit: BoxFit.contain);
      } catch (_) {
        imageWidget = _buildImagePlaceholderCover(item.title);
      }
    } else if (url.startsWith('file://') || (!url.startsWith('http') && File(url).existsSync())) {
      imageWidget = Image.file(File(url.replaceFirst('file://', '')), fit: BoxFit.contain);
    } else {
      imageWidget = Image.network(
        url,
        fit: BoxFit.contain,
        loadingBuilder: (c, child, prog) {
          if (prog == null) return child;
          return const SizedBox(
            height: 250,
            child: Center(
              child: CircularProgressIndicator(color: Color(0xFFE500AC)),
            ),
          );
        },
        errorBuilder: (ctx, err, stack) => SizedBox(
          height: 220,
          child: _buildImagePlaceholderCover(item.title),
        ),
      );
    }

    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(LucideIcons.x, color: Colors.white, size: 26),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: imageWidget,
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE500AC),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              icon: const Icon(LucideIcons.messageSquare, size: 18),
              label: Text(
                LocaleService().isIndonesian ? 'Buka Obrolan' : 'Open Chat',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (c) => ChatScreen(
                      userProfile: _currentProfile,
                      sessionId: item.sessionId,
                    ),
                  ),
                ).then((_) => _loadSessions());
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: Color(0xFF94A3B8),
        letterSpacing: 0.6,
      ),
    );
  }

  Widget _buildChatItem(ChatSession session, {required bool isPinned}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: Key(session.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: const Color(0xFFEF4444),
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Icon(
            LucideIcons.trash2,
            color: Colors.white,
            size: 22,
          ),
        ),
        onDismissed: (direction) => _deleteChat(session),
        child: Container(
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
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () {
                HapticFeedback.lightImpact();
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => ChatScreen(
                      userProfile: _currentProfile,
                      sessionId: session.id,
                    ),
                  ),
                ).then((_) => _loadSessions());
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFDF2F8),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: MessagesCustomIcon(
                          size: 19,
                          color: Color(0xFFE500AC),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF1E293B),
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                session.formattedTime,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF94A3B8),
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            session.lastMessage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w400,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _togglePin(session),
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: PinCustomIcon(
                          size: 19,
                          color: isPinned
                              ? const Color(0xFFE500AC)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isSearching = _searchQuery.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                color: Color(0xFFFDF2F8),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  isSearching ? LucideIcons.searchX : LucideIcons.messagesSquare,
                  size: 26,
                  color: const Color(0xFFE500AC),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isSearching
                  ? (LocaleService().isIndonesian
                      ? 'Tidak ditemukan riwayat arsip'
                      : 'No archive chats found')
                  : LocaleService.tr('saved_chats_empty'),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              isSearching
                  ? (LocaleService().isIndonesian
                      ? 'Coba gunakan kata kunci pencarian yang berbeda'
                      : 'Try using different search keywords')
                  : (LocaleService().isIndonesian
                      ? 'Obrolan yang Anda sematkan atau arsipkan akan muncul di sini'
                      : 'Your pinned or archived conversations will appear here'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
