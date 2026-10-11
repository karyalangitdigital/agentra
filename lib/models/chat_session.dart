import 'package:intl/intl.dart';
import 'chat_message.dart';
import '../services/locale_service.dart';

class ChatSession {
  final String id;
  final String userId;
  final String title;
  final String lastMessage;
  final DateTime lastUpdated;
  final List<ChatMessage> messages;
  final bool isPinned;
  final String category;

  ChatSession({
    required this.id,
    required this.userId,
    required this.title,
    required this.lastMessage,
    required this.lastUpdated,
    required this.messages,
    this.isPinned = false,
    this.category = 'General',
  });

  String get formattedTime {
    final isId = LocaleService().isIndonesian;
    final now = DateTime.now();
    final diff = now.difference(lastUpdated);

    if (diff.inMinutes < 1) return isId ? 'Baru saja' : 'Just now';
    if (diff.inMinutes < 60) return isId ? '${diff.inMinutes}m lalu' : '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return DateFormat('hh:mm a').format(lastUpdated);
    if (diff.inDays == 1) return isId ? 'Kemarin' : 'Yesterday';
    if (diff.inDays < 7) {
      final dayName = DateFormat('EEEE').format(lastUpdated);
      return dayName;
    }
    return DateFormat('dd MMM').format(lastUpdated);
  }

  ChatSession copyWith({
    String? id,
    String? userId,
    String? title,
    String? lastMessage,
    DateTime? lastUpdated,
    List<ChatMessage>? messages,
    bool? isPinned,
    String? category,
  }) {
    return ChatSession(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      lastMessage: lastMessage ?? this.lastMessage,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      messages: messages ?? this.messages,
      isPinned: isPinned ?? this.isPinned,
      category: category ?? this.category,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'userId': userId,
        'title': title,
        'lastMessage': lastMessage,
        'lastUpdated': lastUpdated.toIso8601String(),
        'messages': messages.map((m) => m.toJson()).toList(),
        'isPinned': isPinned,
        'category': category,
      };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    return ChatSession(
      id: json['id'] as String? ?? 'session_${DateTime.now().millisecondsSinceEpoch}',
      userId: json['userId'] as String? ?? 'default_user',
      title: json['title'] as String? ?? 'Percakapan AI',
      lastMessage: json['lastMessage'] as String? ?? '',
      lastUpdated: json['lastUpdated'] != null
          ? DateTime.tryParse(json['lastUpdated'] as String) ?? DateTime.now()
          : DateTime.now(),
      messages: (json['messages'] as List<dynamic>?)
              ?.map((m) => ChatMessage.fromJson(m as Map<String, dynamic>))
              .toList() ??
          [],
      isPinned: json['isPinned'] == true,
      category: json['category'] as String? ?? 'General',
    );
  }
}
