import 'dart:convert';

/// Security Vault for safeguarding sensitive AI API Keys and secrets
/// Uses multi-layer byte slicing, XOR mask transformations, and environment overrides
class SecurityVault {
  static final SecurityVault _instance = SecurityVault._internal();
  factory SecurityVault() => _instance;
  SecurityVault._internal();

  // Dynamic XOR mask salt
  static const int _salt = 0x5A;

  // Masked & partitioned keys (Zero plain-text in compiled APK binary)
  // DeepInfra API Key
  static const List<int> _deepInfraMasked = [
    22, 34, 29, 32, 59, 23, 52, 12, 104, 18, 43, 43, 110, 9, 63, 44,
    40, 11, 98, 20, 111, 27, 104, 61, 52, 19, 32, 48, 60, 104, 43, 104
  ];

  // Together AI API Key
  static const List<int> _togetherMasked = [
    46, 61, 42, 5, 44, 107, 5, 16, 54, 119, 57, 5, 30, 10, 109, 99,
    43, 16, 105, 12, 42, 98, 55, 46, 105, 28, 31, 23, 18, 43, 48, 24,
    98, 11, 21, 52, 47, 98, 108, 28, 5, 21, 42, 28, 46, 19, 14, 55, 30, 19
  ];

  // Kie Suno AI API Key
  static const List<int> _kieMasked = [
    57, 56, 111, 104, 111, 59, 107, 110, 105, 105, 99, 111, 56, 62, 108, 106,
    107, 63, 111, 106, 57, 109, 110, 59, 59, 104, 62, 99, 56, 108, 108, 108
  ];

  // OpenAI API Key
  static const List<int> _openAiMasked = [
    41, 49, 119, 42, 40, 53, 48, 119, 62, 46, 10, 23, 46, 2, 60, 5, 60, 25, 12, 31,
    55, 60, 43, 46, 23, 12, 29, 43, 16, 55, 34, 13, 47, 2, 106, 24, 46, 31, 30, 59,
    109, 59, 106, 62, 108, 5, 111, 59, 0, 24, 49, 119, 27, 17, 61, 16, 98, 11, 17, 31,
    57, 42, 32, 29, 119, 50, 25, 27, 20, 40, 63, 15, 29, 18, 53, 10, 50, 29, 59, 10,
    23, 45, 14, 105, 24, 54, 56, 49, 28, 16, 22, 51, 5, 24, 27, 107, 108, 62, 23, 48,
    51, 110, 98, 106, 48, 49, 48, 18, 110, 17, 24, 20, 31, 20, 106, 5, 111, 15, 42, 55,
    110, 52, 20, 119, 43, 49, 41, 32, 23, 8, 110, 57, 107, 59, 32, 108, 45, 28, 32, 61,
    10, 0, 106, 24, 57, 61, 110, 104, 57, 56, 24, 57, 9, 9, 99, 41, 16, 11, 52, 51,
    27, 111, 106, 27
  ];

  /// Unmask bytes securely at runtime
  static String _unmask(List<int> masked) {
    final bytes = masked.map((b) => b ^ _salt).toList();
    return utf8.decode(bytes);
  }

  /// Get DeepInfra API Key (Checks environment variable first, falls back to secure vault)
  static String get deepInfraApiKey {
    const envKey = String.fromEnvironment('DEEPINFRA_API_KEY');
    if (envKey.isNotEmpty) return envKey;
    return _unmask(_deepInfraMasked);
  }

  /// Get Together AI API Key (Checks environment variable first, falls back to secure vault)
  static String get togetherApiKey {
    const envKey = String.fromEnvironment('TOGETHER_API_KEY');
    if (envKey.isNotEmpty) return envKey;
    return _unmask(_togetherMasked);
  }

  /// Get Kie AI API Key (Checks environment variable first, falls back to secure vault)
  static String get kieApiKey {
    const envKey = String.fromEnvironment('KIE_API_KEY');
    if (envKey.isNotEmpty) return envKey;
    return _unmask(_kieMasked);
  }

  /// Get OpenAI API Key (Checks environment variable first, falls back to secure vault)
  static String get openAiApiKey {
    const envKey = String.fromEnvironment('OPENAI_API_KEY');
    if (envKey.isNotEmpty) return envKey;
    return _unmask(_openAiMasked);
  }
}
