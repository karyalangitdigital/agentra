import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart' as ap;
import 'package:file_picker/file_picker.dart';
import 'barcode_scanner_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:path_provider/path_provider.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:uuid/uuid.dart';
import 'package:photo_view/photo_view.dart';

import '../theme/app_theme.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../models/user_profile.dart';
import '../services/ai_service.dart';
import '../services/storage_service.dart';
import '../services/edge_tts_service.dart';
import '../services/in_app_notification_service.dart';
import '../services/locale_service.dart';
import '../widgets/gradient_background.dart';
import '../widgets/code_element_builder.dart';
import '../widgets/custom_icons.dart';
import '../widgets/pdf_table_builder.dart';
import '../widgets/web_search_pill_widget.dart';
import '../services/web_search_service.dart';
import 'camera_screen.dart';
import 'subscription_screen.dart';

class ChatScreen extends StatefulWidget {
  final UserProfile userProfile;
  final String? initialPrompt;
  final String? initialImagePath;
  final bool autoStartVoice;
  final bool isNewChat;
  final String? sessionId;

  const ChatScreen({
    super.key,
    required this.userProfile,
    this.initialPrompt,
    this.initialImagePath,
    this.autoStartVoice = false,
    this.isNewChat = false,
    this.sessionId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  late UserProfile _currentProfile = widget.userProfile;
  late String _sessionId;
  String get _userKey => StorageService.getUserStorageKey(_currentProfile);

  final List<ChatMessage> _messages = [];
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AIService _aiService = AIService();
  final StorageService _storageService = StorageService();

  bool _isLoadingSession = false;
  bool _isReadyToShowMessages = true;
  bool _isGenerating = false;
  bool _showAttachmentMenu = false;
  String? _latestUserMsgId;
  final GlobalKey _latestUserMsgKey = GlobalKey();
  final Set<String> _likedMessages = {};
  final Set<String> _playingVoiceMsgIds = {};
  String? _speakingMsgId;
  String? _generatingTtsMsgId;
  final _uuid = const Uuid();

  // Music Player state (Suno AI Music playback)
  final ap.AudioPlayer _musicPlayer = ap.AudioPlayer();
  final ValueNotifier<String?> _activeMusicUrlNotifier = ValueNotifier<String?>(null);

  // STT / Voice Recording state
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  final EdgeTtsService _edgeTtsService = EdgeTtsService();
  bool _isRecording = false;
  bool _speechEnabled = false;
  bool _hasVoiceInput = false;
  double _voiceActivity = 0.0;
  String _recognizedVoiceWords = '';
  int _recordDurationSeconds = 0;
  Timer? _recordTimer;
  Timer? _waveformAnimTimer;
  final List<double> _recordingWaveforms = List.generate(28, (i) => 0.05);

  List<Map<String, dynamic>> get _promptSuggestions =>
      LocaleService().isIndonesian
          ? [
              {
                'label': 'Dongeng tidur',
                'prompt':
                    'Ceritakan dongeng sebelum tidur yang seru, hangat, dan menenangkan.',
              },
              {
                'label': 'Jadwal diet',
                'prompt':
                    'Buatkan jadwal menu diet sehat dan seimbang selama 7 hari.',
              },
              {
                'label': 'Rencana bisnis',
                'prompt':
                    'Bantu saya menyusun rancangan model bisnis dan strategi startup.',
              },
              {
                'label': 'Ringkasan kerja bulan ini',
                'prompt':
                    'Bantu saya merangkum pencapaian dan produktivitas kerja bulan ini.',
              },
              {
                'label': 'Gambar AI',
                'prompt':
                    'Buatkan saya gambar pemandangan anime cyberpunk di malam hari dengan visual memukau.',
              },
              {
                'label': 'Pola makan sehat',
                'prompt':
                    'Berikan panduan pola makan sehat bergizi untuk kebugaran harian.',
              },
              {
                'label': 'Musik AI',
                'prompt':
                    'Buatkan saya lagu pop modern Indonesia yang ceria dan penuh semangat.',
              },
            ]
          : [
              {
                'label': 'Goodnight stories',
                'prompt': 'Tell me a relaxing and engaging bedtime story.',
              },
              {
                'label': 'Diet schedule',
                'prompt':
                    'Create a healthy, balanced 7-day diet and meal plan.',
              },
              {
                'label': 'Business plan',
                'prompt':
                    'Help me develop a comprehensive business plan and startup strategy.',
              },
              {
                'label': "Summary of this month's work",
                'prompt':
                    'Help me summarize my monthly work achievements and productivity.',
              },
              {
                'label': 'AI Image',
                'prompt':
                    'Generate a stunning futuristic cyberpunk city at night with vibrant neon lighting.',
              },
              {
                'label': 'Healthy eating',
                'prompt':
                    'Give me a healthy nutritional meal pairing guide for daily wellness.',
              },
              {
                'label': 'AI Music',
                'prompt':
                    'Create an upbeat acoustic pop song with warm melody and catchy rhythm.',
              },
            ];

  List<Map<String, dynamic>> get _popularTopics => LocaleService().isIndonesian
      ? [
          {
            'title': 'AI di Bidang Medis',
            'subtitle': 'Transformasi diagnostik dan perawatan untuk kesehatan pasien.',
            'icon': LucideIcons.activity,
            'badgeColor': const Color(0xFF2563EB),
            'prompt': 'Bagaimana AI merevolusi dunia kesehatan, diagnostik medis, dan pengobatan personal?',
          },
          {
            'title': 'AI & Kreativitas',
            'subtitle': 'Memberdayakan seniman dengan alat kreasi digital modern.',
            'icon': LucideIcons.palette,
            'badgeColor': const Color(0xFFF59E0B),
            'prompt': 'Bagaimana AI memberdayakan seniman dan kreator dalam proses berkarya dan inovasi digital?',
          },
          {
            'title': 'Koding & Rekayasa',
            'subtitle': 'Tulis, telusuri bug, dan optimasi arsitektur perangkat lunak.',
            'icon': LucideIcons.codeXml,
            'badgeColor': const Color(0xFF7C3AED),
            'prompt': 'Bantu saya menulis kode, menemukan bug, dan optimasi arsitektur pemrograman.',
          },
          {
            'title': 'Penulisan Cerdas',
            'subtitle': 'Buat esai, artikel, dan copywriting berkualitas tinggi.',
            'icon': LucideIcons.penTool,
            'badgeColor': const Color(0xFF059669),
            'prompt': 'Bantu saya menulis artikel berkualitas tinggi dan copywriting yang menarik.',
          },
          {
            'title': 'Bisnis & Strategi',
            'subtitle': 'Kembangkan rencana bisnis dan proyeksi keuangan akurat.',
            'icon': LucideIcons.trendingUp,
            'badgeColor': const Color(0xFFE11D48),
            'prompt': 'Susun strategi bisnis komprehensif, analisis pasar, dan proyeksi keuangan.',
          },
          {
            'title': 'Bahasa & Terjemahan',
            'subtitle': 'Terjemahan multibahasa instan dan latihan percakapan.',
            'icon': LucideIcons.languages,
            'badgeColor': const Color(0xFF0891B2),
            'prompt': 'Bantu saya menerjemahkan dan melatih kemampuan percakapan dalam berbagai bahasa.',
          },
        ]
      : [
          {
            'title': 'AI in Healthcare',
            'subtitle': 'Transforming diagnostics and treatments for improved patient outcomes.',
            'icon': LucideIcons.activity,
            'badgeColor': const Color(0xFF2563EB),
            'prompt': 'How is AI transforming healthcare diagnostics and precision treatments?',
          },
          {
            'title': 'AI and Creativity',
            'subtitle': 'Empowering artists with innovative tools and creative possibilities.',
            'icon': LucideIcons.palette,
            'badgeColor': const Color(0xFFF59E0B),
            'prompt': 'How does AI empower digital creators and artists in their creative workflows?',
          },
          {
            'title': 'Code & Engineering',
            'subtitle': 'Write, debug, and optimize software architecture.',
            'icon': LucideIcons.codeXml,
            'badgeColor': const Color(0xFF7C3AED),
            'prompt': 'Help me write code, debug errors, and optimize clean software architecture.',
          },
          {
            'title': 'Smart Writing',
            'subtitle': 'Draft high-impact essays, copy, and reports.',
            'icon': LucideIcons.penTool,
            'badgeColor': const Color(0xFF059669),
            'prompt': 'Help me draft a compelling article with engaging copywriting.',
          },
          {
            'title': 'Business & Strategy',
            'subtitle': 'Develop business plans & financial models.',
            'icon': LucideIcons.trendingUp,
            'badgeColor': const Color(0xFFE11D48),
            'prompt': 'Formulate a comprehensive business strategy and financial forecast.',
          },
          {
            'title': 'Language & Translation',
            'subtitle': 'Real-time multilingual translation and voice practice.',
            'icon': LucideIcons.languages,
            'badgeColor': const Color(0xFF0891B2),
            'prompt': 'Help me practice conversations and translate between languages.',
          },
        ];

  @override
  void initState() {
    super.initState();
    _currentProfile = widget.userProfile;
    _sessionId = widget.sessionId ?? _uuid.v4();
    if (widget.sessionId != null) {
      _isLoadingSession = true;
      _isReadyToShowMessages = false;
    }
    _inputController.addListener(() {
      if (mounted) setState(() {});
    });
    _edgeTtsService.activeSpeakingMsgId.addListener(_onEdgeTtsActiveMsgChanged);
    _edgeTtsService.activeGeneratingMsgId.addListener(_onEdgeTtsActiveMsgChanged);
    _initSTT();
    _initChat();
  }

  void _onEdgeTtsActiveMsgChanged() {
    if (mounted) {
      setState(() {
        _speakingMsgId = _edgeTtsService.activeSpeakingMsgId.value;
        _generatingTtsMsgId = _edgeTtsService.activeGeneratingMsgId.value;
      });
    }
  }

  Future<void> _initSTT() async {
    try {
      _speechEnabled = await _speechToText.initialize(
        onError: (e) => debugPrint('STT error: $e'),
        onStatus: (status) => debugPrint('STT status: $status'),
      );
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('STT init error: $e');
    }
  }

  @override
  void dispose() {
    _edgeTtsService.stop();
    _edgeTtsService.activeSpeakingMsgId.removeListener(_onEdgeTtsActiveMsgChanged);
    _edgeTtsService.activeGeneratingMsgId.removeListener(_onEdgeTtsActiveMsgChanged);
    _activeMusicUrlNotifier.dispose();
    _musicPlayer.dispose();
    _inputController.dispose();
    _scrollController.dispose();
    _recordTimer?.cancel();
    _waveformAnimTimer?.cancel();
    super.dispose();
  }

  Future<void> _initChat() async {
    // 1. Refresh active profile
    try {
      final active = await _storageService.loadProfile();
      if (active.email.isNotEmpty && !active.isGuest) {
        _currentProfile = active;
      }
    } catch (_) {}

    // 2. Load existing session if sessionId is provided
    if (widget.sessionId != null) {
      final session = await _storageService.getUserChatSession(
        userKey: _userKey,
        sessionId: widget.sessionId!,
      );
      if (mounted) {
        if (session != null) {
          _sessionId = session.id;
          _messages.clear();
          _messages.addAll(session.messages);
        }
        setState(() {});

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          if (_scrollController.hasClients) {
            _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            if (_scrollController.hasClients) {
              _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
            }
            setState(() {
              _isLoadingSession = false;
              _isReadyToShowMessages = true;
            });
          });
        });
      }
    } else if (!widget.isNewChat && widget.initialPrompt == null) {
      final sessions = await _storageService.getUserChatSessions(_userKey);
      if (sessions.isNotEmpty && mounted) {
        _sessionId = sessions.first.id;
        setState(() {
          _messages.clear();
          _messages.addAll(sessions.first.messages);
          _isLoadingSession = false;
        });
      } else if (mounted) {
        setState(() => _isLoadingSession = false);
      }
    } else {
      if (mounted) {
        setState(() => _isLoadingSession = false);
      }
    }

