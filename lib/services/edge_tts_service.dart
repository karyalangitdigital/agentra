import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:audioplayers/audioplayers.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

class EdgeTtsService {
  static final EdgeTtsService _instance = EdgeTtsService._internal();
  factory EdgeTtsService() => _instance;
  EdgeTtsService._internal() {
    _initAudioPlayer();
  }

  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _fallbackTts = FlutterTts();
  
  static const String trustedClientToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const int winEpoch = 11644473600;
  static const String chromiumFullVersion = '143.0.3650.75';
  static const String chromiumMajorVersion = '143';
  static const String secMsGecVersion = '1-$chromiumFullVersion';

  // Voice default: id-ID-ArdiNeural (Microsoft Edge Indonesian Male Voice)
  static const String defaultVoice = 'id-ID-ArdiNeural';

  // In-memory audio cache for zero-latency repeated playback
  final Map<String, Uint8List> _cache = {};
  static const int _maxCacheSize = 100;

  double _clockSkewSeconds = 0.0;

  String? _currentSpeakingMsgId;
  String? get currentSpeakingMsgId => _currentSpeakingMsgId;

  String? _currentGeneratingMsgId;
  String? get currentGeneratingMsgId => _currentGeneratingMsgId;

  bool _isPlaying = false;
  bool get isPlaying => _isPlaying;

  final ValueNotifier<String?> activeSpeakingMsgId = ValueNotifier<String?>(null);
  final ValueNotifier<String?> activeGeneratingMsgId = ValueNotifier<String?>(null);

  Function()? _onCompleteCallback;
  Function(dynamic)? _onErrorCallback;

