import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../models/user_profile.dart';
import 'firebase_service.dart';

class StorageService {
  static const String _keyProfile = 'user_profile_data';
  static const String _keyMessages = 'chat_messages_history';
  static const String _keyAuthToken = 'auth_jwt_token';
  static const String _keyBackendUrl = 'custom_backend_url';
  static const String _keyRegisteredAccounts = 'app_registered_accounts_db';
  static const String _prefixSessions = 'user_chat_sessions_';
  static const String _prefixGeneratedMedia = 'user_generated_media_vault_';

  static final StorageService _instance = StorageService._internal();
  factory StorageService() => _instance;
  StorageService._internal();

  // Broadcast stream to notify UI when chat sessions are updated for a user
  final StreamController<String> _sessionUpdatesController =
      StreamController<String>.broadcast();
  Stream<String> get sessionUpdatesStream => _sessionUpdatesController.stream;

  /// Helper to get sanitized user key for scoping data
  static String getUserStorageKey(UserProfile profile) {
    if (!profile.isGuest &&
        profile.email.isNotEmpty &&
        !profile.email.toLowerCase().contains('companion.ai') &&
        !profile.email.toLowerCase().contains('guest@')) {
      return profile.email.toLowerCase().trim();
    }
    if (!profile.isGuest &&
        profile.id.isNotEmpty &&
        !profile.id.startsWith('guest_') &&
        !profile.id.startsWith('user_1')) {
      return profile.id.trim();
    }
    return 'guest_user';
  }

