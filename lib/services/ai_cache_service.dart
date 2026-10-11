import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CachedAiEntry {
  final String prompt;
  final String model;
  final String response;
  final DateTime timestamp;

  CachedAiEntry({
    required this.prompt,
    required this.model,
    required this.response,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'prompt': prompt,
        'model': model,
        'response': response,
        'timestamp': timestamp.toIso8601String(),
      };

  factory CachedAiEntry.fromJson(Map<String, dynamic> json) => CachedAiEntry(
        prompt: json['prompt'] as String? ?? '',
        model: json['model'] as String? ?? '',
        response: json['response'] as String? ?? '',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
      );
}

class AiCacheService {
  static final AiCacheService _instance = AiCacheService._internal();
  factory AiCacheService() => _instance;
  AiCacheService._internal();

  static const String _storageKey = 'agentra_ai_response_cache_v2';
  static const int _maxCacheEntries = 150;
  static const Duration _cacheTtl = Duration(days: 7);

  final Map<String, CachedAiEntry> _memoryCache = {};
  bool _isInitialized = false;

  /// Keywords that indicate real-time / dynamic intent which should NOT be cached
  static final List<String> _dynamicKeywords = [
    'sekarang',
    'hari ini',
    'jam berapa',
    'pukul berapa',
    'waktu saat ini',
    'cuaca',
    'harga saham',
    'kurs',
    'nilai tukar',
    'berita terkini',
    'terbaru',
    'live',
    'real time',
    'realtime',
  ];

  /// Initialize cache from local storage
  Future<void> init() async {
    if (_isInitialized) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      // Remove deprecated v1 cache key if exists
      if (prefs.containsKey('agentra_ai_response_cache_v1')) {
        await prefs.remove('agentra_ai_response_cache_v1');
      }
      final rawJson = prefs.getString(_storageKey);
      if (rawJson != null && rawJson.isNotEmpty) {
        final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
        final now = DateTime.now();
        decoded.forEach((key, val) {
          try {
            final entry = CachedAiEntry.fromJson(val as Map<String, dynamic>);
            if (now.difference(entry.timestamp) < _cacheTtl) {
              _memoryCache[key] = entry;
            }
          } catch (_) {}
        });
      }
      _isInitialized = true;
      debugPrint('[AiCacheService] Initialized with ${_memoryCache.length} cached responses.');
    } catch (e) {
      debugPrint('[AiCacheService] Failed to load cache: $e');
    }
  }

  /// Generate normalized cache key
  String _generateKey({
    required String prompt,
    required String model,
    String? persona,
  }) {
    final cleanPrompt = prompt
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final cleanPersona = (persona ?? '').trim();
    final raw = '$cleanPrompt|$model|$cleanPersona';
    return md5.convert(utf8.encode(raw)).toString();
  }

  /// Determine if a prompt is eligible for caching
  bool isEligibleForCache(String prompt) {
    final lower = prompt.toLowerCase().trim();
    if (lower.length < 3) return false;
    for (final kw in _dynamicKeywords) {
      if (lower.contains(kw)) return false;
    }
    return true;
  }

  /// Check if a cached response exists for this prompt
  String? getCachedResponse({
    required String prompt,
    required String model,
    String? persona,
  }) {
    if (!isEligibleForCache(prompt)) return null;
    final key = _generateKey(prompt: prompt, model: model, persona: persona);
    final entry = _memoryCache[key];
    if (entry != null) {
      if (DateTime.now().difference(entry.timestamp) < _cacheTtl) {
        debugPrint('[AiCacheService] ⚡ Cache HIT for: "$prompt" [Saved API tokens!]');
        return entry.response;
      } else {
        _memoryCache.remove(key);
      }
    }
    return null;
  }

  /// Save response to cache
  Future<void> putCachedResponse({
    required String prompt,
    required String model,
    required String response,
    String? persona,
  }) async {
    if (!isEligibleForCache(prompt) || response.trim().isEmpty) return;
    if (response.startsWith('Maaf,') || response.startsWith('Error')) return;

    final key = _generateKey(prompt: prompt, model: model, persona: persona);
    final entry = CachedAiEntry(
      prompt: prompt,
      model: model,
      response: response,
      timestamp: DateTime.now(),
    );

    _memoryCache[key] = entry;

    // Prune oldest if exceeds limit
    if (_memoryCache.length > _maxCacheEntries) {
      final oldestKey = _memoryCache.keys.first;
      _memoryCache.remove(oldestKey);
    }

    _persistCache();
  }

  /// Persist cache to disk asynchronously
  Future<void> _persistCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _memoryCache.map((k, v) => MapEntry(k, v.toJson()));
      await prefs.setString(_storageKey, jsonEncode(map));
    } catch (e) {
      debugPrint('[AiCacheService] Failed to persist cache: $e');
    }
  }

  /// Stream cached text in natural typing chunks with accumulated output
  Stream<String> streamCachedResponse(String fullResponse) async* {
    String accumulated = '';
    const chunkSize = 4;
    for (int i = 0; i < fullResponse.length; i += chunkSize) {
      final end = (i + chunkSize < fullResponse.length)
          ? i + chunkSize
          : fullResponse.length;
      accumulated += fullResponse.substring(i, end);
      yield accumulated;
      await Future.delayed(const Duration(milliseconds: 14));
    }
  }

  /// Clear all cache
  Future<void> clearCache() async {
    _memoryCache.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    await prefs.remove('agentra_ai_response_cache_v1');
  }
}