  void _initAudioPlayer() {
    try {
      AudioPlayer.global.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            isSpeakerphoneOn: false,
            stayAwake: true,
            contentType: AndroidContentType.speech,
            usageType: AndroidUsageType.media,
            audioFocus: AndroidAudioFocus.gainTransientMayDuck,
          ),
          iOS: AudioContextIOS(
            category: AVAudioSessionCategory.playback,
            options: const {
              AVAudioSessionOptions.duckOthers,
              AVAudioSessionOptions.defaultToSpeaker,
            },
          ),
        ),
      );
    } catch (_) {}

    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.playing) {
        _isPlaying = true;
      } else if (state == PlayerState.completed) {
        _isPlaying = false;
        _currentSpeakingMsgId = null;
        activeSpeakingMsgId.value = null;
        _onCompleteCallback?.call();
      }
    });

    _audioPlayer.onPlayerComplete.listen((_) {
      _isPlaying = false;
      _currentSpeakingMsgId = null;
      activeSpeakingMsgId.value = null;
      _onCompleteCallback?.call();
    });

    _fallbackTts.setErrorHandler((error) {
      _isPlaying = false;
      _currentSpeakingMsgId = null;
      activeSpeakingMsgId.value = null;
      _onErrorCallback?.call(error);
    });

    _fallbackTts.setCompletionHandler(() {
      _isPlaying = false;
      _currentSpeakingMsgId = null;
      activeSpeakingMsgId.value = null;
      _onCompleteCallback?.call();
    });
  }

  /// Cleans markdown and formatting from text for natural speech
  static String cleanTextForSpeech(String text) {
    if (text.isEmpty) return '';

    String cleaned = text;

    // Remove code blocks
    cleaned = cleaned.replaceAll(RegExp(r'```[\s\S]*?```'), ' Kode program dilewati. ');

    // Remove inline code
    cleaned = cleaned.replaceAll(RegExp(r'`([^`]+)`'), r'$1');

    // Remove markdown images: ![alt](url)
    cleaned = cleaned.replaceAll(RegExp(r'!\[.*?\]\(.*?\)'), '');

    // Convert markdown links: [text](url) -> text
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'\[(.*?)\]\(.*?\)'),
      (match) => match.group(1) ?? '',
    );

    // Remove bold/italics markers
    cleaned = cleaned.replaceAll(RegExp(r'\*\*([^*]+)\*\*'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'\*([^*]+)\*'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'__([^_]+)__'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'_([^_]+)_'), r'$1');
    cleaned = cleaned.replaceAll(RegExp(r'~~([^~]+)~~'), r'$1');

    // Remove markdown headers (#, ##, ###)
    cleaned = cleaned.replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '');

    // Remove bullet points & list numbers at line starts
    cleaned = cleaned.replaceAll(RegExp(r'^\s*[-*+]\s+', multiLine: true), '');
    cleaned = cleaned.replaceAll(RegExp(r'^\s*\d+\.\s+', multiLine: true), '');

    // Remove horizontal rules & blockquotes
    cleaned = cleaned.replaceAll(RegExp(r'^\s*[-*_]{3,}\s*$', multiLine: true), '');
    cleaned = cleaned.replaceAll(RegExp(r'^\s*>\s*', multiLine: true), '');

    // Remove table pipes
    cleaned = cleaned.replaceAll('|', ' ');

    // Collapse multiple spaces & newlines
    cleaned = cleaned.replaceAll(RegExp(r'[ \t]+'), ' ');
    cleaned = cleaned.replaceAll(RegExp(r'\n{2,}'), '. ');
    cleaned = cleaned.replaceAll('\n', ', ');

    return cleaned.trim();
  }

  static String _dateToString() {
    final now = DateTime.now().toUtc();
    final dayName = DateFormat('EEE').format(now);
    final monthName = DateFormat('MMM').format(now);
    final day = DateFormat('dd').format(now);
    final year = DateFormat('yyyy').format(now);
    final timeStr = DateFormat('HH:mm:ss').format(now);
    return '$dayName $monthName $day $year $timeStr GMT+0000 (Coordinated Universal Time)';
  }

  String _generateSecMsGec() {
    final nowSeconds = (DateTime.now().toUtc().millisecondsSinceEpoch / 1000.0) + _clockSkewSeconds;
    double ticks = nowSeconds + winEpoch;
    ticks -= (ticks % 300);
    ticks *= 10000000; // 100ns units
    final str = '${ticks.toStringAsFixed(0)}$trustedClientToken';
    final hash = sha256.convert(ascii.encode(str));
    return hash.toString().toUpperCase();
  }

  static String _generateMuid() {
    return const Uuid().v4().replaceAll('-', '').toUpperCase();
  }

  Future<void> _syncServerTime() async {
    try {
      final res = await http.head(Uri.parse(
        'https://speech.platform.bing.com/consumer/speech/synthesize/readaloud/voices/list?trustedclienttoken=$trustedClientToken',
      ));
      final dateStr = res.headers['date'];
      if (dateStr != null) {
        final serverTime = HttpDate.parse(dateStr).toUtc().millisecondsSinceEpoch / 1000.0;
        final localTime = DateTime.now().toUtc().millisecondsSinceEpoch / 1000.0;
        _clockSkewSeconds = serverTime - localTime;
      }
    } catch (_) {}
  }

  /// Synthesizes speech using Microsoft Edge TTS with high speed
  Future<Uint8List> synthesize(
    String text, {
    String voice = defaultVoice,
    String rate = '+0%',
    String pitch = '+0Hz',
  }) async {
    final cacheKey = '$voice:$rate:$pitch:$text';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    for (int attempt = 0; attempt < 2; attempt++) {
      final connId = const Uuid().v4().replaceAll('-', '');
      final reqId = const Uuid().v4().replaceAll('-', '');
      final secMsGec = _generateSecMsGec();
      final muid = _generateMuid();
      final timestamp = _dateToString();

      final url = 'https://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1'
          '?TrustedClientToken=$trustedClientToken'
          '&ConnectionId=$connId'
          '&Sec-MS-GEC=$secMsGec'
          '&Sec-MS-GEC-Version=$secMsGecVersion';

      final uri = Uri.parse(url);
      final client = HttpClient();

      try {
        final req = await client.openUrl('GET', uri);
        req.headers.set('Host', 'speech.platform.bing.com');
        req.headers.set('Upgrade', 'websocket');
        req.headers.set('Connection', 'Upgrade');
        req.headers.set('Sec-WebSocket-Version', '13');
        req.headers.set('Sec-WebSocket-Key', base64.encode(List<int>.generate(16, (i) => (i * 7 + 13) % 256)));
        req.headers.set('Pragma', 'no-cache');
        req.headers.set('Cache-Control', 'no-cache');
        req.headers.set('User-Agent', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/$chromiumMajorVersion.0.0.0 Safari/537.36 Edg/$chromiumMajorVersion.0.0.0');
        req.headers.set('Origin', 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold');
        req.headers.set('Accept-Encoding', 'gzip, deflate, br, zstd');
        req.headers.set('Accept-Language', 'en-US,en;q=0.9,id;q=0.8');
        req.headers.set('Cookie', 'muid=$muid;');

        final resp = await req.close();
        if (resp.statusCode != 101) {
          if (attempt == 0) {
            await _syncServerTime();
            continue;
          }
          throw Exception('Edge TTS handshake failed with status ${resp.statusCode}');
        }

        final socket = await resp.detachSocket();
        final ws = WebSocket.fromUpgradedSocket(socket, serverSide: false);

        final configMsg = 'X-Timestamp:$timestamp\r\n'
            'Content-Type:application/json; charset=utf-8\r\n'
            'Path:speech.config\r\n\r\n'
            '{"context":{"synthesis":{"audio":{"metadataoptions":{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}\r\n';
        ws.add(configMsg);

        final escapedText = text
            .replaceAll('&', '&amp;')
            .replaceAll('<', '&lt;')
            .replaceAll('>', '&gt;')
            .replaceAll('"', '&quot;')
            .replaceAll("'", '&apos;');

        final ssml = "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='id-ID'>"
            "<voice name='$voice'>"
            "<prosody pitch='$pitch' rate='$rate' volume='+0%'>"
            "$escapedText"
            "</prosody>"
            "</voice>"
            "</speak>";

        final ssmlMsg = 'X-RequestId:$reqId\r\n'
            'Content-Type:application/ssml+xml\r\n'
            'X-Timestamp:${timestamp}Z\r\n'
            'Path:ssml\r\n\r\n'
            '$ssml';
        ws.add(ssmlMsg);

        final audioBytes = BytesBuilder();
        await for (final message in ws) {
          if (message is String) {
            if (message.contains('Path:turn.end')) {
              await ws.close();
              break;
            }
          } else if (message is List<int>) {
            if (message.length > 2) {
              final headerLen = (message[0] << 8) | message[1];
              if (message.length > 2 + headerLen) {
                final chunk = message.sublist(2 + headerLen);
                audioBytes.add(chunk);
              }
            }
          }
        }

        final bytes = audioBytes.toBytes();
        if (bytes.isEmpty) {
          throw Exception('No audio data received from Edge TTS');
        }

        // Add to cache
        if (_cache.length >= _maxCacheSize) {
          _cache.remove(_cache.keys.first);
        }
        _cache[cacheKey] = bytes;

        return bytes;
      } catch (e) {
        if (attempt == 0) {
          await _syncServerTime();
          continue;
        }
        rethrow;
      } finally {
        client.close(force: true);
      }
    }
    throw Exception('Failed to synthesize audio with Edge TTS after retry');
  }

  /// Speaks the given text using Edge TTS (id-ID-ArdiNeural) with fast response
  Future<void> speak(
    String rawText, {
    String? msgId,
    String voice = defaultVoice,
    String rate = '+0%',
    String pitch = '+0Hz',
    Function()? onStart,
    Function()? onComplete,
    Function(dynamic)? onError,
  }) async {
    try {
      await _audioPlayer.stop();
    } catch (_) {}
    try {
      await _fallbackTts.stop();
    } catch (_) {}

    _isPlaying = false;
    _currentSpeakingMsgId = null;
    activeSpeakingMsgId.value = null;

    _currentGeneratingMsgId = msgId;
    activeGeneratingMsgId.value = msgId;
    _onCompleteCallback = onComplete;
    _onErrorCallback = onError;

    final cleanedText = cleanTextForSpeech(rawText);
    if (cleanedText.isEmpty) {
      _currentGeneratingMsgId = null;
      activeGeneratingMsgId.value = null;
      return;
    }

    try {
      // Synthesize audio with Edge TTS
      final audioBytes = await synthesize(
        cleanedText,
        voice: voice,
        rate: rate,
        pitch: pitch,
      );

      // Write to temp file for solid audio playback
      final tempDir = await getTemporaryDirectory();
      final cacheKey = '$voice:$rate:$pitch:$cleanedText';
      final hash = md5.convert(utf8.encode(cacheKey)).toString();
      final tempFile = File('${tempDir.path}/edge_tts_$hash.mp3');
      if (!await tempFile.exists() || await tempFile.length() == 0) {
        await tempFile.writeAsBytes(audioBytes);
      }

      // Synthesis done -> switch directly to speaking state
      _currentGeneratingMsgId = null;
      activeGeneratingMsgId.value = null;
      _currentSpeakingMsgId = msgId;
      activeSpeakingMsgId.value = msgId;
      _isPlaying = true;
      onStart?.call();

      await _audioPlayer.setVolume(1.0);
      await _audioPlayer.play(DeviceFileSource(tempFile.path));
    } catch (e) {
      debugPrint('Edge TTS error, falling back to local TTS: $e');
      _currentGeneratingMsgId = null;
      activeGeneratingMsgId.value = null;
      
      try {
        _currentSpeakingMsgId = msgId;
        activeSpeakingMsgId.value = msgId;
        _isPlaying = true;
        onStart?.call();

        // Fallback to offline flutter_tts if network or Edge fails
        await _fallbackTts.setLanguage('id-ID');
        await _fallbackTts.setSpeechRate(0.35);
        await _fallbackTts.setPitch(1.0);
        await _fallbackTts.setVolume(1.0);
        await _fallbackTts.speak(cleanedText);
      } catch (fallbackError) {
        _isPlaying = false;
        _currentSpeakingMsgId = null;
        activeSpeakingMsgId.value = null;
        onError?.call(fallbackError);
      }
    }
  }

  /// Stops any currently playing speech or active generation
  Future<void> stop() async {
    _currentGeneratingMsgId = null;
    activeGeneratingMsgId.value = null;

    try {
      await _audioPlayer.stop();
    } catch (_) {}
    try {
      await _fallbackTts.stop();
    } catch (_) {}

    _isPlaying = false;
    _currentSpeakingMsgId = null;
    activeSpeakingMsgId.value = null;
  }

  void dispose() {
    _audioPlayer.dispose();
  }
}