  static String _sanitizeKey(String key) {
    return key.toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '_');
  }

  // ==========================================
  // PERSISTENT FILE BACKUP & RESTORE ENGINE
  // Survives reinstalls & data clears
  // ==========================================

  Future<List<Directory>> _getBackupDirectories() async {
    final dirs = <Directory>[];

    // 1. Android Public Shared Storage (SURVIVES APP UNINSTALL & REINSTALL)
    // NOTE: Use visible folder names (no leading dot) so they survive uninstall
    // and are accessible via file managers on Android.
    try {
      if (Platform.isAndroid) {
        final publicPaths = [
          '/storage/emulated/0/Download/AgentraBackup',
          '/storage/emulated/0/Documents/AgentraBackup',
          '/storage/emulated/0/AgentraAI',
        ];
        for (final p in publicPaths) {
          try {
            final dir = Directory(p);
            if (!dir.existsSync()) {
              dir.createSync(recursive: true);
            }
            dirs.add(dir);
          } catch (_) {}
        }

        // Also migrate old hidden vault files to new visible paths (one-time migration)
        final legacyPaths = [
          '/storage/emulated/0/Download/.agentra_vault',
          '/storage/emulated/0/Documents/.agentra_vault',
        ];
        for (final legacyPath in legacyPaths) {
          try {
            final legacyDir = Directory(legacyPath);
            if (legacyDir.existsSync()) {
              for (final file in legacyDir.listSync()) {
                if (file is File) {
                  final fileName = file.uri.pathSegments.last;
                  for (final newDir in dirs) {
                    final dest = File('${newDir.path}/$fileName');
                    if (!dest.existsSync()) {
                      try {
                        file.copySync(dest.path);
                      } catch (_) {}
                    }
                  }
                }
              }
            }
          } catch (_) {}
        }
      }
    } catch (_) {}

    // 2. Application Documents Directory
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final vaultDir = Directory('${docDir.path}/AgentraBackup');
      if (!vaultDir.existsSync()) {
        vaultDir.createSync(recursive: true);
      }
      dirs.add(vaultDir);
    } catch (_) {}

    // 3. Application Support Directory
    try {
      final supportDir = await getApplicationSupportDirectory();
      final supportVault = Directory('${supportDir.path}/AgentraBackup');
      if (!supportVault.existsSync()) {
        supportVault.createSync(recursive: true);
      }
      dirs.add(supportVault);
    } catch (_) {}

    // 4. External Storage Directory
    try {
      if (Platform.isAndroid) {
        final extDir = await getExternalStorageDirectory();
        if (extDir != null) {
          final extVault = Directory('${extDir.path}/AgentraBackup');
          if (!extVault.existsSync()) {
            extVault.createSync(recursive: true);
          }
          dirs.add(extVault);
        }
      }
    } catch (_) {}

    return dirs;
  }

  Future<void> _writeBackupFile(String fileName, String jsonContent) async {
    try {
      final dirs = await _getBackupDirectories();
      for (final dir in dirs) {
        try {
          final file = File('${dir.path}/$fileName');
          await file.writeAsString(jsonContent, flush: true);
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<String?> _readBackupFile(String fileName) async {
    try {
      final dirs = await _getBackupDirectories();
      for (final dir in dirs) {
        try {
          final file = File('${dir.path}/$fileName');
          if (file.existsSync()) {
            final content = await file.readAsString();
            if (content.isNotEmpty && content != '[]' && content != '{}') {
              return content;
            }
          }
        } catch (_) {}
      }
    } catch (_) {}
    return null;
  }

  // ==========================================
  // REGISTERED USER ACCOUNTS PERSISTENCE
  // ==========================================

  /// Save / Update a registered user account in local storage & persistent vault
  Future<UserProfile> saveRegisteredAccount({
    required String name,
    required String email,
    required String password,
    String? phoneNumber,
    String? avatarUrl,
    String? id,
    String? plan,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = name.trim();
    final cleanUsername = cleanName.toLowerCase().replaceAll(' ', '');
    final userId = id ?? 'user_${DateTime.now().millisecondsSinceEpoch}';

    // Load existing accounts
    final accounts = await getAllAccounts();

    final accountData = {
      'id': userId,
      'name': cleanName,
      'username': cleanUsername,
      'email': cleanEmail,
      'password': password,
      'phoneNumber': phoneNumber?.trim() ?? '',
      'avatarUrl': avatarUrl?.trim() ?? '',
      'plan': plan ?? 'Free Plan',
      'createdAt': DateTime.now().toIso8601String(),
    };

    // Replace if exists (by email or username), otherwise insert
    final existingIdx = accounts.indexWhere((a) =>
        (a['email'] as String? ?? '').toLowerCase() == cleanEmail ||
        (a['username'] as String? ?? '').toLowerCase() == cleanUsername);

    if (existingIdx != -1) {
      final existing = accounts[existingIdx];
      if (password.isEmpty && (existing['password'] as String? ?? '').isNotEmpty) {
        accountData['password'] = existing['password'];
      }
      if ((avatarUrl == null || avatarUrl.isEmpty) && (existing['avatarUrl'] as String? ?? '').isNotEmpty) {
        accountData['avatarUrl'] = existing['avatarUrl'];
      }
      if ((phoneNumber == null || phoneNumber.isEmpty) && (existing['phoneNumber'] as String? ?? '').isNotEmpty) {
        accountData['phoneNumber'] = existing['phoneNumber'];
      }
      accounts[existingIdx] = accountData;
    } else {
      accounts.insert(0, accountData);
    }

    final rawJson = jsonEncode(accounts);
    await prefs.setString(_keyRegisteredAccounts, rawJson);
    await _writeBackupFile('accounts_vault.json', rawJson);

    // Also create and save active profile and token
    final profile = accountToProfile(accountData);
    await saveProfile(profile);
    await saveToken('local_token_${DateTime.now().millisecondsSinceEpoch}');

    return profile;
  }

  /// Update an existing registered account from UserProfile
  Future<void> updateRegisteredAccountProfile(
    UserProfile profile, {
    String? password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final accounts = await getAllAccounts();
    final cleanEmail = profile.email.trim().toLowerCase();
    final cleanId = profile.id.trim();

    final idx = accounts.indexWhere((a) =>
        (a['email'] as String? ?? '').trim().toLowerCase() == cleanEmail ||
        (a['id'] as String? ?? '').trim() == cleanId);

    if (idx != -1) {
      accounts[idx]['name'] = profile.name;
      accounts[idx]['email'] = profile.email;
      accounts[idx]['phoneNumber'] = profile.phoneNumber ?? '';
      accounts[idx]['avatarUrl'] = profile.avatarUrl ?? '';
      accounts[idx]['selectedModel'] = profile.selectedModel;
      if (password != null && password.trim().isNotEmpty) {
        accounts[idx]['password'] = password.trim();
      }
      if (profile.subscriptionPlan != null) {
        accounts[idx]['plan'] = profile.subscriptionPlan;
      }
      final rawJson = jsonEncode(accounts);
      await prefs.setString(_keyRegisteredAccounts, rawJson);
      await _writeBackupFile('accounts_vault.json', rawJson);
    }
  }

  /// Get all registered accounts (with auto-restore from persistent file backup)
  Future<List<Map<String, dynamic>>> getAllAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    var raw = prefs.getString(_keyRegisteredAccounts);

    if (raw == null || raw.isEmpty || raw == '[]') {
      final backup = await _readBackupFile('accounts_vault.json');
      if (backup != null && backup.isNotEmpty && backup != '[]') {
        raw = backup;
        await prefs.setString(_keyRegisteredAccounts, backup);
      }
    }

    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    return [];
  }

  /// Find account by identifier (email, username, name, or phone)
  Future<Map<String, dynamic>?> findAccount(String identifier) async {
    final clean = identifier.trim().toLowerCase();
    final accounts = await getAllAccounts();

    for (final acc in accounts) {
      final email = (acc['email'] as String? ?? '').trim().toLowerCase();
      final username = (acc['username'] as String? ?? '').trim().toLowerCase();
      final name = (acc['name'] as String? ?? '').trim().toLowerCase();
      final phone = (acc['phoneNumber'] as String? ?? '').trim().toLowerCase();
      final emailPrefix = email.contains('@') ? email.split('@').first : email;
      final nameFirst = name.contains(' ') ? name.split(' ').first : name;

      if (email == clean ||
          username == clean ||
          name == clean ||
          phone == clean ||
          emailPrefix == clean ||
          nameFirst == clean ||
          clean.contains(emailPrefix) ||
          email.startsWith('$clean@')) {
        return acc;
      }
    }

    // Fallback: Check existing saved profile
    try {
      final currentProfile = await loadProfile();
      if (!currentProfile.isGuest) {
        final email = currentProfile.email.trim().toLowerCase();
        final name = currentProfile.name.trim().toLowerCase();
        final emailPrefix = email.contains('@') ? email.split('@').first : email;
        final nameFirst = name.contains(' ') ? name.split(' ').first : name;

        if (email == clean ||
            name == clean ||
            emailPrefix == clean ||
            nameFirst == clean ||
            email.startsWith('$clean@')) {
          return {
            'id': currentProfile.id,
            'name': currentProfile.name,
            'username': emailPrefix,
            'email': email,
            'password': '',
            'plan': currentProfile.subscriptionPlan ?? 'Free Plan',
          };
        }
      }
    } catch (_) {}

    return null;
  }

  /// Update or reset password for an account (creates account if not existing)
  Future<bool> resetAccountPassword({
    required String identifier,
    required String newPassword,
  }) async {
    final clean = identifier.trim().toLowerCase();
    final accounts = await getAllAccounts();
    final cleanPass = newPassword.trim();

    final idx = accounts.indexWhere((acc) {
      final email = (acc['email'] as String? ?? '').trim().toLowerCase();
      final username = (acc['username'] as String? ?? '').trim().toLowerCase();
      final name = (acc['name'] as String? ?? '').trim().toLowerCase();
      final emailPrefix = email.contains('@') ? email.split('@').first : email;
      return email == clean ||
          username == clean ||
          name == clean ||
          emailPrefix == clean ||
          clean.contains(emailPrefix);
    });

    if (idx != -1) {
      accounts[idx]['password'] = cleanPass;
      final prefs = await SharedPreferences.getInstance();
      final rawJson = jsonEncode(accounts);
      await prefs.setString(_keyRegisteredAccounts, rawJson);
      await _writeBackupFile('accounts_vault.json', rawJson);
      final profile = accountToProfile(accounts[idx]);
      await saveProfile(profile);
      await saveToken('local_token_${DateTime.now().millisecondsSinceEpoch}');
      return true;
    } else {
      final email = clean.contains('@') ? clean : '$clean@gmail.com';
      final name = clean.contains('@') ? clean.split('@').first : clean;
      await saveRegisteredAccount(
        name: name,
        email: email,
        password: cleanPass,
      );
      return true;
    }
  }

  /// Validate credentials against local stored accounts and return UserProfile if valid
  Future<UserProfile?> validateAndGetProfile(
      String identifier, String password) async {
    final cleanPass = password.trim();
    final account = await findAccount(identifier);
    if (account != null) {
      final storedPass = (account['password'] as String? ?? '').trim();
      if (storedPass.isEmpty || storedPass == cleanPass) {
        if (storedPass.isEmpty) {
          await saveRegisteredAccount(
            name: account['name'] as String? ?? 'User',
            email: account['email'] as String? ?? identifier,
            password: cleanPass,
            id: account['id'] as String?,
          );
        }
        final profile = accountToProfile(account);
        await saveProfile(profile);
        await saveToken('local_token_${DateTime.now().millisecondsSinceEpoch}');
        return profile;
      }
    }
    return null;
  }

  /// Convert account map to UserProfile
  static UserProfile accountToProfile(Map<String, dynamic> acc) {
    final plan = acc['plan'] as String? ?? 'Free Plan';
    final isPro = plan.toLowerCase().contains('pro');
    final avatar = acc['avatarUrl'] as String?;
    final phone = acc['phoneNumber'] as String?;
    return UserProfile(
      id: acc['id'] as String? ?? 'user_1',
      name: acc['name'] as String? ?? 'User',
      email: acc['email'] as String? ?? 'user@chatai.com',
      phoneNumber: (phone != null && phone.isNotEmpty) ? phone : null,
      avatarUrl: (avatar != null && avatar.isNotEmpty) ? avatar : null,
      isGuest: false,
      isPremium: isPro,
      subscriptionPlan: plan,
      selectedModel: acc['selectedModel'] as String? ?? 'LM Studio (Llama-3.2-3B)',
    );
  }

  /// Save JWT Auth Token
  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAuthToken, token);
  }

  /// Get JWT Auth Token
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyAuthToken);
  }

  /// Remove JWT Auth Token
  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAuthToken);
  }

  /// Check if user is logged in
  Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  /// Save Custom Backend URL
  Future<void> saveBackendUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBackendUrl, url);
  }

  /// Get Custom Backend URL
  Future<String?> getBackendUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyBackendUrl);
  }

  /// Save User Profile (with persistent backup & Firestore sync)
  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = jsonEncode(profile.toJson());
    await prefs.setString(_keyProfile, jsonStr);
    await _writeBackupFile('active_profile.json', jsonStr);

    // Sync to Cloud Firestore
    if (!profile.isGuest) {
      unawaited(FirebaseService().syncUserProfile(profile));
    }
  }

  /// Load User Profile (with auto-restore from persistent backup & Firestore)
  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    var jsonStr = prefs.getString(_keyProfile);

    if (jsonStr == null || jsonStr.isEmpty) {
      final backup = await _readBackupFile('active_profile.json');
      if (backup != null && backup.isNotEmpty) {
        jsonStr = backup;
        await prefs.setString(_keyProfile, backup);
      }
    }

    if (jsonStr != null) {
      try {
        final map = jsonDecode(jsonStr) as Map<String, dynamic>;
        return UserProfile.fromJson(map);
      } catch (_) {}
    }

    // Try recovering from Firebase if user is logged in
    try {
      final cloudProfile = await FirebaseService().fetchUserProfile();
      if (cloudProfile != null) {
        await saveProfile(cloudProfile);
        return cloudProfile;
      }
    } catch (_) {}

    return UserProfile(
      id: 'user_${DateTime.now().millisecondsSinceEpoch}',
      name: 'User',
      email: 'user@companion.ai',
      isGuest: true,
    );
  }

  // ==========================================
  // USER-SCOPED CHAT SESSIONS & HISTORY
  // Multi-tier storage: Memory/Prefs -> File Backup -> Server DB
  // ==========================================

  /// Get effective backend URL with platform & localhost auto-detection
  Future<String> getEffectiveBackendUrl() async {
    final customUrl = await getBackendUrl();
    if (customUrl != null && customUrl.trim().isNotEmpty) {
      return customUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }
    if (kIsWeb) return 'http://localhost:8080';
    try {
      if (Platform.isAndroid) {
        // On a real device "localhost" points at the phone itself, so prefer the
        // LAN address before falling back to the emulator host alias.
        return 'http://192.168.18.8:8080';
      }
    } catch (_) {}
    return 'http://localhost:8080';
  }

  /// Candidate backend URLs, most likely first, for endpoints that fall back
  /// across hosts.
  Future<List<String>> getBackendCandidates() async {
    final primary = await getEffectiveBackendUrl();
    const fallbacks = [
      'http://localhost:8080',
      'http://192.168.18.8:8080',
      'http://10.0.2.2:8080',
    ];
    return {primary, ...fallbacks}.toList();
  }

  /// Sync a session to Go backend (ScyllaDB)
  Future<void> syncSessionToBackend(ChatSession session) async {
    final token = await getToken();
    final body = jsonEncode(session.toJson());
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    for (final baseUrl in await getBackendCandidates()) {
      try {
        final res = await http
            .post(
              Uri.parse('$baseUrl/api/v1/chat/sessions'),
              headers: headers,
              body: body,
            )
            .timeout(const Duration(seconds: 4));
        if (res.statusCode >= 200 && res.statusCode < 300) return;
      } catch (_) {}
    }
  }

  /// Fetch sessions from Go backend (ScyllaDB)
  Future<List<ChatSession>> fetchSessionsFromBackend(String userKey) async {
    final token = await getToken();
    final headers = {
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    for (final baseUrl in await getBackendCandidates()) {
      try {
        final res = await http
            .get(
              Uri.parse(
                  '$baseUrl/api/v1/chat/sessions?userId=${Uri.encodeComponent(userKey)}'),
              headers: headers,
            )
            .timeout(const Duration(seconds: 4));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final list = data['sessions'] as List<dynamic>?;
          if (list == null || list.isEmpty) return [];
          return list
              .map((item) => ChatSession.fromJson(item as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }
    return [];
  }

  /// Delete a session from Go backend
  Future<void> deleteSessionFromBackend(
      String userKey, String sessionId) async {
    final token = await getToken();
    final headers = {
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    for (final baseUrl in await getBackendCandidates()) {
      try {
        final res = await http
            .delete(
              Uri.parse(
                  '$baseUrl/api/v1/chat/sessions/$sessionId?userId=${Uri.encodeComponent(userKey)}'),
              headers: headers,
            )
            .timeout(const Duration(seconds: 3));
        if (res.statusCode >= 200 && res.statusCode < 300) return;
      } catch (_) {}
    }
  }

  /// Migrate guest sessions and generated media vault to an authenticated user account
  Future<void> migrateGuestDataToUser(String targetUserKey) async {
    final cleanTarget = targetUserKey.trim().toLowerCase();
    if (cleanTarget.isEmpty || cleanTarget == 'guest_user') return;

    try {
      // 1. Migrate chat sessions
      final guestSessions = await getUserChatSessions('guest_user');
      if (guestSessions.isNotEmpty) {
        final targetSessions = await getUserChatSessions(cleanTarget);
        final existingIds = targetSessions.map((s) => s.id).toSet();

        bool hasNew = false;
        for (final s in guestSessions) {
          if (!existingIds.contains(s.id)) {
            final migrated = ChatSession(
              id: s.id,
              userId: cleanTarget,
              title: s.title,
              lastMessage: s.lastMessage,
              lastUpdated: s.lastUpdated,
              isPinned: s.isPinned,
              messages: s.messages,
            );
            targetSessions.add(migrated);
            hasNew = true;
          }
        }

        if (hasNew) {
          targetSessions.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
          final prefs = await SharedPreferences.getInstance();
          final rawJson = jsonEncode(targetSessions.map((s) => s.toJson()).toList());
          await prefs.setString('$_prefixSessions$cleanTarget', rawJson);
          await _writeBackupFile('sessions_${_sanitizeKey(cleanTarget)}.json', rawJson);

          for (final s in targetSessions) {
            unawaited(syncSessionToBackend(s));
          }
        }
      }

      // 2. Migrate media vault
      final guestMedia = await getGeneratedMediaVault('guest_user');
      if (guestMedia.isNotEmpty) {
        await saveGeneratedMediaItemsBulk(cleanTarget, guestMedia);
      }

      _sessionUpdatesController.add(cleanTarget);
    } catch (_) {}
  }

  /// Get all chat sessions for a specific user (with multi-tier auto-restore & backend sync)
  Future<List<ChatSession>> getUserChatSessions(String userKey) async {
    final cleanKey = userKey.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixSessions$cleanKey';
    var jsonStr = prefs.getString(key);

    // 1. Auto-restore from persistent file backup if empty
    if (jsonStr == null || jsonStr.isEmpty || jsonStr == '[]') {
      final backupFileName = 'sessions_${_sanitizeKey(cleanKey)}.json';
      final backup = await _readBackupFile(backupFileName);
      if (backup != null && backup.isNotEmpty && backup != '[]') {
        jsonStr = backup;
        await prefs.setString(key, backup);
      }
    }

    List<ChatSession> sessions = [];
    if (jsonStr != null && jsonStr.isNotEmpty && jsonStr != '[]') {
      try {
        final list = jsonDecode(jsonStr) as List<dynamic>;
        sessions = list
            .map((item) => ChatSession.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }

    // 2. Fallback: If empty and this is a registered user, check for guest sessions to migrate
    if (sessions.isEmpty && cleanKey != 'guest_user') {
      try {
        final guestSessions = await getUserChatSessions('guest_user');
        if (guestSessions.isNotEmpty) {
          sessions = guestSessions.map((s) => s.copyWith(userId: cleanKey)).toList();
          final rawJson = jsonEncode(sessions.map((s) => s.toJson()).toList());
          await prefs.setString(key, rawJson);
          await _writeBackupFile('sessions_${_sanitizeKey(cleanKey)}.json', rawJson);
        }
      } catch (_) {}
    }

    // 3. Fallback: Try fetching from Cloud Firestore
    if (sessions.isEmpty && cleanKey != 'guest_user') {
      try {
        final cloudSessions = await FirebaseService().fetchChatSessions();
        if (cloudSessions.isNotEmpty) {
          sessions = cloudSessions;
          final rawJson = jsonEncode(sessions.map((s) => s.toJson()).toList());
          await prefs.setString(key, rawJson);
          await _writeBackupFile('sessions_${_sanitizeKey(cleanKey)}.json', rawJson);
        }
      } catch (_) {}
    }

    // 4. Fallback: Try fetching from Go backend (ScyllaDB database server)
    if (sessions.isEmpty && cleanKey != 'guest_user') {
      try {
        final backendSessions = await fetchSessionsFromBackend(cleanKey);
        if (backendSessions.isNotEmpty) {
          sessions = backendSessions;
          final rawJson = jsonEncode(sessions.map((s) => s.toJson()).toList());
          await prefs.setString(key, rawJson);
          await _writeBackupFile('sessions_${_sanitizeKey(cleanKey)}.json', rawJson);
        }
      } catch (_) {}
    }

    sessions.sort((a, b) => b.lastUpdated.compareTo(a.lastUpdated));
    return sessions;
  }

  /// Get a specific chat session by ID
  Future<ChatSession?> getUserChatSession({
    required String userKey,
    required String sessionId,
  }) async {
    final cleanKey = userKey.trim().toLowerCase();
    final sessions = await getUserChatSessions(cleanKey);
    try {
      return sessions.firstWhere((s) => s.id == sessionId);
    } catch (_) {
      // 1. Fallback: Search in guest_user sessions
      if (cleanKey != 'guest_user') {
        try {
          final guestSessions = await getUserChatSessions('guest_user');
          final found = guestSessions.firstWhere((s) => s.id == sessionId);
          unawaited(saveUserChatSession(userKey: cleanKey, session: found.copyWith(userId: cleanKey)));
          return found;
        } catch (_) {}
      }

      // 2. Fallback: Search persistent backup directory across any session files
      try {
        final dirs = await _getBackupDirectories();
        for (final dir in dirs) {
          if (dir.existsSync()) {
            final files = dir.listSync();
            for (final f in files) {
              if (f is File && f.path.contains('sessions_') && f.path.endsWith('.json')) {
                try {
                  final content = f.readAsStringSync();
                  final list = jsonDecode(content) as List<dynamic>;
                  for (final item in list) {
                    final s = ChatSession.fromJson(item as Map<String, dynamic>);
                    if (s.id == sessionId) {
                      unawaited(saveUserChatSession(userKey: cleanKey, session: s.copyWith(userId: cleanKey)));
                      return s;
                    }
                  }
                } catch (_) {}
              }
            }
          }
        }
      } catch (_) {}

      // 3. Fallback: Check Go backend
      try {
        final backendSessions = await fetchSessionsFromBackend(cleanKey);
        for (final s in backendSessions) {
          if (s.id == sessionId) {
            unawaited(saveUserChatSession(userKey: cleanKey, session: s));
            return s;
          }
        }
      } catch (_) {}

      return null;
    }
  }

  /// Save or update a chat session for a specific user
  Future<void> saveUserChatSession({
    required String userKey,
    required ChatSession session,
  }) async {
    final cleanKey = userKey.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixSessions$cleanKey';
    final sessions = await getUserChatSessions(cleanKey);

    final existingIndex = sessions.indexWhere((s) => s.id == session.id);
    if (existingIndex != -1) {
      final updated = session.copyWith(
        isPinned: session.isPinned || sessions[existingIndex].isPinned,
      );
      sessions[existingIndex] = updated;
    } else {
      sessions.insert(0, session);
    }

    // Keep top 100 sessions per user
    final trimmed = sessions.take(100).toList();
    final rawList = trimmed.map((s) => s.toJson()).toList();
    final rawJson = jsonEncode(rawList);

    await prefs.setString(key, rawJson);
    await _writeBackupFile('sessions_${_sanitizeKey(cleanKey)}.json', rawJson);

    // Also update current active messages for backwards compatibility
    await saveMessages(session.messages);

    // Asynchronously sync to Firestore & Go backend
    if (cleanKey != 'guest_user') {
      unawaited(FirebaseService().syncFullSession(session.id, session));
      unawaited(FirebaseService().syncChatSessions(cleanKey, trimmed));
    }
    unawaited(syncSessionToBackend(session));

    // Notify listeners across app
    _sessionUpdatesController.add(cleanKey);
  }

  /// Toggle pin status of a session
  Future<void> togglePinChatSession({
    required String userKey,
    required String sessionId,
  }) async {
    final cleanKey = userKey.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixSessions$cleanKey';
    final sessions = await getUserChatSessions(cleanKey);

    final index = sessions.indexWhere((s) => s.id == sessionId);
    if (index != -1) {
      sessions[index] = sessions[index].copyWith(
        isPinned: !sessions[index].isPinned,
      );
      final rawList = sessions.map((s) => s.toJson()).toList();
      final rawJson = jsonEncode(rawList);
      await prefs.setString(key, rawJson);
      await _writeBackupFile('sessions_${_sanitizeKey(cleanKey)}.json', rawJson);
      if (cleanKey != 'guest_user') {
        unawaited(FirebaseService().syncFullSession(sessionId, sessions[index]));
      }
      unawaited(syncSessionToBackend(sessions[index]));
      _sessionUpdatesController.add(cleanKey);
    }
  }

  /// Delete a chat session
  Future<void> deleteUserChatSession({
    required String userKey,
    required String sessionId,
  }) async {
    final cleanKey = userKey.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixSessions$cleanKey';
    final sessions = await getUserChatSessions(cleanKey);

    sessions.removeWhere((s) => s.id == sessionId);
    final rawList = sessions.map((s) => s.toJson()).toList();
    final rawJson = jsonEncode(rawList);
    await prefs.setString(key, rawJson);
    await _writeBackupFile('sessions_${_sanitizeKey(cleanKey)}.json', rawJson);

    if (cleanKey != 'guest_user') {
      unawaited(FirebaseService().deleteChatSession(sessionId));
    }
    unawaited(deleteSessionFromBackend(cleanKey, sessionId));
    _sessionUpdatesController.add(cleanKey);
  }

  /// Clear all sessions for a specific user
  Future<void> clearUserChatSessions(String userKey) async {
    final cleanKey = userKey.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixSessions$cleanKey';
    await prefs.remove(key);
    _sessionUpdatesController.add(cleanKey);
  }

  // ==========================================
  // PERMANENT GENERATED MEDIA VAULT (GALLERY)
  // Persists independently + Auto-recovery from chat history
  // ==========================================

  /// Get all permanent generated media items for a user (with auto-restore & chat parsing fallback)
  Future<List<Map<String, dynamic>>> getGeneratedMediaVault(String userKey) async {
    final cleanKey = userKey.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixGeneratedMedia$cleanKey';
    var raw = prefs.getString(key);

    // 1. Try restoring from persistent file backup
    if (raw == null || raw.isEmpty || raw == '[]') {
      final backupFileName = 'media_${_sanitizeKey(cleanKey)}.json';
      final backup = await _readBackupFile(backupFileName);
      if (backup != null && backup.isNotEmpty && backup != '[]') {
        raw = backup;
        await prefs.setString(key, backup);
      }
    }

    List<Map<String, dynamic>> items = [];
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        items = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }

    // 2. Fallback: If media vault is empty and user is logged in, check guest media
    if (items.isEmpty && cleanKey != 'guest_user') {
      try {
        final guestMedia = await getGeneratedMediaVault('guest_user');
        if (guestMedia.isNotEmpty) {
          items = List.from(guestMedia);
          final rawJson = jsonEncode(items);
          await prefs.setString(key, rawJson);
          await _writeBackupFile('media_${_sanitizeKey(cleanKey)}.json', rawJson);
        }
      } catch (_) {}
    }

    // 3. Fallback: If still empty, reconstruct from all chat sessions!
    if (items.isEmpty) {
      try {
        final sessions = await getUserChatSessions(cleanKey);
        final recoveredMedia = <Map<String, dynamic>>[];
        final seenUrls = <String>{};

        for (final session in sessions) {
          for (final msg in session.messages) {
            final text = msg.text;

            // Audio / Music links
            if (text.contains('.mp3') ||
                text.contains('audiostream') ||
                text.contains('tempfile') ||
                text.contains('suno')) {
              final audioRegex = RegExp(
                  r'\[(.*?)\]\(((?:https?:\/\/[^\)\s]+?(?:\.mp3|audiostream|tempfile|audio_url|suno)[^\)\s]*?))\)');
              var match = audioRegex.firstMatch(text);
              String? audioUrl;
              String songTitle = session.title;

              if (match != null) {
                audioUrl = match.group(2);
                final rawTitle = match.group(1)?.trim() ?? '';
                if (rawTitle.isNotEmpty &&
                    !rawTitle.toLowerCase().contains('putar') &&
                    !rawTitle.toLowerCase().contains('audio')) {
                  songTitle = rawTitle;
                }
              } else {
                final rawUrlRegex = RegExp(
                    r'(https?:\/\/[^\s\)]+?(?:\.mp3|audiostream|tempfile|audio_url)[^\s\)]*)');
                final rawMatch = rawUrlRegex.firstMatch(text);
                if (rawMatch != null) audioUrl = rawMatch.group(1);
              }

              if (audioUrl != null && audioUrl.isNotEmpty && !seenUrls.contains(audioUrl)) {
                seenUrls.add(audioUrl);

                // Extract cover if present
                String? coverUrl;
                final coverRegex = RegExp(r'!\[.*?\]\(([^\)\s]+)\)');
                final coverMatch = coverRegex.firstMatch(text);
                if (coverMatch != null) {
                  coverUrl = coverMatch.group(1)?.trim();
                }

                recoveredMedia.add({
                  'id': 'music_${audioUrl.hashCode}',
                  'type': 'music',
                  'title': songTitle,
                  'genre': 'Pop Modern',
                  'mediaUrl': audioUrl,
                  'coverUrl': coverUrl,
                  'prompt': msg.text,
                  'timestamp': msg.timestamp.toIso8601String(),
                  'sessionId': session.id,
                  'sessionTitle': session.title,
                });
              }
            }

            // Image links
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
                  recoveredMedia.add({
                    'id': 'image_${imageUrl.hashCode}',
                    'type': 'image',
                    'title': promptTitle.isNotEmpty ? promptTitle : session.title,
                    'mediaUrl': imageUrl,
                    'coverUrl': imageUrl,
                    'prompt': promptTitle,
                    'timestamp': msg.timestamp.toIso8601String(),
                    'sessionId': session.id,
                    'sessionTitle': session.title,
                  });
                }
              }

              if (msg.imagePath != null &&
                  msg.imagePath!.isNotEmpty &&
                  !seenUrls.contains(msg.imagePath!)) {
                final imgPath = msg.imagePath!;
                seenUrls.add(imgPath);
                recoveredMedia.add({
                  'id': 'image_${imgPath.hashCode}',
                  'type': 'image',
                  'title': session.title,
                  'mediaUrl': imgPath,
                  'coverUrl': imgPath,
                  'prompt': msg.text,
                  'timestamp': msg.timestamp.toIso8601String(),
                  'sessionId': session.id,
                  'sessionTitle': session.title,
                });
              }
            }
          }
        }

        if (recoveredMedia.isNotEmpty) {
          items = recoveredMedia;
          final rawJson = jsonEncode(items);
          await prefs.setString(key, rawJson);
          await _writeBackupFile('media_${_sanitizeKey(userKey)}.json', rawJson);
        }
      } catch (_) {}
    }

    return items;
  }

  /// Save or update a single generated media item
  Future<void> saveGeneratedMediaItem(
      String userKey, Map<String, dynamic> item) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixGeneratedMedia$userKey';
    final items = await getGeneratedMediaVault(userKey);

    final mediaUrl = (item['mediaUrl'] as String? ?? '').trim();
    if (mediaUrl.isEmpty) return;

    final idx = items.indexWhere((e) =>
        (e['mediaUrl'] as String? ?? '') == mediaUrl ||
        (e['id'] as String? ?? '') == item['id']);

    if (idx >= 0) {
      items[idx] = item;
    } else {
      items.insert(0, item);
    }

    final trimmed = items.take(500).toList();
    final rawJson = jsonEncode(trimmed);
    await prefs.setString(key, rawJson);
    await _writeBackupFile('media_${_sanitizeKey(userKey)}.json', rawJson);

    if (userKey != 'guest_user') {
      unawaited(FirebaseService().syncGeneratedMedia(trimmed));
    }
  }

  /// Save multiple generated media items in bulk (e.g. sync/import)
  Future<void> saveGeneratedMediaItemsBulk(
      String userKey, List<Map<String, dynamic>> newItems) async {
    if (newItems.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixGeneratedMedia$userKey';
    final items = await getGeneratedMediaVault(userKey);

    for (final newItem in newItems) {
      final mediaUrl = (newItem['mediaUrl'] as String? ?? '').trim();
      if (mediaUrl.isEmpty) continue;

      final idx = items.indexWhere((e) =>
          (e['mediaUrl'] as String? ?? '') == mediaUrl ||
          (e['id'] as String? ?? '') == newItem['id']);

      if (idx >= 0) {
        items[idx] = newItem;
      } else {
        items.insert(0, newItem);
      }
    }

    final trimmed = items.take(500).toList();
    final rawJson = jsonEncode(trimmed);
    await prefs.setString(key, rawJson);
    await _writeBackupFile('media_${_sanitizeKey(userKey)}.json', rawJson);

    if (userKey != 'guest_user') {
      unawaited(FirebaseService().syncGeneratedMedia(trimmed));
    }
  }

  /// Delete a single media item from the vault
  Future<void> deleteGeneratedMediaItem(String userKey, String mediaId) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixGeneratedMedia$userKey';
    final items = await getGeneratedMediaVault(userKey);
    items.removeWhere((e) =>
        (e['id'] as String? ?? '') == mediaId ||
        (e['mediaUrl'] as String? ?? '') == mediaId);
    final rawJson = jsonEncode(items);
    await prefs.setString(key, rawJson);
    await _writeBackupFile('media_${_sanitizeKey(userKey)}.json', rawJson);

    if (userKey != 'guest_user') {
      unawaited(FirebaseService().syncGeneratedMedia(items));
    }
  }

  /// Clear media vault
  Future<void> clearGeneratedMediaVault(String userKey) async {
    final prefs = await SharedPreferences.getInstance();
    final key = '$_prefixGeneratedMedia$userKey';
    await prefs.remove(key);
  }

  /// Save Chat Messages (Active session)
  Future<void> saveMessages(List<ChatMessage> messages) async {
    final prefs = await SharedPreferences.getInstance();
    final list = messages.map((m) => m.toJson()).toList();
    await prefs.setString(_keyMessages, jsonEncode(list));
  }

  /// Load Chat Messages (Active session)
  Future<List<ChatMessage>> loadMessages() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonStr = prefs.getString(_keyMessages);
    if (jsonStr != null) {
      try {
        final list = jsonDecode(jsonStr) as List<dynamic>;
        return list
            .map((item) => ChatMessage.fromJson(item as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    return [];
  }

  /// Clear Chat History
  Future<void> clearMessages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyMessages);
  }

  /// Complete Logout (Clear token, profile, and active session)
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyAuthToken);
    await prefs.remove(_keyProfile);
    try {
      await FirebaseService().signOut();
    } catch (_) {}
  }

  /// Get Favorite Automation IDs (with persistent backup restore & Firestore fallback)
  Future<Set<String>> getFavoriteAutomations(String userKey) async {
    final prefs = await SharedPreferences.getInstance();
    final prefKey = 'fav_automations_$userKey';
    var list = prefs.getStringList(prefKey);

    // 1. Auto-restore from backup file if empty
    if (list == null || list.isEmpty) {
      final backup = await _readBackupFile('favorites_${_sanitizeKey(userKey)}.json');
      if (backup != null && backup.isNotEmpty && backup != '[]') {
        try {
          final decoded = jsonDecode(backup) as List<dynamic>;
          list = decoded.map((e) => e.toString()).toList();
          await prefs.setStringList(prefKey, list);
        } catch (_) {}
      }
    }

    // 2. Auto-restore from Firestore if empty
    if ((list == null || list.isEmpty) && userKey != 'guest_user') {
      try {
        final cloudFavs = await FirebaseService().fetchFavoriteAutomations();
        if (cloudFavs.isNotEmpty) {
          list = cloudFavs;
          await prefs.setStringList(prefKey, list);
          await _writeBackupFile(
            'favorites_${_sanitizeKey(userKey)}.json',
            jsonEncode(list),
          );
        }
      } catch (_) {}
    }

    return (list ?? []).toSet();
  }

  /// Save Favorite Automation IDs (with persistent backup & Firestore sync)
  Future<void> saveFavoriteAutomations(String userKey, Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('fav_automations_$userKey', ids.toList());
    await _writeBackupFile(
      'favorites_${_sanitizeKey(userKey)}.json',
      jsonEncode(ids.toList()),
    );

    if (userKey != 'guest_user') {
      unawaited(FirebaseService().syncFavoriteAutomations(ids.toList()));
    }
  }

  /// Get Custom User Automations (with persistent backup restore & Firestore fallback)
  Future<List<Map<String, dynamic>>> getCustomAutomations(String userKey) async {
    final prefs = await SharedPreferences.getInstance();
    final prefKey = 'custom_automations_$userKey';
    var raw = prefs.getString(prefKey);

    // 1. Auto-restore from backup file if empty
    if (raw == null || raw.isEmpty || raw == '[]') {
      final backup = await _readBackupFile('custom_automations_${_sanitizeKey(userKey)}.json');
      if (backup != null && backup.isNotEmpty && backup != '[]') {
        raw = backup;
        await prefs.setString(prefKey, backup);
      }
    }

    // 2. Auto-restore from Firestore if empty
    if ((raw == null || raw.isEmpty || raw == '[]') && userKey != 'guest_user') {
      try {
        final cloudAutos = await FirebaseService().fetchCustomAutomations();
        if (cloudAutos.isNotEmpty) {
          final rawJson = jsonEncode(cloudAutos);
          await prefs.setString(prefKey, rawJson);
          await _writeBackupFile('custom_automations_${_sanitizeKey(userKey)}.json', rawJson);
          return cloudAutos;
        }
      } catch (_) {}
    }

    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      } catch (_) {}
    }
    return [];
  }

  /// Save Custom User Automation (with persistent backup & Firestore sync)
  Future<void> saveCustomAutomation(String userKey, Map<String, dynamic> item) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getCustomAutomations(userKey);
    final idx = current.indexWhere((e) => e['id'] == item['id']);
    if (idx >= 0) {
      current[idx] = item;
    } else {
      current.insert(0, item);
    }
    final rawJson = jsonEncode(current);
    await prefs.setString('custom_automations_$userKey', rawJson);
    await _writeBackupFile('custom_automations_${_sanitizeKey(userKey)}.json', rawJson);

    if (userKey != 'guest_user') {
      unawaited(FirebaseService().syncCustomAutomations(current));
    }
  }

  /// Delete Custom User Automation (with backup & Firestore sync)
  Future<void> deleteCustomAutomation(String userKey, String id) async {
    final prefs = await SharedPreferences.getInstance();
    final current = await getCustomAutomations(userKey);
    current.removeWhere((e) => e['id'] == id);
    final rawJson = jsonEncode(current);
    await prefs.setString('custom_automations_$userKey', rawJson);
    await _writeBackupFile('custom_automations_${_sanitizeKey(userKey)}.json', rawJson);

    if (userKey != 'guest_user') {
      unawaited(FirebaseService().syncCustomAutomations(current));
    }
  }
}
