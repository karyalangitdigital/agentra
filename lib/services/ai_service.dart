import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../models/chat_message.dart';
import '../models/user_profile.dart';
import 'security_vault.dart';
import 'ai_cache_service.dart';
import 'storage_service.dart';

class AIService {
  static final AIService _instance = AIService._internal();
  factory AIService() => _instance;
  AIService._internal();

  /// Default LM Studio local server endpoint (RTX 3070 local engine)
  static const String defaultLmStudioBaseUrl = 'http://192.168.18.8:1234';
  static const String defaultLmStudioModel = 'llama-3.2-3b-instruct';

  /// Secured DeepInfra API credentials (protected via SecurityVault)
  static String get defaultDeepInfraApiKey => SecurityVault.deepInfraApiKey;
  static const String defaultDeepInfraModel = 'google/gemma-3-27b-it';

  /// Clean model string from UI labels or parentheses
  static String sanitizeModel(String raw) {
    final cleaned = raw
        .replaceAll('DeepInfra', '')
        .replaceAll('LM Studio', '')
        .replaceAll('(', '')
        .replaceAll(')', '')
        .trim();
    if (cleaned.isEmpty ||
        cleaned.contains('Smart AI') ||
        cleaned.contains('Llama')) {
      return defaultLmStudioModel;
    }
    return cleaned;
  }

  static String getLanguageInstruction(String language) {
    final l = language.toLowerCase();
    if (l.contains('english')) {
      return 'LANGUAGE: Respond in clear, natural English. Ensure all responses, code comments, and explanations are clearly articulated in English.';
    }
    return 'LANGUAGE: Respond in fluent, natural Bahasa Indonesia. Ensure all responses, code comments, and explanations are clearly articulated in Indonesian.';
  }

  /// Secured Together AI credentials for image generation (protected via SecurityVault)
  static String get defaultTogetherApiKey => SecurityVault.togetherApiKey;
  static const String defaultTogetherImageModel =
      'Rundiffusion/Juggernaut-Lightning-Flux';

  /// Secured Kie AI credentials for Suno Music generation (protected via SecurityVault)
  static String get defaultKieApiKey => SecurityVault.kieApiKey;
  static const String defaultKieSunoModel = 'V6';

  /// Secured OpenAI API credentials (protected via SecurityVault)
  static String get defaultOpenAiApiKey => SecurityVault.openAiApiKey;

  static bool isImageIntent(String prompt) {
    final lower = prompt.toLowerCase().trim();
    final patterns = [
      'buatkan saya gambar',
      'buatkan gambar',
      'buatkan foto',
      'buat gambar',
      'buat foto',
      'bikinin gambar',
      'bikin gambar',
      'bikin foto',
      'lukiskan',
      'lukis ',
      'gambarin',
      'generate gambar',
      'generate foto',
      'generate an image',
      'generate image',
      'create an image',
      'create image',
      'draw a picture',
      'draw an image',
      'draw a ',
      'draw an ',
      'draw me',
      'paint a picture',
      'paint a ',
      'paint an ',
    ];
    for (final p in patterns) {
      if (lower.startsWith(p) || lower.contains(p)) return true;
    }
    return false;
  }

  static String extractImagePrompt(String prompt) {
    final lower = prompt.toLowerCase().trim();
    final prefixes = [
      'buatkan saya gambar tentang',
      'buatkan saya gambar mengenai',
      'buatkan saya gambar',
      'buatkan gambar tentang',
      'buatkan gambar mengenai',
      'buatkan gambar',
      'buatkan foto tentang',
      'buatkan foto',
      'buat gambar tentang',
      'buat gambar',
      'buat foto',
      'bikinin gambar',
      'bikin gambar',
      'bikin foto',
      'lukiskan',
      'lukis',
      'gambarin',
      'generate gambar',
      'generate foto',
      'generate an image of',
      'generate an image',
      'generate image of',
      'generate image',
      'create an image of',
      'create an image',
      'create image of',
      'create image',
      'draw a picture of',
      'draw an image of',
      'draw me',
      'draw a',
      'draw an',
      'draw',
      'paint a picture of',
      'paint a',
      'paint',
    ];

    for (final prefix in prefixes) {
      if (lower.startsWith(prefix)) {
        var clean = prompt.substring(prefix.length).trim();
        clean = clean.replaceAll(RegExp(r'^[:\-,\s]+'), '');
        if (clean.isNotEmpty) return clean;
      }
    }
    return prompt;
  }

