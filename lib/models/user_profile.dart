class UserProfile {
  final String id;
  final String name;
  final String email;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? geminiApiKey;
  final String? openAiApiKey;
  final String? lmStudioUrl;
  final String selectedModel;
  final String persona;
  final bool isGuest;
  final bool isPremium;
  final String? subscriptionPlan;
  final String preferredLanguage;
  final bool autoTranslate;

  UserProfile({
    required this.id,
    required this.name,
    required this.email,
    this.phoneNumber,
    this.avatarUrl,
    this.geminiApiKey,
    this.openAiApiKey,
    this.lmStudioUrl = 'http://192.168.18.8:1234',
    this.selectedModel = 'Agentra Neural Core 4.0 (Default)',
    this.persona = 'Friendly & Helpful',
    this.isGuest = false,
    this.isPremium = false,
    this.subscriptionPlan,
    this.preferredLanguage = 'Indonesia',
    this.autoTranslate = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phoneNumber': phoneNumber,
        'avatarUrl': avatarUrl,
        'geminiApiKey': geminiApiKey,
        'openAiApiKey': openAiApiKey,
        'lmStudioUrl': lmStudioUrl,
        'selectedModel': selectedModel,
        'persona': persona,
        'isGuest': isGuest,
        'isPremium': isPremium,
        'subscriptionPlan': subscriptionPlan,
        'preferredLanguage': preferredLanguage,
        'autoTranslate': autoTranslate,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String? ?? 'user_1',
        name: json['name'] as String? ?? 'User',
        email: json['email'] as String? ?? 'user@agentra.app',
        phoneNumber: json['phoneNumber'] as String?,
        avatarUrl: json['avatarUrl'] as String?,
        geminiApiKey: json['geminiApiKey'] as String?,
        openAiApiKey: json['openAiApiKey'] as String?,
        lmStudioUrl: json['lmStudioUrl'] as String? ?? 'http://192.168.18.8:1234',
        selectedModel: json['selectedModel'] as String? ?? 'Agentra Neural Core 4.0 (Default)',
        persona: json['persona'] as String? ?? 'Friendly & Helpful',
        isGuest: json['isGuest'] == true,
        isPremium: json['isPremium'] == true,
        subscriptionPlan: json['subscriptionPlan'] as String?,
        preferredLanguage: json['preferredLanguage'] as String? ?? 'Indonesia',
        autoTranslate: json['autoTranslate'] != false,
      );

  UserProfile copyWith({
    String? id,
    String? name,
    String? email,
    String? phoneNumber,
    String? avatarUrl,
    String? geminiApiKey,
    String? openAiApiKey,
    String? lmStudioUrl,
    String? selectedModel,
    String? persona,
    bool? isGuest,
    bool? isPremium,
    String? subscriptionPlan,
    String? preferredLanguage,
    bool? autoTranslate,
    bool clearAvatar = false,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      avatarUrl: clearAvatar ? null : (avatarUrl ?? this.avatarUrl),
      geminiApiKey: geminiApiKey ?? this.geminiApiKey,
      openAiApiKey: openAiApiKey ?? this.openAiApiKey,
      lmStudioUrl: lmStudioUrl ?? this.lmStudioUrl,
      selectedModel: selectedModel ?? this.selectedModel,
      persona: persona ?? this.persona,
      isGuest: isGuest ?? this.isGuest,
      isPremium: isPremium ?? this.isPremium,
      subscriptionPlan: subscriptionPlan ?? this.subscriptionPlan,
      preferredLanguage: preferredLanguage ?? this.preferredLanguage,
      autoTranslate: autoTranslate ?? this.autoTranslate,
    );
  }
}