    if (widget.initialImagePath != null && widget.initialImagePath!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleSendWithImage(
          imagePath: widget.initialImagePath!,
          caption: LocaleService().isIndonesian
              ? 'Bantu saya menganalisis dan mendeskripsikan gambar ini.'
              : 'Please help me analyze and describe this image.',
        );
      });
    } else if (widget.autoStartVoice) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _startVoiceRecording();
      });
    } else if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _handleSend(widget.initialPrompt!);
      });
    }

    _scrollToBottom();
  }

  Future<void> _saveCurrentSession() async {
    if (_messages.isEmpty) return;

    // Extract first meaningful user prompt for title
    String title = 'Percakapan AI';
    try {
      final firstUserMsg = _messages.firstWhere(
        (m) => m.sender == MessageSender.user && m.text.trim().isNotEmpty,
      );
      final clean = firstUserMsg.text.replaceAll('\n', ' ').trim();
      title = clean.length > 42 ? '${clean.substring(0, 42)}...' : clean;
    } catch (_) {}

    // Extract last message text for preview snippet
    String lastMessage = '';
    if (_messages.isNotEmpty) {
      lastMessage = _messages.last.text.replaceAll('\n', ' ').trim();
      if (lastMessage.length > 80) {
        lastMessage = '${lastMessage.substring(0, 80)}...';
      }
    }

    final session = ChatSession(
      id: _sessionId,
      userId: _userKey,
      title: title,
      lastMessage: lastMessage,
      lastUpdated: DateTime.now(),
      messages: List.from(_messages.where((m) => !m.isStreaming)),
    );

    await _storageService.saveUserChatSession(
      userKey: _userKey,
      session: session,
    );

    // Also extract and save any generated media permanently in the media vault
    final List<Map<String, dynamic>> mediaList = [];
    final Set<String> seenUrls = {};
    for (final msg in _messages.where((m) => !m.isStreaming && m.sender == MessageSender.ai)) {
      final text = msg.text;

      // 1. Audio
      final audioRegex = RegExp(r'\[(.*?)\]\(((?:https?:\/\/[^\)\s]+?(?:\.mp3|audiostream|tempfile|audio_url|suno)[^\)\s]*?))\)');
      final audioMatches = audioRegex.allMatches(text);
      for (final match in audioMatches) {
        final titleRaw = match.group(1) ?? 'Musik AI';
        final audioUrl = match.group(2) ?? '';
        if (audioUrl.isNotEmpty && !seenUrls.contains(audioUrl)) {
          seenUrls.add(audioUrl);

          final imgRegex = RegExp(r'!\[(.*?)\]\(([^\)\s]+)\)');
          final imgMatch = imgRegex.firstMatch(text);
          final coverUrl = imgMatch?.group(2)?.trim();
          final coverTitle = imgMatch?.group(1)?.trim();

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
            songTitle = title;
          }

          final genreRegex = RegExp(
              r'(?:🏷️\s*)?(?:Genre(?:\/Gaya)?|Style)\s*:\s*\*?\*?([^\*\n\r]+)\*?\*?',
              caseSensitive: false);
          final gMatch = genreRegex.firstMatch(text);
          String songGenre = '';
          if (gMatch != null && gMatch.group(1)!.trim().isNotEmpty) {
            songGenre = gMatch.group(1)!.trim();
          } else {
            final combinedText = '$title $text'.toLowerCase();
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

          mediaList.add({
            'id': 'music_${audioUrl.hashCode}',
            'type': 'music',
            'title': songTitle,
            'genre': songGenre,
            'mediaUrl': audioUrl,
            'coverUrl': coverUrl,
            'prompt': msg.text,
            'timestamp': msg.timestamp.toIso8601String(),
            'sessionId': _sessionId,
            'sessionTitle': title,
          });
        }
      }

      // 2. Images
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
            mediaList.add({
              'id': 'image_${imageUrl.hashCode}',
              'type': 'image',
              'title': promptTitle.isNotEmpty ? promptTitle : title,
              'mediaUrl': imageUrl,
              'coverUrl': imageUrl,
              'prompt': promptTitle,
              'timestamp': msg.timestamp.toIso8601String(),
              'sessionId': _sessionId,
              'sessionTitle': title,
            });
          }
        }

        if (msg.imagePath != null &&
            msg.imagePath!.isNotEmpty &&
            !seenUrls.contains(msg.imagePath!)) {
          final imgPath = msg.imagePath!;
          seenUrls.add(imgPath);
          mediaList.add({
            'id': 'image_${imgPath.hashCode}',
            'type': 'image',
            'title': title,
            'mediaUrl': imgPath,
            'coverUrl': imgPath,
            'prompt': msg.text,
            'timestamp': msg.timestamp.toIso8601String(),
            'sessionId': _sessionId,
            'sessionTitle': title,
          });
        }
      }
    }

    if (mediaList.isNotEmpty) {
      await _storageService.saveGeneratedMediaItemsBulk(_userKey, mediaList);
    }
  }

  void _scrollToBottom({bool smooth = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final pos = _scrollController.position;
      final target = pos.maxScrollExtent;
      if (!smooth) {
        // Always jump when requested directly (e.g., after sending a message)
        _scrollController.jumpTo(target);
      } else {
        if ((pos.pixels - target).abs() < 1.0) return;
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  // --- Voice / STT Recording Methods ---

  void _startVoiceRecording() async {
    HapticFeedback.heavyImpact();
    setState(() {
      _isRecording = true;
      _showAttachmentMenu = false;
      _recordDurationSeconds = 0;
      _recognizedVoiceWords = '';
      _hasVoiceInput = false;
      _voiceActivity = 0.0;
      for (int i = 0; i < _recordingWaveforms.length; i++) {
        _recordingWaveforms[i] = 0.05;
      }
    });

    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted && _isRecording) {
        setState(() {
          _recordDurationSeconds++;
        });
      }
    });

    // Studio Vocal Recording Spectrum Visualizer
    final random = math.Random();
    _waveformAnimTimer?.cancel();
    _waveformAnimTimer = Timer.periodic(const Duration(milliseconds: 45), (
      timer,
    ) {
      if (mounted && _isRecording) {
        setState(() {
          if (_hasVoiceInput || _recognizedVoiceWords.isNotEmpty) {
            _voiceActivity = math.min(1.0, _voiceActivity + 0.25);
            final center = _recordingWaveforms.length / 2.0;

            for (int i = 0; i < _recordingWaveforms.length; i++) {
              // Studio vocal envelope: center/mid vocal frequencies react strongest
              final distFromCenter = (i - center).abs() / center;
              final bellCurve = math.exp(
                -distFromCenter * distFromCenter * 2.0,
              );

              // Vocal harmonic flutter (like DAW / studio vocal meter)
              final flutter = 0.3 + random.nextDouble() * 0.7;
              final targetHeight = (_voiceActivity * bellCurve * flutter).clamp(
                0.08,
                1.0,
              );

              // Fast attack, smooth studio decay
              _recordingWaveforms[i] =
                  _recordingWaveforms[i] * 0.35 + targetHeight * 0.65;
            }
          } else {
            // Decay to clean flat silence when not speaking
            _voiceActivity = math.max(0.0, _voiceActivity - 0.18);
            for (int i = 0; i < _recordingWaveforms.length; i++) {
              _recordingWaveforms[i] = math.max(
                0.04,
                _recordingWaveforms[i] * 0.65,
              );
            }
          }
        });
      }
    });

    if (_speechEnabled) {
      try {
        await _speechToText.listen(
          onResult: (result) {
            if (mounted && _isRecording) {
              setState(() {
                _recognizedVoiceWords = result.recognizedWords;
                if (result.recognizedWords.isNotEmpty) {
                  _hasVoiceInput = true;
                }
              });
            }
          },
          onSoundLevelChange: (level) {
            if (mounted && _isRecording) {
              setState(() {
                // Sound level threshold: higher than background noise (1.5)
                _hasVoiceInput = level > 1.5;
                if (_hasVoiceInput) {
                  _voiceActivity = math.min(1.0, _voiceActivity + 0.25);
                }
              });
            }
          },
          listenOptions: stt.SpeechListenOptions(
            listenFor: const Duration(minutes: 2),
            pauseFor: const Duration(seconds: 4),
            localeId: 'id_ID',
          ),
        );
      } catch (_) {}
    }
  }

  void _cancelVoiceRecording() {
    HapticFeedback.lightImpact();
    _recordTimer?.cancel();
    _waveformAnimTimer?.cancel();
    try {
      _speechToText.stop();
    } catch (_) {}
    setState(() {
      _isRecording = false;
      _hasVoiceInput = false;
      _voiceActivity = 0.0;
      _recordDurationSeconds = 0;
      _recognizedVoiceWords = '';
    });
  }

  void _sendVoiceRecording() {
    HapticFeedback.mediumImpact();
    final durationSec = _recordDurationSeconds > 0
        ? _recordDurationSeconds
        : 19;
    final minStr = (durationSec ~/ 60).toString().padLeft(2, '0');
    final secStr = (durationSec % 60).toString().padLeft(2, '0');
    final formattedDuration = '$minStr.$secStr';

    final textToSend = _recognizedVoiceWords.trim().isNotEmpty
        ? _recognizedVoiceWords.trim()
        : 'Can these foods relieve stress, and where can I find them?';

    _recordTimer?.cancel();
    _waveformAnimTimer?.cancel();
    try {
      _speechToText.stop();
    } catch (_) {}

    setState(() {
      _isRecording = false;
    });

    _handleSendVoice(textToSend, formattedDuration);
  }

  void _handleSendVoice(String spokenText, String voiceDuration) async {
    final userMsg = ChatMessage(
      id: _uuid.v4(),
      text: spokenText,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
      isVoice: true,
      voiceDuration: voiceDuration,
    );
    _latestUserMsgId = userMsg.id;

    final isWebSearch = WebSearchService.isWebSearchIntent(spokenText);

    final aiMsgId = _uuid.v4();
    final aiPlaceholder = ChatMessage(
      id: aiMsgId,
      text: '',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
      isStreaming: true,
      isWebSearch: isWebSearch,
      isSearchingWeb: isWebSearch,
      webSearchQuery: isWebSearch ? spokenText : null,
    );

    setState(() {
      _messages.add(userMsg);
      _messages.add(aiPlaceholder);
      _isGenerating = true;
    });

    _scrollToBottom();

    if (isWebSearch) {
      try {
        final isIndo = LocaleService().isIndonesian;
        final searchResult = await WebSearchService().search(
          query: spokenText,
          isIndonesian: isIndo,
        );
        if (!_isGenerating || !mounted) return;

        final mappedSources = searchResult.sources.map((s) => s.toMap()).toList();

        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              isSearchingWeb: false,
              webSources: mappedSources,
              searchDurationSeconds: searchResult.durationSeconds,
            );
          }
        });

        String accumulated = '';
        int charIndex = 0;
        final fullText = searchResult.textResponse;
        while (charIndex < fullText.length) {
          if (!_isGenerating || !mounted) break;
          final take = (charIndex + 4 <= fullText.length) ? 4 : (fullText.length - charIndex);
          accumulated += fullText.substring(charIndex, charIndex + take);
          charIndex += take;
          setState(() {
            final index = _messages.indexWhere((m) => m.id == aiMsgId);
            if (index != -1) {
              _messages[index] = _messages[index].copyWith(
                text: accumulated,
                isStreaming: true,
                isSearchingWeb: false,
                webSources: mappedSources,
                searchDurationSeconds: searchResult.durationSeconds,
              );
            }
          });
          _scrollToBottom(smooth: false);
          await Future.delayed(const Duration(milliseconds: 14));
        }

        if (mounted && _isGenerating) {
          setState(() {
            final index = _messages.indexWhere((m) => m.id == aiMsgId);
            if (index != -1) {
              _messages[index] = _messages[index].copyWith(
                text: fullText,
                isStreaming: false,
                isSearchingWeb: false,
                webSources: mappedSources,
                searchDurationSeconds: searchResult.durationSeconds,
              );
            }
            _isGenerating = false;
          });
          _scrollToBottom(smooth: true);
          await _saveCurrentSession();
        }
        return;
      } catch (e) {
        debugPrint('Web search voice error: $e');
      }
    }

    try {
      final stream = _aiService.generateResponseStream(
        prompt: spokenText,
        history: _messages.where((m) => !m.isStreaming).toList(),
        profile: _currentProfile,
      );

      String accumulated = '';
      DateTime lastUpdate = DateTime.now();
      
      await for (final chunk in stream) {
        if (!_isGenerating || !mounted) break;
        accumulated = chunk;

        final now = DateTime.now();
        if (now.difference(lastUpdate).inMilliseconds > 60) {
          lastUpdate = now;
          setState(() {
            final index = _messages.indexWhere((m) => m.id == aiMsgId);
            if (index != -1) {
              _messages[index] = _messages[index].copyWith(
                text: accumulated,
                isStreaming: true,
              );
            }
          });
          _scrollToBottom(smooth: false);
        }
      }

      if (mounted && _isGenerating) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              text: accumulated,
              isStreaming: false,
            );
          }
          _isGenerating = false;
        });
        _scrollToBottom(smooth: true);
        await _saveCurrentSession();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              text: 'Maaf, terjadi kesalahan: $e',
              isStreaming: false,
            );
          }
          _isGenerating = false;
        });
        await _saveCurrentSession();
      }
    }
  }

  void _openCamera() async {
    HapticFeedback.lightImpact();
    setState(() => _showAttachmentMenu = false);
    final capturedPath = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (ctx) => CameraScreen(userProfile: _currentProfile),
      ),
    );

    if (capturedPath != null && capturedPath.isNotEmpty && mounted) {
      _handleSendWithImage(
        imagePath: capturedPath,
        caption: 'Bantu saya menganalisis dan mendeskripsikan foto ini.',
      );
    }
  }

  void _openDocumentFile() async {
    HapticFeedback.lightImpact();
    setState(() => _showAttachmentMenu = false);
    try {
      final result = await FilePickerPlatform.instance.pickFiles(
        type: FileType.any,
      );

      if (result.isNotEmpty && result.first.path != null) {
        final platformFile = result.first;
        final filePath = platformFile.path!;
        final fileName = platformFile.name;
        int bytes = 0;
        try {
          bytes = File(filePath).lengthSync();
        } catch (_) {}
        final formattedSize = _formatFileSize(bytes);

        // If it's a readable text document, extract a preview snippet for AI context
        String fileContentSnippet = '';
        try {
          final ext = fileName.split('.').last.toLowerCase();
          if ([
            'txt',
            'md',
            'json',
            'csv',
            'xml',
            'html',
            'dart',
            'js',
            'py',
            'yaml',
            'log',
          ].contains(ext)) {
            final file = File(filePath);
            final content = await file.readAsString();
            if (content.isNotEmpty) {
              final snippet = content.length > 2500
                  ? '${content.substring(0, 2500)}...\n[Truncated]'
                  : content;
              fileContentSnippet =
                  '\n\nIsi Dokumen ($fileName):\n```\n$snippet\n```';
            }
          }
        } catch (_) {}

        _handleSendWithFile(
          filePath: filePath,
          fileName: fileName,
          fileSize: formattedSize,
          caption: 'Bantu saya meninjau dan merangkum isi dokumen $fileName ini.',
          extraContentForAI: fileContentSnippet,
        );
      }
    } catch (e) {
      if (mounted) {
        InAppNotificationService.showNotice(
          message: 'Gagal memilih dokumen: $e',
          type: NotificationType.alert,
        );
      }
    }
  }

  String _formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _handleSendWithFile({
    required String filePath,
    required String fileName,
    required String fileSize,
    required String caption,
    String? extraContentForAI,
  }) async {
    if (_isGenerating) return;

    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    _inputController.clear();
    setState(() => _showAttachmentMenu = false);

    final userMsg = ChatMessage(
      id: _uuid.v4(),
      text: caption,
      filePath: filePath,
      fileName: fileName,
      fileSize: fileSize,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
      isVoice: false,
    );
    _latestUserMsgId = userMsg.id;

    final aiMsgId = _uuid.v4();
    final aiPlaceholder = ChatMessage(
      id: aiMsgId,
      text: '',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
      isStreaming: true,
    );

    setState(() {
      _messages.add(userMsg);
      _messages.add(aiPlaceholder);
      _isGenerating = true;
    });

    // Scroll immediately so bubble is visible right away
    _scrollToBottom(smooth: false);


    try {
      final promptText = extraContentForAI != null &&
              extraContentForAI.isNotEmpty
          ? '$caption$extraContentForAI'
          : '$caption (Dokumen "$fileName" ukuran $fileSize berhasil dilampirkan oleh pengguna)';

      final stream = _aiService.generateResponseStream(
        prompt: promptText,
        history: _messages.where((m) => !m.isStreaming).toList(),
        profile: _currentProfile,
        forceOpenAi: true,
      );

      String accumulated = '';
      DateTime lastUpdate = DateTime.now();

      await for (final chunk in stream) {
        if (!_isGenerating || !mounted) break;
        accumulated = chunk;

        final now = DateTime.now();
        if (now.difference(lastUpdate).inMilliseconds > 60) {
          lastUpdate = now;
          setState(() {
            final index = _messages.indexWhere((m) => m.id == aiMsgId);
            if (index != -1) {
              _messages[index] = _messages[index].copyWith(
                text: accumulated,
                isStreaming: true,
              );
            }
          });
          _scrollToBottom(smooth: false);
        }
      }

      if (mounted && _isGenerating) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              text: accumulated,
              isStreaming: false,
            );
          }
          _isGenerating = false;
        });
        _scrollToBottom(smooth: true);
        await _saveCurrentSession();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              text: 'Maaf, terjadi kesalahan: $e',
              isStreaming: false,
            );
          }
          _isGenerating = false;
        });
        await _saveCurrentSession();
      }
    }
  }

  void _openBarcodeScanner() async {
    HapticFeedback.lightImpact();
    setState(() => _showAttachmentMenu = false);
    final isId = LocaleService().isIndonesian;

    try {
      final barcodeCode = await Navigator.push<String>(
        context,
        MaterialPageRoute(
          builder: (ctx) => const BarcodeScannerScreen(),
        ),
      );

      if (barcodeCode == null || barcodeCode.trim().isEmpty) return;
      final barcodeScanRes = barcodeCode.trim();

      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(child: CircularProgressIndicator()),
      );

      try {
        String prompt = '';
        String? foundProductName;

        // 1. Cek Open Food Facts (Makanan, Minuman, Snack Indonesia & Global)
        try {
          final foodUrl = Uri.parse(
              'https://world.openfoodfacts.org/api/v2/product/$barcodeScanRes.json');
          final foodRes =
              await http.get(foodUrl).timeout(const Duration(seconds: 3));
          if (foodRes.statusCode == 200) {
            final data = json.decode(foodRes.body);
            if (data['status'] == 1 && data['product'] != null) {
              final pName = data['product']['product_name'] ??
                  data['product']['product_name_id'] ??
                  data['product']['product_name_en'];
              if (pName != null && pName.toString().trim().isNotEmpty) {
                foundProductName = pName.toString().trim();
              }
            }
          }
        } catch (_) {}

        // 2. Cek Google Books API (Buku / ISBN)
        if (foundProductName == null && (barcodeScanRes.startsWith('978') || barcodeScanRes.startsWith('979'))) {
          try {
            final bookUrl = Uri.parse(
                'https://www.googleapis.com/books/v1/volumes?q=isbn:$barcodeScanRes');
            final bookRes =
                await http.get(bookUrl).timeout(const Duration(seconds: 3));
            if (bookRes.statusCode == 200) {
              final data = json.decode(bookRes.body);
              if (data['totalItems'] != null && data['totalItems'] > 0) {
                foundProductName = data['items'][0]['volumeInfo']['title'];
              }
            }
          } catch (_) {}
        }

        if (foundProductName != null && foundProductName.isNotEmpty) {
          prompt =
              'Cari info di web tentang produk "$foundProductName" dengan barcode $barcodeScanRes. Berikan deskripsi lengkap produk, produsen, dan perkiraan harga pasarannya saat ini di Indonesia.';
        } else {
          // Trigger Agentra Live Web Search Engine untuk menelusuri nomor barcode
          prompt =
              'Cari info di web produk dengan barcode $barcodeScanRes. Sebutkan nama produk asli yang tepat dari barcode tersebut, produsen/kategori, spesifikasi, dan perkiraan harga jualnya di Indonesia.';
        }

        if (!mounted) return;
        Navigator.of(context).pop(); // Tutup loading dialog

        // Kirim & eksekusi dengan live web search
        _handleSend(prompt);
      } catch (e) {
        if (!mounted) return;
        Navigator.of(context).pop();
        InAppNotificationService.showNotice(
          message: isId ? 'Gagal mencari data produk: $e' : 'Failed to lookup product: $e',
          type: NotificationType.alert,
        );
      }
    } catch (e) {
      if (!mounted) return;
      InAppNotificationService.showNotice(
        message: isId ? 'Batal atau gagal memindai barcode.' : 'Cancelled or failed to scan barcode.',
        type: NotificationType.alert,
      );
    }
  }

  void _openPhotoLibrary() async {
    HapticFeedback.lightImpact();
    setState(() => _showAttachmentMenu = false);
    try {
      final picker = ImagePicker();
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (image != null && mounted) {
        _handleSendWithImage(
          imagePath: image.path,
          caption: 'Bantu saya menganalisis gambar dari galeri foto.',
        );
      }
    } catch (e) {
      if (mounted) {
        InAppNotificationService.showNotice(
          message: 'Gagal memilih foto: $e',
          type: NotificationType.alert,
        );
      }
    }
  }

  void _handleSendWithImage({
    required String imagePath,
    required String caption,
  }) async {
    if (_isGenerating) return;

    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    _inputController.clear();
    setState(() => _showAttachmentMenu = false);

    final userMsg = ChatMessage(
      id: _uuid.v4(),
      text: caption,
      imagePath: imagePath,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
      isVoice: false,
    );
    _latestUserMsgId = userMsg.id;

    final aiMsgId = _uuid.v4();
    final aiPlaceholder = ChatMessage(
      id: aiMsgId,
      text: '',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
      isStreaming: true,
    );

    setState(() {
      _messages.add(userMsg);
      _messages.add(aiPlaceholder);
      _isGenerating = true;
    });

    // Scroll immediately so bubble is visible right away
    _scrollToBottom(smooth: false);


    try {
      final stream = _aiService.generateResponseStream(
        prompt: '$caption (Foto berhasil dilampirkan oleh pengguna)',
        history: _messages.where((m) => !m.isStreaming).toList(),
        profile: _currentProfile,
        imagePath: imagePath,
      );

      String accumulated = '';
      DateTime lastUpdate = DateTime.now();

      await for (final chunk in stream) {
        if (!_isGenerating || !mounted) break;
        accumulated = chunk;

        final now = DateTime.now();
        if (now.difference(lastUpdate).inMilliseconds > 60) {
          lastUpdate = now;
          setState(() {
            final index = _messages.indexWhere((m) => m.id == aiMsgId);
            if (index != -1) {
              _messages[index] = _messages[index].copyWith(
                text: accumulated,
                isStreaming: true,
              );
            }
          });
          _scrollToBottom(smooth: false);
        }
      }

      if (mounted && _isGenerating) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              text: accumulated,
              isStreaming: false,
            );
          }
          _isGenerating = false;
        });
        _scrollToBottom(smooth: true);
        await _saveCurrentSession();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              text: 'Maaf, terjadi kesalahan: $e',
              isStreaming: false,
            );
          }
          _isGenerating = false;
        });
        await _saveCurrentSession();
      }
    }
  }

  void _handleSend([String? presetText]) async {
    final text = (presetText ?? _inputController.text).trim();
    if (text.isEmpty || _isGenerating) return;

    HapticFeedback.lightImpact();
    // Automatically close keyboard when sending message
    FocusScope.of(context).unfocus();
    _inputController.clear();
    setState(() {
      _showAttachmentMenu = false;
    });

    final userMsg = ChatMessage(
      id: _uuid.v4(),
      text: text,
      sender: MessageSender.user,
      timestamp: DateTime.now(),
      isVoice: false,
    );
    _latestUserMsgId = userMsg.id;

    final isWebSearch = WebSearchService.isWebSearchIntent(text);

    final aiMsgId = _uuid.v4();
    final aiPlaceholder = ChatMessage(
      id: aiMsgId,
      text: '',
      sender: MessageSender.ai,
      timestamp: DateTime.now(),
      isStreaming: true,
      isWebSearch: isWebSearch,
      isSearchingWeb: isWebSearch,
      webSearchQuery: isWebSearch ? text : null,
    );

    setState(() {
      _messages.add(userMsg);
      _messages.add(aiPlaceholder);
      _isGenerating = true;
    });

    // Scroll immediately so bubble is visible right away
    _scrollToBottom(smooth: false);


    if (isWebSearch) {
      try {
        final isIndo = LocaleService().isIndonesian;
        final searchResult = await WebSearchService().search(
          query: text,
          isIndonesian: isIndo,
        );
        if (!_isGenerating || !mounted) return;

        final mappedSources = searchResult.sources.map((s) => s.toMap()).toList();

        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              isSearchingWeb: false,
              webSources: mappedSources,
              searchDurationSeconds: searchResult.durationSeconds,
            );
          }
        });

        String accumulated = '';
        int charIndex = 0;
        final fullText = searchResult.textResponse;
        while (charIndex < fullText.length) {
          if (!_isGenerating || !mounted) break;
          final take = (charIndex + 4 <= fullText.length) ? 4 : (fullText.length - charIndex);
          accumulated += fullText.substring(charIndex, charIndex + take);
          charIndex += take;
          setState(() {
            final index = _messages.indexWhere((m) => m.id == aiMsgId);
            if (index != -1) {
              _messages[index] = _messages[index].copyWith(
                text: accumulated,
                isStreaming: true,
                isSearchingWeb: false,
                webSources: mappedSources,
                searchDurationSeconds: searchResult.durationSeconds,
              );
            }
          });
          _scrollToBottom(smooth: false);
          await Future.delayed(const Duration(milliseconds: 14));
        }

        if (mounted && _isGenerating) {
          setState(() {
            final index = _messages.indexWhere((m) => m.id == aiMsgId);
            if (index != -1) {
              _messages[index] = _messages[index].copyWith(
                text: fullText,
                isStreaming: false,
                isSearchingWeb: false,
                webSources: mappedSources,
                searchDurationSeconds: searchResult.durationSeconds,
              );
            }
            _isGenerating = false;
          });
          _scrollToBottom(smooth: true);
          await _saveCurrentSession();
        }
        return;
      } catch (e) {
        debugPrint('Web search send error: $e');
      }
    }

    try {
      final stream = _aiService.generateResponseStream(
        prompt: text,
        history: _messages.where((m) => !m.isStreaming).toList(),
        profile: _currentProfile,
      );

      String accumulated = '';
      DateTime lastUpdate = DateTime.now();
      
      await for (final chunk in stream) {
        if (!_isGenerating || !mounted) break;
        accumulated = chunk;

        final now = DateTime.now();
        if (now.difference(lastUpdate).inMilliseconds > 60) {
          lastUpdate = now;
          setState(() {
            final index = _messages.indexWhere((m) => m.id == aiMsgId);
            if (index != -1) {
              _messages[index] = _messages[index].copyWith(
                text: accumulated,
                isStreaming: true,
              );
            }
          });
          _scrollToBottom(smooth: false);
        }
      }

      if (mounted && _isGenerating) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              text: accumulated,
              isStreaming: false,
            );
          }
          _isGenerating = false;
        });
        _scrollToBottom(smooth: true);
        await _saveCurrentSession();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          final index = _messages.indexWhere((m) => m.id == aiMsgId);
          if (index != -1) {
            _messages[index] = _messages[index].copyWith(
              text: 'Maaf, terjadi kesalahan: $e',
              isStreaming: false,
            );
          }
          _isGenerating = false;
        });
        await _saveCurrentSession();
      }
    }
  }

  void _stopGenerating() {
    HapticFeedback.lightImpact();
    setState(() {
      _isGenerating = false;
      final index = _messages.indexWhere((m) => m.isStreaming);
      if (index != -1) {
        _messages[index] = _messages[index].copyWith(isStreaming: false);
      }
    });
  }

  void _startNewChat() {
    HapticFeedback.lightImpact();
    if (_isGenerating) {
      _stopGenerating();
    }
    _edgeTtsService.stop();
    setState(() {
      _sessionId = _uuid.v4();
      _messages.clear();
      _latestUserMsgId = null;
      _generatingTtsMsgId = null;
      _speakingMsgId = null;
      _playingVoiceMsgIds.clear();
      _inputController.clear();
      _showAttachmentMenu = false;
      _isGenerating = false;
    });
  }

  void _toggleVoicePlayback(ChatMessage msg) async {
    _speakMessage(msg);
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
  }


  void _toggleThumbsUp(String msgId) {
    HapticFeedback.selectionClick();
    if (_likedMessages.contains(msgId)) {
      setState(() {
        _likedMessages.remove(msgId);
      });
    } else {
      _showFeedbackDialog(msgId);
    }
  }

  void _showFeedbackDialog(String msgId) {
    HapticFeedback.lightImpact();
    final feedbackController = TextEditingController();
    final selectedTags = <String>{};

    final firstRowTags = [
      {'emoji': '🥳', 'label': 'Agree'},
      {'emoji': '💸', 'label': 'Valuable'},
      {'emoji': '🔮', 'label': 'Magic'},
    ];

    final secondRowTags = [
      {'emoji': '😁', 'label': 'Very helpful'},
      {'emoji': '✨', 'label': 'Harmless'},
    ];

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding:
                  const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(26),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.14),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      // Title
                      const Text(
                        "We'd love to hear your\nfeedback on Chatia!",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1E293B),
                          height: 1.22,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 14),

                      // First Row Tags
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ...firstRowTags.map((item) {
                            final label = item['label']!;
                            final emoji = item['emoji']!;
                            final isSel = selectedTags.contains(label);
                            return InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setDialogState(() {
                                  if (isSel) {
                                    selectedTags.remove(label);
                                  } else {
                                    selectedTags.add(label);
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5.5),
                                decoration: BoxDecoration(
                                  color: isSel
                                      ? const Color(0xFFFFF0F8)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isSel
                                        ? const Color(0xFFE500AC)
                                        : const Color(0xFFE2E8F0),
                                    width: isSel ? 1.3 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(emoji,
                                        style: const TextStyle(fontSize: 13)),
                                    const SizedBox(width: 4),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: isSel
                                            ? const Color(0xFFE500AC)
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 6),

                      // Second Row Tags
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ...secondRowTags.map((item) {
                            final label = item['label']!;
                            final emoji = item['emoji']!;
                            final isSel = selectedTags.contains(label);
                            return InkWell(
                              onTap: () {
                                HapticFeedback.selectionClick();
                                setDialogState(() {
                                  if (isSel) {
                                    selectedTags.remove(label);
                                  } else {
                                    selectedTags.add(label);
                                  }
                                });
                              },
                              borderRadius: BorderRadius.circular(18),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5.5),
                                decoration: BoxDecoration(
                                  color: isSel
                                      ? const Color(0xFFFFF0F8)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(
                                    color: isSel
                                        ? const Color(0xFFE500AC)
                                        : const Color(0xFFE2E8F0),
                                    width: isSel ? 1.3 : 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(emoji,
                                        style: const TextStyle(fontSize: 13)),
                                    const SizedBox(width: 4),
                                    Text(
                                      label,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color: isSel
                                            ? const Color(0xFFE500AC)
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Feedback Text Box
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: const Color(0xFFF1F5F9),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TextField(
                              controller: feedbackController,
                              maxLines: 3,
                              maxLength: 4000,
                              buildCounter: (
                                context, {
                                required currentLength,
                                required isFocused,
                                maxLength,
                              }) {
                                return Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '$currentLength/$maxLength',
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      color: Color(0xFF94A3B8),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                );
                              },
                              style: const TextStyle(
                                fontSize: 13,
                                color: Color(0xFF1E293B),
                                height: 1.3,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Type your feedbacks...',
                                hintStyle: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF94A3B8),
                                  fontWeight: FontWeight.w400,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Action Buttons: Cancel and Submit
                      Row(
                        children: [
                          // Cancel Button
                          Expanded(
                            child: Container(
                              height: 40,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFFE2E8F0),
                                  width: 1,
                                ),
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => Navigator.pop(ctx),
                                  child: const Center(
                                    child: Text(
                                      'Cancel',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFF1E293B),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),

                          // Submit Button
                          Expanded(
                            child: Container(
                              height: 40,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFE500AC),
                                    Color(0xFFC70094),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(20),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFE500AC)
                                        .withValues(alpha: 0.28),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    setState(() {
                                      _likedMessages.add(msgId);
                                    });
                                    InAppNotificationService.show(
                                      title: 'Feedback Diterima',
                                      message:
                                          'Terima kasih atas feedback yang Anda berikan!',
                                      type: NotificationType.success,
                                    );
                                  },
                                  child: const Center(
                                    child: Text(
                                      'Submit',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMarkdownImageWidget(Uri uri, String? title, String? alt) {
    final url = uri.toString();
    final isNetwork = url.startsWith('http://') || url.startsWith('https://');

    // For local files, decode the URI to get the actual file path
    // Uri.parse('/data/...').toFilePath() handles %20 etc correctly
    String localFilePath = url;
    if (!isNetwork) {
      try {
        localFilePath = Uri.decodeFull(url.replaceFirst('file://', ''));
      } catch (_) {
        localFilePath = url;
      }
    }

    return GestureDetector(
      onTap: () => _openFullscreenImage(localFilePath, alt ?? 'Hasil Gambar AI'),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: isNetwork
                ? Image.network(
                    url,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    loadingBuilder: (ctx, child, progress) {
                      if (progress == null) return child;
                      final total = progress.expectedTotalBytes;
                      final loaded = progress.cumulativeBytesLoaded;
                      return Container(
                        height: 220,
                        color: const Color(0xFFF8FAFC),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 28,
                                height: 28,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Color(0xFFE500AC),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                total != null
                                    ? 'Memuat ${(loaded / total * 100).toInt()}%'
                                    : 'Memuat gambar HD...',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                    errorBuilder: (ctx, err, stack) => Container(
                      height: 160,
                      color: const Color(0xFFF8FAFC),
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.imageOff, color: Color(0xFF94A3B8), size: 32),
                            SizedBox(height: 6),
                            Text(
                              'Gagal memuat gambar',
                              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : Image.file(
                    File(localFilePath),
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (ctx, err, stack) => Container(
                      height: 160,
                      color: const Color(0xFFF8FAFC),
                      child: const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(LucideIcons.imageOff, color: Color(0xFF94A3B8), size: 32),
                            SizedBox(height: 6),
                            Text(
                              'Gambar tidak ditemukan',
                              style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
          ),
          Positioned(
            bottom: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.maximize2, color: Colors.white, size: 12),
                  SizedBox(width: 4),
                  Text(
                    'Perbesar',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openFullscreenImage(String imageUrl, String title) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => _FullscreenImagePage(imageUrl: imageUrl, title: title),
      ),
    );
  }

  String _formatStructuredLyrics(String text) {
    if (text.isEmpty) return text;

    final tagRegex = RegExp(
      r'(\[(?:Verse|Chorus|Pre-Chorus|Bridge|Outro|Intro|Reff|Hook|Drop|Interlude|Post-Chorus|Solo|Refrain)[^\]]*\])',
      caseSensitive: false,
    );

    if (!tagRegex.hasMatch(text)) return text;

    final lines = text.split('\n');
    final formattedLines = <String>[];

    for (var rawLine in lines) {
      final line = rawLine.trim();
      if (line.isEmpty) {
        formattedLines.add('');
        continue;
      }

      if (tagRegex.hasMatch(line)) {
        final match = tagRegex.firstMatch(line)!;
        final tag = match.group(1)!;
        final rest = line.replaceFirst(tag, '').trim();

        formattedLines.add('\n**$tag**');
        if (rest.isNotEmpty) {
          formattedLines.add('$rest  ');
        }
      } else if (line.startsWith('🎵') ||
          line.startsWith('📝') ||
          line.startsWith('#') ||
          line.startsWith('*')) {
        formattedLines.add(line);
      } else {
        // Regular lyric line: trailing 2 spaces ensure markdown line break
        formattedLines.add('$line  ');
      }
    }

    return formattedLines
        .join('\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  String _formatChatMarkdown(String text) {
    if (!text.contains('.mp3') &&
        !text.contains('audiostream') &&
        !text.contains('tempfile') &&
        !text.contains('audio_url') &&
        !text.contains('suno')) {
      return text;
    }

    // Extract audio URL - handles [anything](audioUrl) or raw https://...mp3
    final audioRegex = RegExp(
        r'\[(.*?)\]\(((?:https?:\/\/[^\)\s]+?(?:\.mp3|audiostream|tempfile|audio_url|suno)[^\)\s]*?))\)');
    var match = audioRegex.firstMatch(text);
    String? audioUrl;
    if (match != null) {
      audioUrl = match.group(2);
    } else {
      final rawUrlRegex = RegExp(
          r'(https?:\/\/[^\s\)]+?(?:\.mp3|audiostream|tempfile|audio_url)[^\s\)]*)');
      final rawMatch = rawUrlRegex.firstMatch(text);
      if (rawMatch != null) {
        audioUrl = rawMatch.group(1);
      }
    }

    if (audioUrl == null) return text;

    // Remove all markdown audio links and raw audio URLs from text
    var cleanText = text
        .replaceAll(audioRegex, '')
        .replaceAll(audioUrl, '')
        .trim();

    // Clean up any remaining "[Putar Musik]" or "[▶ Putar Musik]" or "[▶ Versi Alternatif]" or "Putar Musik"
    cleanText = cleanText
        .replaceAll(
            RegExp(r'\[\s*(▶\s*)?(Putar Musik|Versi Alternatif|audio)\s*\](?:\([^\)]*\))?',
                caseSensitive: false),
            '')
        .replaceAll(
            RegExp(r'^\s*(▶\s*)?(Putar Musik|Versi Alternatif)\s*$',
                multiLine: true, caseSensitive: false),
            '')
        .trim();

    // Format lyrics structure cleanly
    cleanText = _formatStructuredLyrics(cleanText);

    // Extract image if present at top
    final imgRegex = RegExp(r'(!\[.*?\]\(.*?\))');
    final imgMatch = imgRegex.firstMatch(cleanText);

    if (imgMatch != null) {
      final imgMarkdown = imgMatch.group(1)!;
      cleanText = cleanText.replaceFirst(imgMarkdown, '').trim();
      return '$imgMarkdown\n\n[audio]($audioUrl)\n\n$cleanText';
    }

    return '[audio]($audioUrl)\n\n$cleanText';
  }

  Widget _buildMusicPlayerPill(String audioUrl, String title) {
    return MusicPlayerPillWidget(
      audioUrl: audioUrl,
      title: title,
      player: _musicPlayer,
      activeUrlNotifier: _activeMusicUrlNotifier,
      onStopOtherAudio: () {
        _edgeTtsService.stop();
      },
    );
  }

  void _handleMarkdownLinkTap(String text, String? href, String? title) {
    if (href == null || href.isEmpty) return;
    HapticFeedback.lightImpact();

    // Check if it's an audio / music link from Suno
    if (href.endsWith('.mp3') ||
        href.contains('audiostream') ||
        href.contains('tempfile') ||
        href.contains('audio_url') ||
        href.contains('suno')) {
      return;
    }

    // Default clipboard copy
    Clipboard.setData(ClipboardData(text: href));
    HapticFeedback.lightImpact();
  }

  void _speakMessage(ChatMessage msg) async {
    HapticFeedback.lightImpact();
    if (_speakingMsgId == msg.id ||
        _generatingTtsMsgId == msg.id ||
        _edgeTtsService.currentSpeakingMsgId == msg.id ||
        _edgeTtsService.currentGeneratingMsgId == msg.id) {
      await _edgeTtsService.stop();
      if (mounted) {
        setState(() {
          _generatingTtsMsgId = null;
          _speakingMsgId = null;
          _playingVoiceMsgIds.remove(msg.id);
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _playingVoiceMsgIds.clear();
          _generatingTtsMsgId = msg.id;
          _speakingMsgId = null;
          _playingVoiceMsgIds.add(msg.id);
        });
      }
      try {
        final text = msg.text.trim();
        if (text.isNotEmpty) {
          await _edgeTtsService.speak(
            text,
            msgId: msg.id,
            voice: EdgeTtsService.defaultVoice,
            rate: '+0%',
            pitch: '+0Hz',
          );
        }
      } catch (_) {
        if (mounted) {
          setState(() {
            _generatingTtsMsgId = null;
            _speakingMsgId = null;
            _playingVoiceMsgIds.remove(msg.id);
          });
        }
      }
    }
  }

  void _openSubscriptions() {
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => SubscriptionScreen(
          userProfile: _currentProfile,
          onProfileUpdated: (updated) {
            setState(() => _currentProfile = updated);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final keyboardHeight = MediaQuery.of(context).viewInsets.bottom;
    // Compute the actual input bar height: top padding (6) + row (50) + bottom padding.
    // This is CONSTANT (no keyboardHeight) so maxScrollExtent never changes → no bounce.
    final inputBarBottomPadding = math.max(bottomPadding, 12.0) + 6.0;
    final listViewBottomPadding = 6.0 + 50.0 + inputBarBottomPadding + 8.0; // +8 safety buffer

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemStatusBarContrastEnforced: false,
        systemNavigationBarColor: Color(0x00000001),
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: false,
        body: GradientBackground(
          child: Stack(
            children: [
              // Main Layout: Full-screen scrollable content with bottom padding
              // that accounts for input bar + keyboard so it never changes size
              Positioned.fill(
                child: Stack(
                  children: [
                    if (_messages.isEmpty && !_isLoadingSession)
                      _buildNewChatGreetingView(topPadding)
                    else
                      Opacity(
                        opacity: _isReadyToShowMessages ? 1.0 : 0.0,
                        child: _buildMessagesListView(topPadding, listViewBottomPadding),
                      ),
                    if (_isLoadingSession || !_isReadyToShowMessages)
                      const Center(
                        child: SizedBox(
                          width: 28,
                          height: 28,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Color(0xFFE500AC),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Input Bar: Positioned at the bottom, moves up with keyboard.
              // Container with solid background prevents list content from
              // bleeding through behind the input bar and system nav bar.
              Positioned(
                left: 0,
                right: 0,
                bottom: keyboardHeight,
                child: Container(
                  // Solid background matching app gradient bottom color
                  // so list content is completely hidden behind the input bar
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Color(0x00FFF7E3), // fully transparent at top edge
                        Color(0xFFFFF7E3), // solid cream below
                      ],
                      stops: [0.0, 0.35],
                    ),
                  ),
                  child: _isRecording
                      ? _buildVoiceRecordingBar(bottomPadding)
                      : _buildBottomInputArea(bottomPadding),
                ),
              ),

              // Floating Top Navigation Bar (Buttons float over scrolling text)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Container(
                  padding: EdgeInsets.only(
                    top: math.max(topPadding, 16.0) + 6.0,
                    bottom: 8.0,
                  ),
                  child: _buildTopNavBar(),
                ),
              ),

              // Attachment Menu Overlay Popup
              if (_showAttachmentMenu)
                Positioned(
                  left: 20,
                  bottom: keyboardHeight + math.max(bottomPadding, 12.0) + 64.0,
                  child: _buildAttachmentPopup()
                      .animate()
                      .fadeIn(duration: 200.ms)
                      .scale(
                        begin: const Offset(0.85, 0.85),
                        end: const Offset(1.0, 1.0),
                        duration: 200.ms,
                        curve: Curves.easeOutBack,
                      ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // Top Bar with Circular Back (Left) and Solid Pink "Upgrade" Button (Right)
  Widget _buildTopNavBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Circular Back Button
          InkWell(
            onTap: () {
              Navigator.pop(context);
            },
            borderRadius: BorderRadius.circular(19),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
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

          // Right Action Button:
          // In active chat or when loading a saved session: Circular New Chat button
          // In initial greeting menu (_messages.isEmpty and no sessionId): Pink Upgrade pill button
          if (_messages.isNotEmpty || widget.sessionId != null)
            InkWell(
              onTap: _startNewChat,
              borderRadius: BorderRadius.circular(19),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFF1F5F9), width: 1),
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
              onTap: () {
                HapticFeedback.selectionClick();
                _openSubscriptions();
              },
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE500AC),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  LocaleService.tr('chat_upgrade'),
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
    );
  }

  Widget _buildSuggestionPill(Map<String, dynamic> item, {bool isCompact = false}) {
    final label = item['label'] as String;
    final prompt = item['prompt'] as String;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        onTap: () {
          HapticFeedback.lightImpact();
          _handleSend(prompt);
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 11 : 14,
            vertical: isCompact ? 8 : 9,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFFF1F5F9),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                spreadRadius: 0,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: isCompact ? 12.5 : 13,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF1E293B),
            ),
          ),
        ),
      ),
    );
  }

  // 1. Initial "New Chat" View
  Widget _buildNewChatGreetingView(double topPadding) {
    final displayName = _currentProfile.name.isNotEmpty
        ? _currentProfile.name
        : 'User';

    return SingleChildScrollView(
      clipBehavior: Clip.none,
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: math.max(topPadding, 16.0) + 75.0,
        bottom: 24.0,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 28),

          // Greeting Headline: Hello, [Name]\nHow can I help?
          Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: LocaleService().isIndonesian
                          ? 'Halo, $displayName\n'
                          : 'Hello, $displayName\n',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                        letterSpacing: -0.4,
                      ),
                    ),
                    TextSpan(
                      text: LocaleService().isIndonesian
                          ? 'Hal apa yang mau Anda tanyakan?'
                          : 'What would you like to ask?',
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF334155),
                        letterSpacing: -0.2,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
                textAlign: TextAlign.center,
              )
              .animate()
              .fadeIn(duration: 500.ms)
              .slideY(begin: 0.15, end: 0, curve: Curves.easeOutQuad),

          const SizedBox(height: 14),

          // Suggestion Pills (3 fixed rows matching design: Row 1: Dongeng & Diet, Row 2: Bisnis & Kerja, Row 3: Gambar AI, Pola Makan, Musik AI)
          Column(
            children: [
              // Row 1
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildSuggestionPill(_promptSuggestions[0]),
                    const SizedBox(width: 8),
                    _buildSuggestionPill(_promptSuggestions[1]),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Row 2
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildSuggestionPill(_promptSuggestions[2]),
                    const SizedBox(width: 8),
                    _buildSuggestionPill(_promptSuggestions[3]),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Row 3: Gambar AI (left blue mark), Pola makan sehat (center), Musik AI (right blue mark)
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _buildSuggestionPill(_promptSuggestions[4], isCompact: true),
                    const SizedBox(width: 6),
                    _buildSuggestionPill(_promptSuggestions[5], isCompact: true),
                    const SizedBox(width: 6),
                    _buildSuggestionPill(_promptSuggestions[6], isCompact: true),
                  ],
                ),
              ),
            ],
          )
          .animate()
          .fadeIn(delay: 250.ms, duration: 500.ms)
          .slideY(begin: 0.1, end: 0, curve: Curves.easeOutQuad),

          const SizedBox(height: 14),

          // Popular topics Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                LocaleService().isIndonesian ? 'Topik populer' : 'Popular topics',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                  letterSpacing: -0.3,
                ),
              ),
              InkWell(
                splashColor: Colors.transparent,
                highlightColor: Colors.transparent,
                hoverColor: Colors.transparent,
                onTap: () => _handleSend(
                  LocaleService().isIndonesian
                      ? 'Tampilkan daftar topik populer dan pertanyaan umum tentang AI.'
                      : 'Show the list of popular AI topics and frequently asked questions.',
                ),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    LocaleService.tr('see_all'),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFE500AC),
                    ),
                  ),
                ),
              ),
            ],
          ).animate().fadeIn(delay: 350.ms, duration: 400.ms),

          const SizedBox(height: 14),

          // Popular topics Bento Grid
          Builder(
            builder: (context) {
              final topics = _popularTopics;
              if (topics.isEmpty) return const SizedBox.shrink();
              final topic0 = topics[0];
              final topic1 = topics.length > 1 ? topics[1] : topic0;
              final topic2 = topics.length > 2 ? topics[2] : topic1;
              final additionalTopics = topics.length > 3
                  ? topics.sublist(3)
                  : <Map<String, dynamic>>[];

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Left Column: 1 Large Tall Card (AI in Healthcare)
                            Expanded(
                              child: _buildLargePopularTopicCard(topic0),
                            ),
                            const SizedBox(width: 12),

                            // Right Column: 2 Stacked Split Cards (AI & Creativity + Code & Engineering)
                            Expanded(
                              child: Column(
                                children: [
                                  Expanded(
                                    child: _buildCompactPopularTopicCard(
                                      topic1,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Expanded(
                                    child: _buildCompactPopularTopicCard(
                                      topic2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                      .animate()
                      .fadeIn(delay: 450.ms, duration: 500.ms)
                      .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),

                  if (additionalTopics.isNotEmpty) ...[
                    const SizedBox(height: 14),

                    // Additional Capability Cards Horizontal Scroll
                    SizedBox(
                          height: 86,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            clipBehavior: Clip.none,
                            physics: const ClampingScrollPhysics(),
                            itemCount: additionalTopics.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(width: 12),
                            itemBuilder: (context, index) {
                              return _buildHorizontalCapabilityCard(
                                additionalTopics[index],
                              );
                            },
                          ),
                        )
                        .animate()
                        .fadeIn(delay: 550.ms, duration: 500.ms)
                        .slideY(begin: 0.08, end: 0, curve: Curves.easeOutQuad),
                  ],
                ],
              );
            },
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // 1. Large Tall Card for Left Column
  Widget _buildLargePopularTopicCard(Map<String, dynamic> topic) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            spreadRadius: 0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          onTap: () {
            HapticFeedback.lightImpact();
            _handleSend(topic['prompt'] as String);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: topic['badgeColor'] as Color,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    topic['icon'] as IconData,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                topic['title'] as String,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF1E293B),
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                topic['subtitle'] as String,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: Color(0xFF64748B),
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 2. Compact Split Card for Right Column Stack
  Widget _buildCompactPopularTopicCard(Map<String, dynamic> topic) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          onTap: () {
            HapticFeedback.lightImpact();
            _handleSend(topic['prompt'] as String);
          },
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: topic['badgeColor'] as Color,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    topic['icon'] as IconData,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      topic['title'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      topic['subtitle'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF64748B),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 3. Horizontal Capability Card for Additional Capabilities Scroll
  Widget _buildHorizontalCapabilityCard(Map<String, dynamic> topic) {
    return Container(
      width: 210,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          onTap: () {
            HapticFeedback.lightImpact();
            _handleSend(topic['prompt'] as String);
          },
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: topic['badgeColor'] as Color,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    topic['icon'] as IconData,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      topic['title'] as String,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1E293B),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      topic['subtitle'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w400,
                        color: Color(0xFF64748B),
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 2. Active Messages List View
  Widget _buildMessagesListView(double topPadding, [double bottomPadding = 80.0]) {
    return ListView.builder(
      controller: _scrollController,
      physics: const ClampingScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: math.max(topPadding, 16.0) + 54.0,
        bottom: bottomPadding,
      ),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final msg = _messages[index];
        return _buildMessageItem(msg);
      },
    );
  }


  Widget _buildMessageItem(ChatMessage msg) {
    final isUser = msg.sender == MessageSender.user;
    final isLatestUserMsg = isUser && (msg.id == _latestUserMsgId);

    // User Message Bubble (Right aligned, Pink gradient)
    if (isUser) {
      if (msg.isVoice) {
        // Voice Note Audio Waveform Bubble
        final isPlaying = _playingVoiceMsgIds.contains(msg.id);
        final durationLabel = msg.voiceDuration ?? '00.19';

        return Padding(
          key: isLatestUserMsg ? _latestUserMsgKey : null,
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _toggleVoicePlayback(msg),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE500AC).withValues(alpha: 0.3),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Play / Pause Icon Button
                        Container(
                          padding: const EdgeInsets.all(4),
                          child: Icon(
                            isPlaying ? LucideIcons.pause : LucideIcons.play,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Sound Waveform Bars
                        _buildVoiceBubbleWaveform(isPlaying),

                        const SizedBox(width: 12),

                        // Duration Timer
                        Text(
                          durationLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      }

      if (msg.imagePath != null) {
        // Unified image card with clean white background and dark text caption
        return Padding(
          key: isLatestUserMsg ? _latestUserMsgKey : null,
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.74,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // White area with photo
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(15),
                          child: Image.file(
                            File(msg.imagePath!),
                            width: double.infinity,
                            height: 140,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => Container(
                              height: 120,
                              color: const Color(0xFFE2E8F0),
                              child: const Center(
                                child: Icon(
                                  LucideIcons.image,
                                  color: Color(0xFF94A3B8),
                                  size: 36,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Clean white text caption bar
                      if (msg.text.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                          color: Colors.white,
                          child: Text(
                            msg.text,
                            style: const TextStyle(
                              color: Color(0xFF1E293B),
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              height: 1.35,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }

      if (msg.filePath != null) {
        // Document File Attachment Bubble (Solid White with Border on Document card)
        final fileName = msg.fileName ?? 'Dokumen';
        final fileSize = msg.fileSize ?? '';

        return Padding(
          key: isLatestUserMsg ? _latestUserMsgKey : null,
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.76,
                ),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Document Card with border
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAFAFA),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFFE2E8F0),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF0F8),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(
                              child: Icon(
                                LucideIcons.fileText,
                                color: Color(0xFFE500AC),
                                size: 20,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFF1E293B),
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                if (fileSize.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    fileSize,
                                    style: const TextStyle(
                                      color: Color(0xFF64748B),
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (msg.text.isNotEmpty && msg.text != fileName) ...[
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4.0),
                        child: Text(
                          msg.text,
                          style: const TextStyle(
                            color: Color(0xFF1E293B),
                            fontSize: 13.5,
                            fontWeight: FontWeight.w500,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      }

      // Normal Text User Bubble
      return Padding(
        key: isLatestUserMsg ? _latestUserMsgKey : null,
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.74,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFE500AC).withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                msg.text,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // If AI is still thinking (empty text & isStreaming)
    if (msg.text.isEmpty && msg.isStreaming) {
      if (msg.isWebSearch) {
        return Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 18, top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              WebSearchPillWidget(
                isSearching: true,
                query: msg.webSearchQuery,
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildAnimatedDot(0),
                  const SizedBox(width: 4),
                  _buildAnimatedDot(1),
                  const SizedBox(width: 4),
                  _buildAnimatedDot(2),
                ],
              ),
            ],
          ),
        );
      }
      return Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 18, top: 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildAnimatedDot(0),
              const SizedBox(width: 4),
              _buildAnimatedDot(1),
              const SizedBox(width: 4),
              _buildAnimatedDot(2),
            ],
          ),
        ),
      );
    }

    // AI Response Bubble (Large white card with pink action icons)
    final isLiked = _likedMessages.contains(msg.id);
    final displayText = (msg.showTranslation && msg.translatedText != null && msg.translatedText!.isNotEmpty)
        ? msg.translatedText!
        : msg.text;

    final imageMatch = RegExp(r'!\[(.*?)\]\((.*?)\)').firstMatch(displayText);
    final bool hasMarkdownImage = imageMatch != null;
    final String? altText = hasMarkdownImage ? imageMatch.group(1) : null;
    final String? imageUrl = hasMarkdownImage ? imageMatch.group(2) : null;
    final String textWithoutImage = hasMarkdownImage
        ? displayText.replaceFirst(imageMatch.group(0)!, '').trim()
        : displayText;

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Container(
        width: double.infinity,
        padding: hasMarkdownImage
            ? EdgeInsets.zero
            : const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Web Search Status & Sources Pill
            if (msg.isWebSearch)
              WebSearchPillWidget(
                isSearching: msg.isSearchingWeb,
                searchDurationSeconds: msg.searchDurationSeconds ?? 1,
                sources: msg.webSources ?? [],
                query: msg.webSearchQuery,
              ),

            // AI Text Stream / Markdown
            if (hasMarkdownImage) ...[
              // Thin white padding for image (8px on all sides, matching user photo bubble)
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: _buildMarkdownImageWidget(
                  Uri.parse(imageUrl ?? ''),
                  null,
                  altText,
                ),
              ),

              if (textWithoutImage.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
                  child: MarkdownBody(
                    data: _formatChatMarkdown(textWithoutImage),
                    selectable: false,
                    styleSheet: _buildMarkdownStyleSheet(),
                    builders: {
                      'code': CodeElementBuilder(isStreaming: msg.isStreaming),
                      'a': MusicLinkBuilder(playerBuilder: _buildMusicPlayerPill),
                      'table': TableElementBuilder(),
                    },
                    sizedImageBuilder: (config) =>
                        _buildMarkdownImageWidget(config.uri, config.title, config.alt),
                    onTapLink: _handleMarkdownLinkTap,
                  ),
                ),
            ] else ...[
              if (msg.isTranslating)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDF2F8),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFFBCFE8)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: Color(0xFFE500AC),
                        ),
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Menerjemahkan pesan...',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFE500AC),
                        ),
                      ),
                    ],
                  ),
                ),
              if (msg.showTranslation && msg.translatedText != null && msg.translatedText!.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(LucideIcons.languages, size: 13, color: Color(0xFFE500AC)),
                      const SizedBox(width: 6),
                      Text(
                        'Terjemahan (${widget.userProfile.preferredLanguage.isNotEmpty ? widget.userProfile.preferredLanguage : "Indonesia"})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                MarkdownBody(
                  data: _formatChatMarkdown(msg.translatedText ?? msg.text),
                  selectable: false,
                  styleSheet: _buildMarkdownStyleSheet(),
                  builders: {
                    'code': CodeElementBuilder(isStreaming: false),
                    'a': MusicLinkBuilder(playerBuilder: _buildMusicPlayerPill),
                    'table': TableElementBuilder(),
                  },
                  sizedImageBuilder: (config) =>
                      _buildMarkdownImageWidget(config.uri, config.title, config.alt),
                  onTapLink: _handleMarkdownLinkTap,
                ),
              ] else ...[
                MarkdownBody(
                  data: _formatChatMarkdown(msg.text),
                  selectable: false,
                  styleSheet: _buildMarkdownStyleSheet(),
                  builders: {
                    'code': CodeElementBuilder(isStreaming: msg.isStreaming),
                    'a': MusicLinkBuilder(playerBuilder: _buildMusicPlayerPill),
                    'table': TableElementBuilder(),
                  },
                  sizedImageBuilder: (config) =>
                      _buildMarkdownImageWidget(config.uri, config.title, config.alt),
                  onTapLink: _handleMarkdownLinkTap,
                ),
              ],
            ],

            // AI Bottom Action Bar (Pink icons: Copy, Like, Audio, Translate, Regenerate)
            // Completely stabilized with fixed button heights so the bubble never shifts or stretches
            if (!msg.isStreaming && msg.text.isNotEmpty) ...[
              SizedBox(height: hasMarkdownImage ? 10 : 22),
              Padding(
                padding: hasMarkdownImage
                    ? const EdgeInsets.fromLTRB(14, 0, 14, 12)
                    : EdgeInsets.zero,
                child: Row(
                  children: [
                    // Copy Icon
                    InkWell(
                      onTap: () => _copyToClipboard((msg.showTranslation ? msg.translatedText : null) ?? msg.text),
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.all(5.0),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: Center(
                            child: CopyCustomIcon(
                              size: 19,
                              color: Color(0xFFE500AC),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Thumbs Up / Like Icon
                    InkWell(
                      onTap: () => _toggleThumbsUp(msg.id),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(5.0),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: Center(
                            child: LikeCustomIcon(
                              size: 17,
                              color: const Color(0xFFE500AC),
                              isLiked: isLiked,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Audio / Speaker Icon (with loading spinner while Edge TTS is generating & StopCustomIcon while speaking)
                    InkWell(
                      onTap: () => _speakMessage(msg),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.all(5.0),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: Center(
                            child: _generatingTtsMsgId == msg.id
                                ? const SizedBox(
                                    width: 15,
                                    height: 15,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Color(0xFFE500AC),
                                      ),
                                    ),
                                  )
                                : _speakingMsgId == msg.id
                                    ? const StopCustomIcon(
                                        size: 18,
                                        color: Color(0xFFE500AC),
                                      )
                                    : const SpeakerCustomIcon(
                                        size: 19,
                                        color: Color(0xFFE500AC),
                                      ),
                          ),
                        ),
                      ),
                    ),

                    const Spacer(),

                    // Regenerate Icon
                    InkWell(
                      onTap: () => _handleSend(
                        widget.userProfile.preferredLanguage.toLowerCase().contains('english')
                            ? 'Please explain the previous answer in a simpler way.'
                            : 'Tolong jelaskan kembali jawaban sebelumnya dengan cara yang lebih sederhana.',
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: const Padding(
                        padding: EdgeInsets.all(5.0),
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: Center(
                            child: RegenerateCustomIcon(
                              size: 17,
                              color: Color(0xFFE500AC),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  MarkdownStyleSheet _buildMarkdownStyleSheet() {
    return MarkdownStyleSheet(
      p: const TextStyle(
        color: Color(0xFF1E293B),
        fontSize: 14,
        height: 1.5,
        fontWeight: FontWeight.w400,
      ),
      h1: const TextStyle(
        color: Color(0xFF1E293B),
        fontSize: 17,
        fontWeight: FontWeight.w700,
      ),
      h2: const TextStyle(
        color: Color(0xFF1E293B),
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
      ),
      h3: const TextStyle(
        color: Color(0xFF1E293B),
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
      horizontalRuleDecoration: const BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Color(0xFFE2E8F0),
            width: 1.0,
          ),
        ),
      ),
    );
  }

  Widget _buildVoiceBubbleWaveform(bool isPlaying) {
    const barHeights = [
      6.0,
      12.0,
      18.0,
      24.0,
      16.0,
      20.0,
      26.0,
      14.0,
      22.0,
      18.0,
      25.0,
      28.0,
      20.0,
      16.0,
      22.0,
      26.0,
      18.0,
      12.0,
      15.0,
      8.0,
      5.0,
      3.0,
      2.0,
    ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: List.generate(barHeights.length, (index) {
        final height = barHeights[index];
        return Container(
          width: 2.5,
          height: isPlaying
              ? math.max(4.0, (height * (0.6 + (index % 3) * 0.2)))
              : height,
          margin: const EdgeInsets.symmetric(horizontal: 1.2),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  Widget _buildAnimatedDot(int index) {
    return Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: AppTheme.primaryPink,
            shape: BoxShape.circle,
          ),
        )
        .animate(
          onPlay: (controller) {
            controller.repeat(reverse: true);
          },
        )
        .scaleXY(
          begin: 0.6,
          end: 1.3,
          duration: 500.ms,
          delay: (index * 160).ms,
        );
  }

  // 3. Bottom Input Bar with Plus/Close button + Pill Input + Audio/Send icon
  Widget _buildBottomInputArea(double bottomPadding) {
    final hasText = _inputController.text.trim().isNotEmpty;

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 6,
        bottom: math.max(bottomPadding, 12.0) + 6.0,
      ),
      child: Row(
        children: [
          // Circular Plus / Close Button
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _showAttachmentMenu = !_showAttachmentMenu;
              });
            },
            borderRadius: BorderRadius.circular(25),
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Center(
                child: _showAttachmentMenu
                    ? const Icon(
                        LucideIcons.x,
                        color: Color(0xFF64748B),
                        size: 20,
                      )
                    : const PlusCustomIcon(
                        size: 20,
                        color: Color(0xFF64748B),
                      ),
              ),
            ),
          ),

          const SizedBox(width: 10),

          // Pill Input Field Container
          Expanded(
            child: Container(
              constraints: const BoxConstraints(
                minHeight: 50,
                maxHeight: 120,
              ),
              padding: const EdgeInsets.only(left: 18, right: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inputController,
                      style: const TextStyle(
                        fontSize: 14.5,
                        color: Color(0xFF1E293B),
                        fontWeight: FontWeight.w500,
                      ),
                      textInputAction: TextInputAction.newline,
                      maxLines: null,
                      decoration: InputDecoration(
                        hintText: LocaleService.tr('chat_input_hint'),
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
                  const SizedBox(width: 4),

                  // Trailing Icon: Voice Waveform / Send Arrow / Stop Square
                  if (hasText || _isGenerating)
                    InkWell(
                      onTap: _isGenerating
                          ? _stopGenerating
                          : () => _handleSend(),
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: _isGenerating
                            ? null
                            : const BoxDecoration(
                                color: Color(0xFFE500AC),
                                shape: BoxShape.circle,
                              ),
                        child: Center(
                          child: _isGenerating
                              ? const StopCustomIcon(
                                  size: 26,
                                  color: Color(0xFFE500AC),
                                )
                              : const Icon(
                                  LucideIcons.arrowUp,
                                  color: Colors.white,
                                  size: 18,
                                ),
                        ),
                      ),
                    )
                  else
                    InkWell(
                      onTap: _startVoiceRecording,
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        child: const Icon(
                          LucideIcons.audioLines,
                          color: Color(0xFF64748B),
                          size: 21,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 4. Voice / STT Recording Bar
  Widget _buildVoiceRecordingBar(double bottomPadding) {
    final minStr = (_recordDurationSeconds ~/ 60).toString();
    final secStr = (_recordDurationSeconds % 60).toString().padLeft(2, '0');
    final timerDisplay = '$minStr:$secStr';

    return Container(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 6,
        bottom: math.max(bottomPadding, 12.0) + 6.0,
      ),
      child: Container(
        height: 54,
        padding: const EdgeInsets.only(left: 10, right: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(27),
          border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE500AC).withValues(alpha: 0.08),
              blurRadius: 18,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Circular Cancel (X) Button
            InkWell(
              onTap: _cancelVoiceRecording,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: Color(0xFFF1F5F9),
                  shape: BoxShape.circle,
                ),
                child: const Center(
                  child: Icon(
                    LucideIcons.x,
                    size: 16,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Live Studio Vocal Frequency Spectrum Visualizer
            Expanded(
              child: SizedBox(
                height: 32,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: List.generate(_recordingWaveforms.length, (index) {
                    final value = _recordingWaveforms[index];
                    final isVoiceActive = _voiceActivity > 0.05 && value > 0.10;
                    final height = isVoiceActive
                        ? (4.0 + value * 26.0)
                        : 4.0; // Flat 4px when silent
                    final barColor = isVoiceActive
                        ? const Color(0xFFE500AC)
                        : const Color(0xFFE2E8F0); // Neutral gray when quiet

                    return Container(
                      width: 2.8,
                      height: height,
                      margin: const EdgeInsets.symmetric(horizontal: 1.2),
                      decoration: BoxDecoration(
                        color: barColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    );
                  }),
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Duration Display
            Text(
              timerDisplay,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),

            const SizedBox(width: 8),

            // Pink Circular Send Button
            InkWell(
              onTap: _sendVoiceRecording,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFE500AC), Color(0xFFC70094)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE500AC).withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Icon(
                    LucideIcons.arrowUp,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Attachment Menu Popup (Camera, Photo Library, File)
  Widget _buildAttachmentPopup() {
    return Container(
      width: 210,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            spreadRadius: 0,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildAttachmentItem(
            customIcon: const CameraCustomIcon(
              size: 20,
              color: Color(0xFF1E293B),
            ),
            title: LocaleService.tr('chat_camera'),
            onTap: _openCamera,
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          _buildAttachmentItem(
            customIcon: const BarcodeCustomIcon(
              size: 18,
              color: Color(0xFF1E293B),
            ),
            title: LocaleService().isIndonesian ? 'Pindai Barcode' : 'Scan Barcode',
            onTap: _openBarcodeScanner,
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          _buildAttachmentItem(
            customIcon: const PhotoLibraryCustomIcon(
              size: 20,
              color: Color(0xFF1E293B),
            ),
            title: LocaleService.tr('chat_photo_library'),
            onTap: _openPhotoLibrary,
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          _buildAttachmentItem(
            customIcon: const FileCustomIcon(
              size: 20,
              color: Color(0xFF1E293B),
            ),
            title: LocaleService.tr('chat_document'),
            onTap: _openDocumentFile,
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentItem({
    IconData? icon,
    Widget? customIcon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              customIcon ??
                  (icon != null
                      ? Icon(icon, size: 20, color: const Color(0xFF1E293B))
                      : const SizedBox(width: 20, height: 20)),
              const SizedBox(width: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MusicLinkBuilder extends MarkdownElementBuilder {
  final Widget Function(String url, String title) playerBuilder;
  MusicLinkBuilder({required this.playerBuilder});

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final href = element.attributes['href'];
    if (href != null &&
        (href.endsWith('.mp3') ||
            href.contains('audiostream') ||
            href.contains('tempfile') ||
            href.contains('audio_url') ||
            href.contains('.mp3') ||
            href.contains('suno'))) {
      final title = element.textContent;
      return playerBuilder(href, title);
    }
    return null;
  }
}

class MusicPlayerPillWidget extends StatefulWidget {
  final String audioUrl;
  final String title;
  final ap.AudioPlayer player;
  final ValueNotifier<String?> activeUrlNotifier;
  final VoidCallback onStopOtherAudio;

  const MusicPlayerPillWidget({
    super.key,
    required this.audioUrl,
    required this.title,
    required this.player,
    required this.activeUrlNotifier,
    required this.onStopOtherAudio,
  });

  @override
  State<MusicPlayerPillWidget> createState() => _MusicPlayerPillWidgetState();
}

class _MusicPlayerPillWidgetState extends State<MusicPlayerPillWidget>
    with SingleTickerProviderStateMixin {
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  AnimationController? _waveAnimController;
  StreamSubscription? _stateSub;
  StreamSubscription? _posSub;
  StreamSubscription? _durSub;
  StreamSubscription? _compSub;

  AnimationController get _animController {
    _waveAnimController ??= AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    return _waveAnimController!;
  }

  @override
  void initState() {
    super.initState();
    _waveAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _checkIsPlaying();
    widget.activeUrlNotifier.addListener(_onActiveUrlChanged);
    _stateSub = widget.player.onPlayerStateChanged.listen((state) {
      if (mounted) {
        final isActive = widget.activeUrlNotifier.value == widget.audioUrl;
        _updatePlayingState(isActive && (state == ap.PlayerState.playing));
      }
    });
    _posSub = widget.player.onPositionChanged.listen((pos) {
      if (mounted && widget.activeUrlNotifier.value == widget.audioUrl) {
        setState(() => _position = pos);
      }
    });
    _durSub = widget.player.onDurationChanged.listen((dur) {
      if (mounted && widget.activeUrlNotifier.value == widget.audioUrl) {
        setState(() => _duration = dur);
      }
    });
    _compSub = widget.player.onPlayerComplete.listen((_) {
      if (mounted && widget.activeUrlNotifier.value == widget.audioUrl) {
        _updatePlayingState(false);
        setState(() => _position = Duration.zero);
      }
    });
  }

  void _onActiveUrlChanged() {
    if (mounted) {
      _checkIsPlaying();
    }
  }

  void _checkIsPlaying() {
    final isActive = widget.activeUrlNotifier.value == widget.audioUrl;
    _updatePlayingState(isActive && (widget.player.state == ap.PlayerState.playing));
  }

  void _updatePlayingState(bool playing) {
    if (_isPlaying == playing) return;
    setState(() => _isPlaying = playing);
    final ctrl = _animController;
    if (playing) {
      if (!ctrl.isAnimating) {
        ctrl.repeat(reverse: true);
      }
    } else {
      ctrl.animateTo(
        0.0,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    widget.activeUrlNotifier.removeListener(_onActiveUrlChanged);
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _compSub?.cancel();
    _waveAnimController?.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    HapticFeedback.lightImpact();
    final isActive = widget.activeUrlNotifier.value == widget.audioUrl;

    if (isActive && _isPlaying) {
      _updatePlayingState(false);
      await widget.player.pause();
    } else {
      widget.onStopOtherAudio();
      widget.activeUrlNotifier.value = widget.audioUrl;
      _updatePlayingState(true);
      try {
        await widget.player.stop();
        await widget.player.play(ap.UrlSource(widget.audioUrl));
        final isId = LocaleService().isIndonesian;
        InAppNotificationService.show(
          title: isId ? 'Memutar Musik AI' : 'Playing AI Music',
          message: isId
              ? 'Memutar audio musik karya Agentra Symphony'
              : 'Playing audio track by Agentra Symphony',
          type: NotificationType.success,
        );
      } catch (e) {
        debugPrint('Error playing music: $e');
        if (mounted) {
          _updatePlayingState(false);
        }
      }
    }
  }

  bool _isDownloading = false;

  Future<void> _downloadMusic() async {
    if (_isDownloading) return;
    HapticFeedback.lightImpact();
    setState(() => _isDownloading = true);

    final isId = LocaleService().isIndonesian;
    InAppNotificationService.show(
      title: isId ? 'Mengunduh Musik' : 'Downloading Music',
      message: isId
          ? 'Sedang mengunduh file audio musik...'
          : 'Downloading audio file...',
      type: NotificationType.message,
    );

    try {
      final response = await http.get(Uri.parse(widget.audioUrl));
      if (response.statusCode == 200) {
        final bytes = response.bodyBytes;

        Directory? dir;
        if (Platform.isAndroid) {
          dir = Directory('/storage/emulated/0/Download');
          if (!await dir.exists()) {
            dir = await getExternalStorageDirectory();
          }
        } else {
          dir = await getApplicationDocumentsDirectory();
        }

        if (dir == null || !await dir.exists()) {
          dir = await getApplicationDocumentsDirectory();
        }

        final cleanTitle = widget.title
            .replaceAll(RegExp(r'[^\w\s\-]'), '')
            .trim()
            .replaceAll(RegExp(r'\s+'), '_');
        final fileName = cleanTitle.isNotEmpty
            ? '${cleanTitle}_${DateTime.now().millisecondsSinceEpoch}.mp3'
            : 'Agentra_Music_${DateTime.now().millisecondsSinceEpoch}.mp3';

        final file = File('${dir.path}/$fileName');
        await file.writeAsBytes(bytes);

        if (mounted) {
          InAppNotificationService.show(
            title: isId ? 'Musik Tersimpan!' : 'Music Saved!',
            message: '${isId ? "Tersimpan di" : "Saved to"}: ${dir.path}/$fileName',
            type: NotificationType.success,
          );
        }
      } else {
        throw Exception('Status code: ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Error downloading audio: $e');
      if (mounted) {
        InAppNotificationService.show(
          title: 'Gagal Mengunduh',
          message: 'Gagal mengunduh audio musik.',
          type: NotificationType.alert,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m.$s';
  }

  @override
  Widget build(BuildContext context) {
    final displayTime = _isPlaying && _position > Duration.zero
        ? _formatDuration(_position)
        : (_duration > Duration.zero ? _formatDuration(_duration) : '00.00');

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE500AC), Color(0xFFC70094)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFE500AC).withValues(alpha: 0.32),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Play / Pause & Waveform & Time clickable area
                InkWell(
                  onTap: _togglePlay,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(26),
                    bottomLeft: Radius.circular(26),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Smooth Animated Play / Pause Icon Button
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 240),
                            switchInCurve: Curves.easeOutBack,
                            switchOutCurve: Curves.easeInQuad,
                            transitionBuilder: (child, animation) {
                              return ScaleTransition(
                                scale: animation,
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              );
                            },
                            child: Icon(
                              _isPlaying ? LucideIcons.pause : LucideIcons.play,
                              key: ValueKey<bool>(_isPlaying),
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Smooth Continuous Waveform Visualizer (28 bars, longer length)
                        _buildWaveformBars(),

                        const SizedBox(width: 10),

                        // Duration Timer
                        Text(
                          displayTime,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Subtle Vertical Divider
                Container(
                  width: 1,
                  height: 18,
                  color: Colors.white.withValues(alpha: 0.3),
                ),

                // Download Button
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: _downloadMusic,
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(26),
                      bottomRight: Radius.circular(26),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 10, right: 14, top: 10, bottom: 10),
                      child: _isDownloading
                          ? const SizedBox(
                              width: 17,
                              height: 17,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              LucideIcons.arrowDownToLine,
                              color: Colors.white,
                              size: 17,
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

  Widget _buildWaveformBars() {
    const baseHeights = [
      6.0, 10.0, 15.0, 20.0, 13.0, 17.0, 22.0, 14.0,
      19.0, 16.0, 24.0, 25.0, 19.0, 14.0, 18.0, 23.0,
      17.0, 12.0, 14.0, 19.0, 22.0, 16.0, 13.0, 9.0,
      7.0, 5.0, 4.0, 3.0,
    ];

    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        final anim = _animController.value;
        return Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: List.generate(baseHeights.length, (index) {
            final baseH = baseHeights[index];
            final phase = index * 0.30;
            final sineVal = math.sin((anim * math.pi * 2) + phase);
            final waveFactor = (sineVal + 1.0) / 2.0; // 0.0 .. 1.0
            
            // Smoothly interpolate height between relaxed base and animated peak
            final currentHeight = anim == 0.0
                ? baseH
                : (baseH * 0.45 + baseH * waveFactor * 0.75);

            return Container(
              width: 2.3,
              height: currentHeight.clamp(3.0, 26.0),
              margin: const EdgeInsets.symmetric(horizontal: 1.1),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Fullscreen image viewer - uses photo_view for gallery-accurate zoom/pan.
/// Uses SystemChrome directly for reliable status bar / nav bar icon colors.
class _FullscreenImagePage extends StatefulWidget {
  final String imageUrl;
  final String title;

  const _FullscreenImagePage({required this.imageUrl, required this.title});

  @override
  State<_FullscreenImagePage> createState() => _FullscreenImagePageState();
}

class _FullscreenImagePageState extends State<_FullscreenImagePage> {
  @override
  void initState() {
    super.initState();
    // Force white icons on status bar and nav bar (black background)
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,   // Android: white icons
      statusBarBrightness: Brightness.dark,         // iOS: white icons
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: Colors.transparent,
    ));
  }

  @override
  void dispose() {
    // Restore dark icons for the rest of the app
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isNetwork = widget.imageUrl.startsWith('http');
    final ImageProvider provider = isNetwork
        ? NetworkImage(widget.imageUrl)
        : FileImage(File(widget.imageUrl)) as ImageProvider;

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.55),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
        ),
        title: Text(
          widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
          IconButton(
            icon: const CopyCustomIcon(color: Colors.white, size: 20),
            tooltip: 'Salin Tautan',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: widget.imageUrl));
              InAppNotificationService.show(
                title: 'Tautan Disalin',
                message: 'URL gambar berhasil disalin.',
                type: NotificationType.success,
              );
            },
          ),
        ],
      ),
      body: PhotoView(
        imageProvider: provider,
        initialScale: PhotoViewComputedScale.contained,
        minScale: PhotoViewComputedScale.contained,
        maxScale: PhotoViewComputedScale.covered * 6.0,
        scaleStateCycle: (state) => state == PhotoViewScaleState.initial
            ? PhotoViewScaleState.covering
            : PhotoViewScaleState.initial,
        backgroundDecoration: const BoxDecoration(color: Colors.black),
        loadingBuilder: (context, event) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(color: Color(0xFFE500AC)),
              const SizedBox(height: 16),
              if (event != null && event.expectedTotalBytes != null)
                Text(
                  '${(event.cumulativeBytesLoaded / event.expectedTotalBytes! * 100).toInt()}%',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
            ],
          ),
        ),
        errorBuilder: (context, error, stackTrace) => const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.broken_image_outlined, color: Colors.white54, size: 48),
              SizedBox(height: 12),
              Text('Gagal memuat gambar',
                  style: TextStyle(color: Colors.white54)),
            ],
          ),
        ),
      ),
    );
  }
}