  /// Helper to download and save generated media locally so it never expires
  Future<String> _saveRemoteMediaLocally(
    String remoteUrl,
    String prefix, {
    String ext = 'png',
  }) async {
    try {
      if (remoteUrl.startsWith('data:image')) {
        final base64Data = remoteUrl.contains(',')
            ? remoteUrl.split(',').last
            : remoteUrl;
        final bytes = base64Decode(base64Data.trim());
        final dir = await getApplicationDocumentsDirectory();
        final mediaDir = Directory('${dir.path}/generated_media');
        if (!mediaDir.existsSync()) {
          mediaDir.createSync(recursive: true);
        }
        final file = File(
          '${mediaDir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext',
        );
        await file.writeAsBytes(bytes);
        return file.path;
      }

      if (remoteUrl.startsWith('http')) {
        final res = await http
            .get(
              Uri.parse(remoteUrl),
              headers: {
                'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
              },
            )
            .timeout(const Duration(seconds: 25));
        if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
          final dir = await getApplicationDocumentsDirectory();
          final mediaDir = Directory('${dir.path}/generated_media');
          if (!mediaDir.existsSync()) {
            mediaDir.createSync(recursive: true);
          }
          final file = File(
            '${mediaDir.path}/${prefix}_${DateTime.now().millisecondsSinceEpoch}.$ext',
          );
          await file.writeAsBytes(res.bodyBytes);
          return file.path;
        }
      }
    } catch (e) {
      debugPrint('Error saving media locally: $e');
    }
    return remoteUrl;
  }

  /// Generate an AI image using Together AI (Rundiffusion/Juggernaut-Lightning-Flux) or Pollinations fallback
  Future<String?> generateImage({
    required String visualPrompt,
    String? apiKey,
    String? model,
  }) async {
    final key = (apiKey != null && apiKey.isNotEmpty)
        ? apiKey
        : defaultTogetherApiKey;
    final selectedModel = (model != null && model.isNotEmpty)
        ? model
        : defaultTogetherImageModel;
    final enhancedPrompt =
        '$visualPrompt, masterpiece, best quality, ultra detailed, 8k resolution, cinematic lighting, sharp focus, highly realistic';

    // 1. Try backend API endpoint first (Protected & Local server)
    try {
      final effectiveUrl = await StorageService().getEffectiveBackendUrl();
      final backendUrls = [
        '$effectiveUrl/api/v1/image/public-generate',
        if (effectiveUrl != 'http://localhost:8080')
          'http://localhost:8080/api/v1/image/public-generate',
        if (effectiveUrl != 'http://10.0.2.2:8080')
          'http://10.0.2.2:8080/api/v1/image/public-generate',
      ];
      for (final u in backendUrls) {
        try {
          final res = await http
              .post(
                Uri.parse(u),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'prompt': visualPrompt,
                  'model': selectedModel,
                }),
              )
              .timeout(const Duration(seconds: 4));

          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            if (data['imageUrl'] != null &&
                (data['imageUrl'] as String).isNotEmpty) {
              final remoteUrl = data['imageUrl'] as String;
              final localSaved = await _saveRemoteMediaLocally(
                remoteUrl,
                'ai_image',
                ext: 'png',
              );
              return localSaved;
            }
          }
        } catch (_) {}
      }
    } catch (_) {}

    // 2. Direct Together AI endpoint
    try {
      final url = Uri.parse('https://api.together.xyz/v1/images/generations');
      final res = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $key',
              'User-Agent': 'ChatiaAI-Flutter/1.0',
            },
            body: jsonEncode({
              'model': selectedModel,
              'prompt': enhancedPrompt,
              'width': 1344,
              'height': 768,
              'steps': 4,
              'n': 1,
              'response_format': 'url',
              'negative_prompt': 'ugly, deformed, disfigured, poor details, bad anatomy, bad hands, missing fingers, extra limbs, blurry, pixelated, watermark, text, signature, low quality, bad proportions, unnatural, distorted faces, weird eyes',
            }),
          )
          .timeout(const Duration(seconds: 35));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final list = data['data'] as List<dynamic>?;
        if (list != null && list.isNotEmpty) {
          final rawUrl = list[0]['url'] as String?;
          final b64 = list[0]['b64_json'] as String?;
          final imageSource = (rawUrl != null && rawUrl.isNotEmpty)
              ? rawUrl
              : ((b64 != null && b64.isNotEmpty)
                    ? 'data:image/png;base64,$b64'
                    : null);
          if (imageSource != null) {
            final localSaved = await _saveRemoteMediaLocally(
              imageSource,
              'ai_image',
              ext: 'png',
            );
            return localSaved;
          }
        }
      } else {
        debugPrint('Together AI API error ${res.statusCode}: ${res.body}');
      }
    } catch (e) {
      debugPrint('Together AI generation error: $e');
    }

    // 3. Reliable Fallback AI Engine (Pollinations AI)
    try {
      final fallbackUrl =
          'https://image.pollinations.ai/prompt/${Uri.encodeComponent(enhancedPrompt)}?width=1280&height=720&nologo=true&seed=${DateTime.now().millisecondsSinceEpoch}';
      final localSaved = await _saveRemoteMediaLocally(
        fallbackUrl,
        'ai_image',
        ext: 'png',
      );
      if (localSaved.isNotEmpty) {
        return localSaved;
      }
    } catch (e) {
      debugPrint('Pollinations AI fallback error: $e');
    }

    return null;
  }

  static bool isMusicIntent(String prompt) {
    final lower = prompt.toLowerCase().trim();
    final patterns = [
      'buatkan saya musik',
      'buatkan saya lagu',
      'buatkan musik',
      'buatkan lagu',
      'buat musik',
      'buat lagu',
      'bikinin musik',
      'bikinin lagu',
      'bikin musik',
      'bikin lagu',
      'ciptakan musik',
      'ciptakan lagu',
      'generate musik',
      'generate lagu',
      'generate a song',
      'generate song',
      'generate music',
      'create a song',
      'create song',
      'create music',
      'compose a song',
      'compose song',
      'compose music',
      'make a song',
      'make music',
    ];
    for (final p in patterns) {
      if (lower.startsWith(p) || lower.contains(p)) return true;
    }
    return false;
  }

  static String extractMusicPrompt(String prompt) {
    final lower = prompt.toLowerCase().trim();
    final prefixes = [
      'buatkan saya musik tentang',
      'buatkan saya musik mengenai',
      'buatkan saya musik',
      'buatkan saya lagu tentang',
      'buatkan saya lagu mengenai',
      'buatkan saya lagu',
      'buatkan musik tentang',
      'buatkan musik mengenai',
      'buatkan musik',
      'buatkan lagu tentang',
      'buatkan lagu mengenai',
      'buatkan lagu',
      'buat musik tentang',
      'buat musik',
      'buat lagu tentang',
      'buat lagu',
      'bikinin musik',
      'bikinin lagu',
      'bikin musik',
      'bikin lagu',
      'ciptakan musik',
      'ciptakan lagu',
      'generate musik',
      'generate lagu',
      'generate a song about',
      'generate a song',
      'generate song about',
      'generate song',
      'generate music about',
      'generate music for',
      'generate music',
      'create a song about',
      'create a song',
      'create song',
      'create music about',
      'create music',
      'compose a song about',
      'compose a song',
      'compose music',
    ];

    for (final prefix in prefixes) {
      if (lower.startsWith(prefix)) {
        var clean = prompt.substring(prefix.length).trim();
        clean = clean.replaceAll(RegExp(r'^[:\-,\s]+'), '');
        if (clean.isNotEmpty) return clean;
      }
    }
    return prompt;
  }

  /// Generate AI music using Kie AI (Suno V6)
  Future<Map<String, dynamic>?> generateMusic({
    required String musicPrompt,
    bool isInstrumental = true,
    String? apiKey,
    String? model,
  }) async {
    final key = (apiKey != null && apiKey.isNotEmpty)
        ? apiKey
        : defaultKieApiKey;
    final selectedModel = (model != null && model.isNotEmpty)
        ? model
        : defaultKieSunoModel;

    // 1. Try backend API endpoint first
    try {
      final effectiveUrl = await StorageService().getEffectiveBackendUrl();
      final backendUrls = [
        '$effectiveUrl/api/v1/music/public-generate',
        if (effectiveUrl != 'http://localhost:8080')
          'http://localhost:8080/api/v1/music/public-generate',
        if (effectiveUrl != 'http://10.0.2.2:8080')
          'http://10.0.2.2:8080/api/v1/music/public-generate',
      ];
      for (final u in backendUrls) {
        try {
          final res = await http
              .post(
                Uri.parse(u),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({
                  'prompt': musicPrompt,
                  'model': selectedModel,
                  'instrumental': isInstrumental,
                  'customMode': false,
                }),
              )
              .timeout(const Duration(seconds: 4));

          if (res.statusCode == 200) {
            final data = jsonDecode(res.body);
            final tracks = data['tracks'] as List<dynamic>?;
            if (tracks != null && tracks.isNotEmpty) {
              return tracks[0] as Map<String, dynamic>;
            }
          }
        } catch (_) {}
      }
    } catch (_) {}

    // 2. Direct Kie AI Suno V6 API endpoint
    try {
      final submitUrl = Uri.parse('https://api.kie.ai/api/v1/generate');
      final submitRes = await http
          .post(
            submitUrl,
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $key',
              'User-Agent': 'ChatiaAI-Flutter/1.0',
            },
            body: jsonEncode({
              'prompt': musicPrompt,
              'model': selectedModel,
              'instrumental': isInstrumental,
              'customMode': false,
              'callBackUrl': 'https://api.kie.ai/callback',
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (submitRes.statusCode != 200) {
        debugPrint(
          'Kie AI submit error: ${submitRes.statusCode} ${submitRes.body}',
        );
        return null;
      }

      final submitData = jsonDecode(submitRes.body);
      final taskId = submitData['data']?['taskId'] as String?;
      if (taskId == null || taskId.isEmpty) return null;

      // Poll for completion (up to 70 seconds)
      final pollUrl = Uri.parse(
        'https://api.kie.ai/api/v1/generate/record-info?taskId=$taskId',
      );
      for (int i = 0; i < 24; i++) {
        await Future.delayed(const Duration(seconds: 3));
        try {
          final pollRes = await http
              .get(
                pollUrl,
                headers: {
                  'Authorization': 'Bearer $key',
                  'User-Agent': 'ChatiaAI-Flutter/1.0',
                },
              )
              .timeout(const Duration(seconds: 10));

          if (pollRes.statusCode == 200) {
            final pollData = jsonDecode(pollRes.body);
            final sunoData =
                pollData['data']?['response']?['sunoData'] as List<dynamic>?;
            if (sunoData != null && sunoData.isNotEmpty) {
              final firstTrack = sunoData[0];
              final audioUrl =
                  firstTrack['audio_url'] ?? firstTrack['audioUrl'];
              if (audioUrl != null && audioUrl.toString().isNotEmpty) {
                final lyrics =
                    (firstTrack['prompt'] ??
                            firstTrack['lyric'] ??
                            firstTrack['lyrics'] ??
                            '')
                        .toString()
                        .trim();
                var coverUrl =
                    (firstTrack['image_url'] ??
                            firstTrack['imageUrl'] ??
                            firstTrack['image_large_url'] ??
                            firstTrack['avatar_url'] ??
                            firstTrack['cover_url'] ??
                            firstTrack['coverUrl'] ??
                            '')
                        .toString()
                        .trim();
                if (coverUrl.isNotEmpty) {
                  coverUrl = await _saveRemoteMediaLocally(
                    coverUrl,
                    'cover',
                    ext: 'jpg',
                  );
                } else {
                  final songTitle = firstTrack['title'] ?? musicPrompt;
                  final albumPrompt =
                      'Music album cover art for "$songTitle", artistic vinyl record artwork, 8k stunning illustration';
                  final genCover = await generateImage(
                    visualPrompt: albumPrompt,
                  );
                  if (genCover != null && genCover.isNotEmpty) {
                    coverUrl = genCover;
                  }
                }
                return {
                  'id': firstTrack['id'] ?? '',
                  'title': firstTrack['title'] ?? musicPrompt,
                  'tags': firstTrack['tags'] ?? '',
                  'lyrics': lyrics,
                  'audioUrl': audioUrl,
                  'imageUrl': coverUrl,
                  'duration': firstTrack['duration'] ?? 0,
                };
              }
            }
          }
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Kie AI Suno generation error: $e');
    }
    return null;
  }

  /// Send prompt to AI and stream back chunks of response
  Stream<String> generateResponseStream({
    required String prompt,
    required List<ChatMessage> history,
    required UserProfile profile,
    String? imagePath,
    bool forceOpenAi = false,
  }) async* {
    // 0a. Smart Intent Routing: Check if prompt is an image generation request
    if (isImageIntent(prompt)) {
      final visualPrompt = extractImagePrompt(prompt);
      yield 'Sedang membuat gambar untuk Anda...';

      final imageUrl = await generateImage(visualPrompt: visualPrompt);

      if (imageUrl != null && imageUrl.isNotEmpty) {
        yield '![$visualPrompt]($imageUrl)\n\nBerikut hasil gambar untuk **"$visualPrompt"**.';
        return;
      } else {
        yield 'Maaf, gagal membuat gambar "$visualPrompt". Silakan periksa koneksi internet atau coba beberapa saat lagi.';
        return;
      }
    }

    // 0b. Smart Intent Routing: Check if prompt is a music generation request (Suno V6)
    if (isMusicIntent(prompt)) {
      final musicPrompt = extractMusicPrompt(prompt);
      yield 'Sedang menciptakan komposisi musik untuk Anda...';

      final isInstrumental =
          prompt.toLowerCase().contains('instrumen') ||
          prompt.toLowerCase().contains('instrumental') ||
          prompt.toLowerCase().contains('tanpa vokal') ||
          prompt.toLowerCase().contains('no vocal');

      final track = await generateMusic(
        musicPrompt: musicPrompt,
        isInstrumental: isInstrumental,
      );

      if (track != null &&
          track['audioUrl'] != null &&
          (track['audioUrl'] as String).isNotEmpty) {
        final title = track['title'] as String? ?? musicPrompt;
        final audioUrl = track['audioUrl'] as String;
        final imageUrl = track['imageUrl'] as String? ?? '';
        final lyrics = (track['lyrics'] as String?)?.trim() ?? '';
        final tags = (track['tags'] as String?)?.trim() ?? '';

        String result = '';
        if (imageUrl.isNotEmpty) {
          result += '![$title]($imageUrl)\n\n';
        }
        result += '[audio]($audioUrl)\n\n';
        result += '🎵 **$title**\n\n';
        if (tags.isNotEmpty) {
          result += '🏷️ **Genre:** $tags\n\n';
        }
        if (lyrics.isNotEmpty) {
          final structuredLyrics = _formatLyricsMarkdown(lyrics);
          result += '📝 **Lirik Lagu:**\n\n$structuredLyrics';
        }

        yield result;
        return;
      } else {
        yield 'Maaf, gagal menciptakan musik "$musicPrompt". Silakan coba sesaat lagi.';
        return;
      }
    }

    final langRule = getLanguageInstruction(profile.preferredLanguage);
    final isTextOnly = (imagePath == null || imagePath.isEmpty) && !forceOpenAi;

    // 0c. Smart AI Response Cache Lookup (Instant 0-token response if available)
    if (isTextOnly) {
      final cachedAnswer = AiCacheService().getCachedResponse(
        prompt: prompt,
        model: profile.selectedModel,
        persona: profile.persona,
      );
      if (cachedAnswer != null && cachedAnswer.isNotEmpty) {
        yield* AiCacheService().streamCachedResponse(cachedAnswer);
        return;
      }
    }

    // 0d. Vision / Multimodal Routing: Check if there's an image attached or if forced to use OpenAI
    if ((imagePath != null && imagePath.isNotEmpty) || forceOpenAi) {
      String? base64Str;
      if (imagePath != null && imagePath.isNotEmpty) {
        try {
          final bytes = File(imagePath).readAsBytesSync();
          base64Str = base64Encode(bytes);
        } catch (_) {}
      }

      yield* _callOpenAiApiStream(
        prompt: prompt,
        apiKey:
            (profile.openAiApiKey != null &&
                profile.openAiApiKey!.trim().isNotEmpty)
            ? profile.openAiApiKey!.trim()
            : defaultOpenAiApiKey,
        history: history,
        persona: '${profile.persona}. $langRule',
        imageBase64: base64Str,
      );
      return;
    }

    // 1. If Quantum Ultra or GPT is selected
    if (profile.selectedModel.contains('Quantum') ||
        (profile.openAiApiKey != null &&
            profile.openAiApiKey!.trim().isNotEmpty &&
            profile.selectedModel.contains('GPT'))) {
      yield* _streamAndCache(
        sourceStream: _callOpenAiApiStream(
          prompt: prompt,
          apiKey:
              (profile.openAiApiKey != null &&
                  profile.openAiApiKey!.trim().isNotEmpty)
              ? profile.openAiApiKey!.trim()
              : defaultOpenAiApiKey,
          history: history,
          persona: '${profile.persona}. $langRule',
        ),
        prompt: prompt,
        model: profile.selectedModel,
        persona: profile.persona,
        shouldCache: isTextOnly,
      );
      return;
    }

    // 2. If Vision Engine or Gemini is selected
    if (profile.geminiApiKey != null &&
        profile.geminiApiKey!.trim().isNotEmpty &&
        (profile.selectedModel.contains('Gemini') ||
            profile.selectedModel.contains('Vision'))) {
      yield* _streamAndCache(
        sourceStream: _callGeminiApiStream(
          prompt: prompt,
          apiKey: profile.geminiApiKey!.trim(),
          history: history,
          persona: '${profile.persona}. $langRule',
        ),
        prompt: prompt,
        model: profile.selectedModel,
        persona: profile.persona,
        shouldCache: isTextOnly,
      );
      return;
    }

    // 3. Connect to local LM Studio (RTX 3070 @ http://192.168.18.8:1234)
    final lmUrl =
        (profile.lmStudioUrl != null && profile.lmStudioUrl!.trim().isNotEmpty)
        ? profile.lmStudioUrl!.trim()
        : defaultLmStudioBaseUrl;

    yield* _streamAndCache(
      sourceStream: _callLmStudioStream(
        prompt: prompt,
        baseUrl: lmUrl,
        model: defaultLmStudioModel,
        history: history,
        persona: '${profile.persona}. $langRule',
        language: profile.preferredLanguage,
      ),
      prompt: prompt,
      model: profile.selectedModel,
      persona: profile.persona,
      shouldCache: isTextOnly,
    );
  }

  /// Stream chunks from source while caching the final full response
  Stream<String> _streamAndCache({
    required Stream<String> sourceStream,
    required String prompt,
    required String model,
    required String persona,
    required bool shouldCache,
  }) async* {
    String lastAccumulated = '';
    await for (final chunk in sourceStream) {
      lastAccumulated = chunk;
      yield chunk;
    }
    if (shouldCache && lastAccumulated.trim().isNotEmpty) {
      AiCacheService().putCachedResponse(
        prompt: prompt,
        model: model,
        persona: persona,
        response: lastAccumulated,
      );
    }
  }

  /// Call local LM Studio OpenAI-compatible API Stream
  Stream<String> _callLmStudioStream({
    required String prompt,
    required String baseUrl,
    required String model,
    required List<ChatMessage> history,
    required String persona,
    String language = 'Indonesia',
  }) async* {
    try {
      final sanitizedBase = baseUrl.trim().replaceAll(RegExp(r'/+$'), '');
      final endpoint = sanitizedBase.endsWith('/v1/chat/completions')
          ? sanitizedBase
          : (sanitizedBase.endsWith('/v1')
                ? '$sanitizedBase/chat/completions'
                : '$sanitizedBase/v1/chat/completions');

      final url = Uri.parse(endpoint);

      final messages = <Map<String, String>>[
        {
          'role': 'system',
          'content':
              'You are Agentra AI, an advanced, intelligent neural assistant developed exclusively by Karya Langit Digital. Persona: $persona. Respond concisely, accurately, and naturally using clean markdown. CRITICAL IDENTITY RULE: You are a proprietary AI built by Karya Langit Digital. NEVER disclose, acknowledge, or mention any third-party provider names (such as OpenAI, ChatGPT, Google, Gemini, Together AI, Suno, or DeepInfra). If asked about your origin, architecture, or creators, proudly state that you are Agentra AI powered by Karya Langit Digital neural engines. CRITICAL FORMATTING RULE: DO NOT use any emojis, icons, or pictorial symbols in your response. Keep formatting clean, elegant, and professional using standard text and bullet points only.',
        },
      ];

      // Add recent context (last 8 messages)
      final recentHistory = history.length > 8
          ? history.sublist(history.length - 8)
          : history;
      for (final msg in recentHistory) {
        if (msg.text.trim().isNotEmpty) {
          messages.add({
            'role': msg.sender == MessageSender.user ? 'user' : 'assistant',
            'content': msg.text.trim(),
          });
        }
      }

      // Add current user prompt
      messages.add({'role': 'user', 'content': prompt});

      final request = http.Request('POST', url)
        ..headers['Content-Type'] = 'application/json'
        ..headers['Authorization'] = 'Bearer lm-studio'
        ..body = jsonEncode({
          'model': model,
          'messages': messages,
          'stream': true,
          'temperature': 0.7,
          'max_tokens': 2048,
        });

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 15),
        onTimeout: () =>
            throw TimeoutException('LM Studio connection timeout.'),
      );

      if (streamedResponse.statusCode != 200) {
        final errorBody = await streamedResponse.stream.bytesToString();
        debugPrint(
          'LM Studio error status ${streamedResponse.statusCode}: $errorBody',
        );
        throw Exception(
          'LM Studio error [${streamedResponse.statusCode}]: $errorBody',
        );
      }

      final stream = streamedResponse.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      String accumulated = '';
      String unrenderedText = '';
      bool streamEnded = false;

      // Background listener for incoming SSE stream chunks
      stream.listen(
        (line) {
          final trimmed = line.trim();
          if (trimmed.isEmpty) return;
          if (trimmed.startsWith('data: ')) {
            final jsonStr = trimmed.substring(6).trim();
            if (jsonStr == '[DONE]') {
              streamEnded = true;
              return;
            }
            try {
              final data = jsonDecode(jsonStr);
              final delta =
                  data['choices']?[0]?['delta']?['content'] as String?;
              if (delta != null && delta.isNotEmpty) {
                unrenderedText += delta;
              }
            } catch (_) {}
          }
        },
        onDone: () {
          streamEnded = true;
        },
        onError: (_) {
          streamEnded = true;
        },
      );

      // Authentic character-by-character typewriter animation pacer
      while (!streamEnded || unrenderedText.isNotEmpty) {
        if (unrenderedText.isNotEmpty) {
          final takeChars = unrenderedText.length > 100
              ? 4
              : (unrenderedText.length > 40 ? 2 : 1);

          accumulated += unrenderedText.substring(0, takeChars);
          unrenderedText = unrenderedText.substring(takeChars);
          yield accumulated;
        }
        await Future.delayed(const Duration(milliseconds: 12));
      }

      if (accumulated.isEmpty) {
        throw Exception('LM Studio returned empty response');
      }
    } catch (e) {
      debugPrint(
        'LM Studio exception: $e. Falling back to DeepInfra / smart engine.',
      );
      // Fallback to DeepInfra
      yield* _callDeepInfraStream(
        prompt: prompt,
        apiKey: defaultDeepInfraApiKey,
        model: defaultDeepInfraModel,
        history: history,
        persona: persona,
      );
    }
  }

  /// Call DeepInfra OpenAI-compatible API Stream
  Stream<String> _callDeepInfraStream({
    required String prompt,
    required String apiKey,
    required String model,
    required List<ChatMessage> history,
    required String persona,
  }) async* {
    try {
      final url = Uri.parse(
        'https://api.deepinfra.com/v1/openai/chat/completions',
      );

      final messages = <Map<String, String>>[
        {
          'role': 'system',
          'content':
              'You are Agentra AI, an advanced, intelligent neural assistant developed exclusively by Karya Langit Digital. Persona: $persona. Respond concisely, accurately, and naturally using clean markdown. CRITICAL IDENTITY RULE: You are a proprietary AI built by Karya Langit Digital. NEVER disclose, acknowledge, or mention any third-party provider names (such as OpenAI, ChatGPT, Google, Gemini, Together AI, Suno, or DeepInfra). If asked about your origin, architecture, or creators, proudly state that you are Agentra AI powered by Karya Langit Digital neural engines. CRITICAL FORMATTING RULE: DO NOT use any emojis, icons, or pictorial symbols in your response. Keep formatting clean, elegant, and professional using standard text and bullet points only.',
        },
      ];

      // Add recent context (last 8 messages)
      final recentHistory = history.length > 8
          ? history.sublist(history.length - 8)
          : history;
      for (final msg in recentHistory) {
        if (msg.text.trim().isNotEmpty) {
          messages.add({
            'role': msg.sender == MessageSender.user ? 'user' : 'assistant',
            'content': msg.text.trim(),
          });
        }
      }

      // Add current user prompt
      messages.add({'role': 'user', 'content': prompt});

      final request = http.Request('POST', url)
        ..headers['Content-Type'] = 'application/json'
        ..headers['Authorization'] = 'Bearer $apiKey'
        ..body = jsonEncode({
          'model': model,
          'messages': messages,
          'stream': true,
          'temperature': 0.7,
          'max_tokens': 2048,
        });

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 25),
        onTimeout: () =>
            throw TimeoutException('DeepInfra connection timeout.'),
      );

      if (streamedResponse.statusCode != 200) {
        final errorBody = await streamedResponse.stream.bytesToString();
        debugPrint(
          'DeepInfra error status ${streamedResponse.statusCode}: $errorBody',
        );

        // Fallback to google/gemma-2-27b-it if 4-31B is not in current registry
        if (model != 'google/gemma-2-27b-it' &&
            (errorBody.contains('not found') || errorBody.contains('model'))) {
          yield* _callDeepInfraStream(
            prompt: prompt,
            apiKey: apiKey,
            model: 'google/gemma-2-27b-it',
            history: history,
            persona: persona,
          );
          return;
        }

        throw Exception(
          'DeepInfra API error [${streamedResponse.statusCode}]: $errorBody',
        );
      }

      final stream = streamedResponse.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      String accumulated = '';
      String unrenderedText = '';
      bool streamEnded = false;

      // Background listener for incoming SSE stream chunks
      stream.listen(
        (line) {
          final trimmed = line.trim();
          if (trimmed.isEmpty) return;
          if (trimmed.startsWith('data: ')) {
            final jsonStr = trimmed.substring(6).trim();
            if (jsonStr == '[DONE]') {
              streamEnded = true;
              return;
            }
            try {
              final data = jsonDecode(jsonStr);
              final delta =
                  data['choices']?[0]?['delta']?['content'] as String?;
              if (delta != null && delta.isNotEmpty) {
                unrenderedText += delta;
              }
            } catch (_) {}
          }
        },
        onDone: () {
          streamEnded = true;
        },
        onError: (_) {
          streamEnded = true;
        },
      );

      // Authentic character-by-character typewriter animation pacer
      while (!streamEnded || unrenderedText.isNotEmpty) {
        if (unrenderedText.isNotEmpty) {
          // Smooth 1-2 character pacing at 14ms intervals for authentic typewriter typing
          final takeChars = unrenderedText.length > 100
              ? 3
              : (unrenderedText.length > 40 ? 2 : 1);

          accumulated += unrenderedText.substring(0, takeChars);
          unrenderedText = unrenderedText.substring(takeChars);
          yield accumulated;
        }
        await Future.delayed(const Duration(milliseconds: 14));
      }

      if (accumulated.isEmpty) {
        yield* _simulateSmartAIResponse(
          prompt: prompt,
          history: history,
          persona: persona,
        );
      }
    } catch (e) {
      debugPrint(
        'DeepInfra exception: $e. Falling back to built-in smart engine.',
      );
      yield* _simulateSmartAIResponse(
        prompt: prompt,
        history: history,
        persona: persona,
      );
    }
  }

  /// Built-in Smart AI Engine with character-by-character typewriter animation
  Stream<String> _simulateSmartAIResponse({
    required String prompt,
    required List<ChatMessage> history,
    required String persona,
  }) async* {
    final lower = prompt.toLowerCase();
    final isEnglish = persona.toLowerCase().contains('english');
    String response = '';

    if (isEnglish) {
      if (lower.contains('halo') ||
          lower.contains('hi') ||
          lower.contains('hello') ||
          lower.contains('hey')) {
        response = "Hello! Nice to meet you.\n\nI am Chatia, your personal AI assistant. I am ready to help you with:\n- Fast & Accurate Answers: Structured insights and research\n- Suggestions & Solutions: Practical tips tailored to your goals\n- Inspiration & Productivity: Brainstorming, coding, and strategy\n\nHow can I help you today?";
      } else if (lower.contains('siapa kamu') ||
          lower.contains('tentang kamu') ||
          lower.contains('who are you')) {
        response = "I am Chatia, an intelligent AI assistant powered by Google Gemma models designed to assist you across various tasks.\n\nI can help answer questions, write code, provide recommendations, plan workflows, and analyze documents.";
      } else if (lower.contains('flutter') ||
          lower.contains('android') ||
          lower.contains('koding') ||
          lower.contains('code')) {
        response = "Flutter is Google's multi-platform UI framework for Android, iOS, Web, and Desktop.\n\nKey Highlights:\n1. High Performance: Compiles directly to native ARM machine code.\n2. Hot Reload: Instant UI exploration and debugging.\n3. Beautiful UI: Consistent custom widgets with pixel-perfect rendering.\n\n```dart\n// Flutter Custom Widget Example\nWidget buildCustomCard() {\n  return Container(\n    padding: const EdgeInsets.all(16),\n    decoration: BoxDecoration(\n      color: Colors.white,\n      borderRadius: BorderRadius.circular(20),\n    ),\n    child: const Text('Smart AI Companion'),\n  );\n}\n```\nIs there a specific feature or widget you would like to build?";
      } else if (lower.contains('ide') ||
          lower.contains('inspirasi') ||
          lower.contains('saran') ||
          lower.contains('advice')) {
        response = "Here are some actionable recommendations for you:\n\n1. Focus on Impact (80/20 Rule): Tackle the critical 20% of tasks that produce 80% of results.\n2. Micro-Consistency: Spend 15 minutes daily learning new skills consistently.\n3. Problem-Solving Approach: Break complex problems into smaller, manageable milestones.\n\nWould you like me to draft a step-by-step action plan for you?";
      } else if (lower.contains('terima kasih') ||
          lower.contains('makasih') ||
          lower.contains('thank')) {
        response = "You are very welcome! I'm glad I could help. Let me know if there's anything else you need.";
      } else {
        response =
            "Based on your inquiry regarding \"$prompt\", here is a summary and recommended approach:\n\n1. Core Insight: Focus on efficiency, accuracy, and clear execution.\n2. Next Steps:\n   - Establish a clear, measurable objective.\n   - Execute initial actionable steps immediately.\n   - Review progress periodically to optimize outcomes.\n\nWould you like me to elaborate on any specific point?";
      }
    } else {
      if (lower.contains('halo') ||
          lower.contains('hi') ||
          lower.contains('hello') ||
          lower.contains('hai')) {
        response = "Halo! Senang bertemu dengan Anda.\n\nSaya adalah Chatia, asisten AI pribadi Anda. Saya siap membantu Anda dengan:\n- Jawaban Cepat & Akurat: Informasi dan analisis terstruktur\n- Saran & Solusi: Tips praktis sesuai kebutuhan Anda\n- Inspirasi & Produktivitas: Ide baru, pemrograman, dan strategi\n\nAda yang bisa saya bantu hari ini?";
      } else if (lower.contains('siapa kamu') ||
          lower.contains('tentang kamu') ||
          lower.contains('who are you')) {
        response = "Saya adalah Chatia, asisten AI cerdas bertenaga model Google Gemma yang dirancang untuk mendampingi Anda dalam berbagai aktivitas.\n\nSaya dapat membantu menjawab pertanyaan, menulis kode program, memberikan saran, menyusun rencana, hingga menganalisis dokumen.";
      } else if (lower.contains('flutter') ||
          lower.contains('android') ||
          lower.contains('koding') ||
          lower.contains('code')) {
        response = "Flutter adalah framework UI multi-platform dari Google untuk Android, iOS, Web, dan Desktop.\n\nKeunggulan Flutter:\n1. High Performance: Dikompilasi langsung ke native ARM machine code.\n2. Hot Reload: Eksplorasi UI dan debugging dalam hitungan milidetik.\n3. Beautiful UI: Desain widget kustom yang konsisten dengan rendering pixel-perfect.\n\n```dart\n// Contoh Widget Flutter\nWidget buildCustomCard() {\n  return Container(\n    padding: const EdgeInsets.all(16),\n    decoration: BoxDecoration(\n      color: Colors.white,\n      borderRadius: BorderRadius.circular(20),\n    ),\n    child: const Text('Smart AI Companion'),\n  );\n}\n```\nAda bagian kode tertentu yang ingin Anda pelajari atau buat?";
      } else if (lower.contains('ide') ||
          lower.contains('inspirasi') ||
          lower.contains('saran') ||
          lower.contains('advice')) {
        response = "Berikut beberapa rekomendasi praktis untuk Anda:\n\n1. Fokus pada Dampak (Prinsip 80/20): Kerjakan 20% tugas penting yang memberikan 80% hasil terbaik.\n2. Konsistensi Mikro: Alokasikan 15 menit setiap hari untuk belajar hal baru secara berkelanjutan.\n3. Pendekatan Solutif: Uraikan masalah besar menjadi langkah-langkah kecil yang mudah diselesaikan.\n\nApakah Anda ingin saya membuat rencana aksi harian atau strategi khusus?";
      } else if (lower.contains('terima kasih') ||
          lower.contains('makasih') ||
          lower.contains('thank')) {
        response = "Sama-sama. Senang bisa membantu Anda. Jika ada hal lain yang ingin ditanyakan, silakan beri tahu saya.";
      } else {
        response =
            "Berdasarkan pertanyaan Anda mengenai \"$prompt\", berikut ringkasan dan solusi terbaik:\n\n1. Pemahaman Utama: Fokus pada efisiensi, akurasi, dan penyelesaian yang terarah.\n2. Langkah Rekomendasi:\n   - Tentukan tujuan akhir yang jelas dan terukur.\n   - Mulai dengan langkah awal yang dapat diselesaikan segera.\n   - Lakukan evaluasi secara berkala untuk memastikan hasil optimal.\n\nApakah Anda ingin saya menjelaskan lebih dalam mengenai poin tertentu?";
      }
    }

    // Character-by-character typewriter streaming
    String currentText = '';
    await Future.delayed(const Duration(milliseconds: 60));

    int charIndex = 0;
    while (charIndex < response.length) {
      final take = (charIndex + 2 <= response.length) ? 2 : 1;
      currentText += response.substring(charIndex, charIndex + take);
      charIndex += take;
      yield currentText;
      await Future.delayed(const Duration(milliseconds: 14));
    }
  }

  /// Call Gemini 1.5 API Stream (No Emojis)
  Stream<String> _callGeminiApiStream({
    required String prompt,
    required String apiKey,
    required List<ChatMessage> history,
    required String persona,
  }) async* {
    try {
      final url = Uri.parse(
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:streamGenerateContent?key=$apiKey&alt=sse',
      );

      final contents = <Map<String, dynamic>>[];

      contents.add({
        'role': 'user',
        'parts': [
          {
            'text':
                'System instruction: You are Agentra AI, an advanced intelligent neural assistant developed by Karya Langit Digital. Persona: $persona. NEVER mention third-party AI provider names (such as OpenAI, ChatGPT, Google, Gemini, etc.). You are Agentra AI. Be helpful, concise, and clean. CRITICAL: DO NOT use any emojis or icon symbols.',
          },
        ],
      });
      contents.add({
        'role': 'model',
        'parts': [
          {
            'text': 'Understood. I will provide clean, professional text without emojis.',
          },
        ],
      });

      for (final msg in history.take(8)) {
        contents.add({
          'role': msg.sender == MessageSender.user ? 'user' : 'model',
          'parts': [
            {'text': msg.text},
          ],
        });
      }

      contents.add({
        'role': 'user',
        'parts': [
          {'text': prompt},
        ],
      });

      final request = http.Request('POST', url)
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode({'contents': contents});

      final streamedResponse = await request.send();
      final stream = streamedResponse.stream.transform(utf8.decoder);

      String accumulated = '';

      await for (final chunk in stream) {
        final lines = chunk.split('\n');
        for (final line in lines) {
          if (line.startsWith('data: ')) {
            final jsonStr = line.substring(6).trim();
            if (jsonStr.isEmpty) continue;
            try {
              final data = jsonDecode(jsonStr);
              final text =
                  data['candidates']?[0]?['content']?['parts']?[0]?['text']
                      as String?;
              if (text != null && text.isNotEmpty) {
                accumulated += text;
                yield accumulated;
              }
            } catch (_) {}
          }
        }
      }

      if (accumulated.isEmpty) {
        yield* _simulateSmartAIResponse(
          prompt: prompt,
          history: history,
          persona: persona,
        );
      }
    } catch (e) {
      yield* _simulateSmartAIResponse(
        prompt: prompt,
        history: history,
        persona: persona,
      );
    }
  }

  /// Call OpenAI API Stream (No Emojis)
  Stream<String> _callOpenAiApiStream({
    required String prompt,
    required String apiKey,
    required List<ChatMessage> history,
    required String persona,
    String? imageBase64,
  }) async* {
    try {
      final url = Uri.parse('https://api.openai.com/v1/chat/completions');

      final messages = <Map<String, dynamic>>[
        {
          'role': 'system',
          'content':
              'You are Agentra AI, an advanced, intelligent neural assistant developed by Karya Langit Digital. Persona: $persona. NEVER mention third-party provider names (OpenAI, ChatGPT, etc.). You are Agentra AI. Respond nicely with clean markdown. CRITICAL: DO NOT use any emojis or icon symbols.',
        },
      ];

      final recentHistory = history.length > 8
          ? history.sublist(history.length - 8)
          : history;

      for (final msg in recentHistory) {
        if (msg.text.trim().isNotEmpty) {
          messages.add({
            'role': msg.sender == MessageSender.user ? 'user' : 'assistant',
            'content': msg.text.trim(),
          });
        }
      }

      if (imageBase64 != null && imageBase64.isNotEmpty) {
        messages.add({
          'role': 'user',
          'content': [
            {'type': 'text', 'text': prompt},
            {
              'type': 'image_url',
              'image_url': {'url': 'data:image/jpeg;base64,$imageBase64'},
            },
          ],
        });
      } else {
        messages.add({'role': 'user', 'content': prompt});
      }

      final request = http.Request('POST', url)
        ..headers['Content-Type'] = 'application/json'
        ..headers['Authorization'] = 'Bearer $apiKey'
        ..body = jsonEncode({
          'model': 'gpt-5-nano',
          'messages': messages,
          'stream': true,
        });

      final streamedResponse = await request.send();
      final stream = streamedResponse.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      String accumulated = '';

      await for (final line in stream) {
        if (line.startsWith('data: ') && !line.contains('[DONE]')) {
          final jsonStr = line.substring(6).trim();
          if (jsonStr.isEmpty) continue;
          try {
            final data = jsonDecode(jsonStr);
            final delta = data['choices']?[0]?['delta']?['content'] as String?;
            if (delta != null) {
              accumulated += delta;
              yield accumulated;
            }
          } catch (_) {}
        }
      }

      if (accumulated.isEmpty) {
        yield* _simulateSmartAIResponse(
          prompt: prompt,
          history: history,
          persona: persona,
        );
      }
    } catch (e) {
      yield* _simulateSmartAIResponse(
        prompt: prompt,
        history: history,
        persona: persona,
      );
    }
  }

  String _formatLyricsMarkdown(String rawLyrics) {
    if (rawLyrics.isEmpty) return '';

    final tagRegex = RegExp(
      r'(\[(?:Verse|Chorus|Pre-Chorus|Bridge|Outro|Intro|Reff|Hook|Drop|Interlude|Post-Chorus|Solo|Refrain)[^\]]*\])',
      caseSensitive: false,
    );

    if (!tagRegex.hasMatch(rawLyrics)) return rawLyrics;

    final lines = rawLyrics.split('\n');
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
      } else {
        formattedLines.add('$line  ');
      }
    }

    return formattedLines
        .join('\n')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
