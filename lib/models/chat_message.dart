import 'package:intl/intl.dart';

enum MessageSender { user, ai, system }

class ChatMessage {
  final String id;
  final String text;
  final MessageSender sender;
  final DateTime timestamp;
  final bool isStreaming;
  final bool isVoice;
  final String? voiceDuration;
  final String? imagePath;
  final String? filePath;
  final String? fileName;
  final String? fileSize;
  final List<String>? suggestionChips;
  final String? translatedText;
  final bool isTranslating;
  final bool showTranslation;
  final bool isWebSearch;
  final bool isSearchingWeb;
  final String? webSearchQuery;
  final List<Map<String, String>>? webSources;
  final int? searchDurationSeconds;

  ChatMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
    this.isStreaming = false,
    this.isVoice = false,
    this.voiceDuration,
    this.imagePath,
    this.filePath,
    this.fileName,
    this.fileSize,
    this.suggestionChips,
    this.translatedText,
    this.isTranslating = false,
    this.showTranslation = false,
    this.isWebSearch = false,
    this.isSearchingWeb = false,
    this.webSearchQuery,
    this.webSources,
    this.searchDurationSeconds,
  });

  String get formattedTime => DateFormat('hh:mm a').format(timestamp);

  Map<String, dynamic> toJson() => {
        'id': id,
        'text': text,
        'sender': sender.name,
        'timestamp': timestamp.toIso8601String(),
        'isStreaming': isStreaming,
        'isVoice': isVoice,
        'voiceDuration': voiceDuration,
        'imagePath': imagePath,
        'filePath': filePath,
        'fileName': fileName,
        'fileSize': fileSize,
        'suggestionChips': suggestionChips,
        'translatedText': translatedText,
        'showTranslation': showTranslation,
        'isWebSearch': isWebSearch,
        'isSearchingWeb': isSearchingWeb,
        'webSearchQuery': webSearchQuery,
        'webSources': webSources,
        'searchDurationSeconds': searchDurationSeconds,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String? ?? '',
        text: json['text'] as String? ?? '',
        sender: MessageSender.values.firstWhere(
          (e) => e.name == json['sender'],
          orElse: () => MessageSender.ai,
        ),
        timestamp: json['timestamp'] != null
            ? (DateTime.tryParse(json['timestamp'] as String) ?? DateTime.now())
            : DateTime.now(),
        isStreaming: json['isStreaming'] == true,
        isVoice: json['isVoice'] == true,
        voiceDuration: json['voiceDuration'] as String?,
        imagePath: json['imagePath'] as String?,
        filePath: json['filePath'] as String?,
        fileName: json['fileName'] as String?,
        fileSize: json['fileSize'] as String?,
        suggestionChips: (json['suggestionChips'] as List<dynamic>?)
            ?.map((e) => e.toString())
            .toList(),
        translatedText: json['translatedText'] as String?,
        isTranslating: false,
        showTranslation: json['showTranslation'] == true,
        isWebSearch: json['isWebSearch'] == true,
        isSearchingWeb: json['isSearchingWeb'] == true,
        webSearchQuery: json['webSearchQuery'] as String?,
        webSources: (json['webSources'] as List<dynamic>?)
            ?.map((e) => Map<String, String>.from(e as Map))
            .toList(),
        searchDurationSeconds: json['searchDurationSeconds'] as int?,
      );

  ChatMessage copyWith({
    String? id,
    String? text,
    MessageSender? sender,
    DateTime? timestamp,
    bool? isStreaming,
    bool? isVoice,
    String? voiceDuration,
    String? imagePath,
    String? filePath,
    String? fileName,
    String? fileSize,
    List<String>? suggestionChips,
    String? translatedText,
    bool? isTranslating,
    bool? showTranslation,
    bool? isWebSearch,
    bool? isSearchingWeb,
    String? webSearchQuery,
    List<Map<String, String>>? webSources,
    int? searchDurationSeconds,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      text: text ?? this.text,
      sender: sender ?? this.sender,
      timestamp: timestamp ?? this.timestamp,
      isStreaming: isStreaming ?? this.isStreaming,
      isVoice: isVoice ?? this.isVoice,
      voiceDuration: voiceDuration ?? this.voiceDuration,
      imagePath: imagePath ?? this.imagePath,
      filePath: filePath ?? this.filePath,
      fileName: fileName ?? this.fileName,
      fileSize: fileSize ?? this.fileSize,
      suggestionChips: suggestionChips ?? this.suggestionChips,
      translatedText: translatedText ?? this.translatedText,
      isTranslating: isTranslating ?? this.isTranslating,
      showTranslation: showTranslation ?? this.showTranslation,
      isWebSearch: isWebSearch ?? this.isWebSearch,
      isSearchingWeb: isSearchingWeb ?? this.isSearchingWeb,
      webSearchQuery: webSearchQuery ?? this.webSearchQuery,
      webSources: webSources ?? this.webSources,
      searchDurationSeconds: searchDurationSeconds ?? this.searchDurationSeconds,
    );
  }
}
