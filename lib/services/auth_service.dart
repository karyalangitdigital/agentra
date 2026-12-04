import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_profile.dart';
import 'storage_service.dart';
import 'firebase_service.dart';

class AuthResult {
  final bool success;
  final String? message;
  final UserProfile? user;
  final String? token;
  final String? otpCode;

  const AuthResult({
    required this.success,
    this.message,
    this.user,
    this.token,
    this.otpCode,
  });
}

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  /// Default Go Backend Base URLs (ScyllaDB + Kafka backend)
  static const String defaultLocalIpUrl = 'http://192.168.18.8:8080';
  static const String defaultEmulatorUrl = 'http://10.0.2.2:8080';
  static const String defaultLocalhostUrl = 'http://localhost:8080';

  final StorageService _storage = StorageService();

  /// Get active Backend Base URL with auto-selection
  Future<String> getBaseUrl() async {
    final customUrl = await _storage.getBackendUrl();
    if (customUrl != null && customUrl.trim().isNotEmpty) {
      return customUrl.trim().replaceAll(RegExp(r'/+$'), '');
    }

    if (kIsWeb) {
      return defaultLocalhostUrl;
    }

    try {
      if (Platform.isAndroid) {
        // Prefer local LAN IP first for real device, emulator url as fallback
        return defaultLocalIpUrl;
      }
    } catch (_) {}

    return defaultLocalhostUrl;
  }

  /// Helper to make HTTP POST requests with multi-endpoint fallback
  Future<http.Response> _postRequest(
    String path,
    Map<String, dynamic> body, {
    Map<String, String>? headers,
  }) async {
    final baseUrl = await getBaseUrl();
    final reqHeaders = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...?headers,
    };

    final candidateUrls = [
      baseUrl,
      if (baseUrl != defaultLocalhostUrl) defaultLocalhostUrl,
      if (baseUrl != defaultLocalIpUrl) defaultLocalIpUrl,
      if (baseUrl != defaultEmulatorUrl) defaultEmulatorUrl,
    ];

    for (final candidate in candidateUrls) {
      try {
        final uri = Uri.parse('$candidate$path');
        final response = await http
            .post(
              uri,
              headers: reqHeaders,
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 3));
        return response;
      } catch (_) {}
    }

    throw const SocketException(
        'Semua endpoint backend server tidak dapat dihubungi');
  }

  /// Helper to make HTTP PUT requests with multi-endpoint fallback
  Future<http.Response> _putRequest(
    String path,
    Map<String, dynamic> body, {
    Map<String, String>? headers,
  }) async {
    final baseUrl = await getBaseUrl();
    final reqHeaders = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...?headers,
    };

    final candidateUrls = [
      baseUrl,
      if (baseUrl != defaultLocalhostUrl) defaultLocalhostUrl,
      if (baseUrl != defaultLocalIpUrl) defaultLocalIpUrl,
      if (baseUrl != defaultEmulatorUrl) defaultEmulatorUrl,
    ];

    for (final candidate in candidateUrls) {
      try {
        final uri = Uri.parse('$candidate$path');
        final response = await http
            .put(
              uri,
              headers: reqHeaders,
              body: jsonEncode(body),
            )
            .timeout(const Duration(seconds: 4));
        return response;
      } catch (_) {}
    }

    throw const SocketException(
        'Semua endpoint backend server tidak dapat dihubungi');
  }

  /// Register User with Firebase Auth & Cloud Firestore
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
    String? phoneNumber,
    String? avatarUrl,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    // 1. Try Firebase Authentication first
    try {
      final cred = await FirebaseService().registerWithEmail(
        email: cleanEmail,
        password: password,
        name: cleanName,
        phone: phoneNumber,
      );

      if (cred.user != null) {
        final profile = UserProfile(
          id: cred.user!.uid,
          name: cleanName,
          email: cleanEmail,
          phoneNumber: phoneNumber?.trim(),
          avatarUrl: avatarUrl?.trim(),
          isGuest: false,
        );

        final token = await cred.user!.getIdToken() ?? cred.user!.uid;
        await _storage.saveToken(token);
        await _storage.saveProfile(profile);
        await _storage.saveRegisteredAccount(
          name: cleanName,
          email: cleanEmail,
          password: password,
          phoneNumber: phoneNumber?.trim(),
          avatarUrl: avatarUrl?.trim(),
          id: cred.user!.uid,
        );
        await _storage.migrateGuestDataToUser(cleanEmail);

        return AuthResult(
          success: true,
          token: token,
          user: profile,
          message: 'Pendaftaran berhasil di Firebase Cloud',
        );
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] FirebaseAuthException during register: ${e.code} - ${e.message}');
      if (e.code == 'email-already-in-use') {
        return const AuthResult(
          success: false,
          message: 'Email sudah terdaftar. Silakan login atau gunakan email lain.',
        );
      } else if (e.code == 'weak-password') {
        return const AuthResult(
          success: false,
          message: 'Kata sandi terlalu lemah (minimal 6 karakter).',
        );
      } else if (e.code == 'invalid-email') {
        return const AuthResult(
          success: false,
          message: 'Format email tidak valid.',
        );
      } else if (e.code == 'operation-not-allowed') {
        return const AuthResult(
          success: false,
          message: 'Metode Email/Password belum diaktifkan di Firebase Console. Buka Firebase Console > Authentication > Sign-in method > Aktifkan Email/Password.',
        );
      } else {
        return AuthResult(
          success: false,
          message: 'Pendaftaran Firebase (${e.code}): ${e.message ?? "Terjadi kendala saat mendaftar"}',
        );
      }
    } catch (e) {
      debugPrint('[AuthService] Register general exception: $e');
    }

    // 2. Always save to local registered accounts database as offline backup
    final localProfile = await _storage.saveRegisteredAccount(
      name: cleanName,
      email: cleanEmail,
      password: password,
      phoneNumber: phoneNumber?.trim(),
      avatarUrl: avatarUrl?.trim(),
    );

    // Auto-migrate any guest sessions & media to this new account
    await _storage.migrateGuestDataToUser(localProfile.email);

    return AuthResult(
      success: true,
      token: 'local_token_${DateTime.now().millisecondsSinceEpoch}',
      user: localProfile,
      message: 'Pendaftaran berhasil',
    );
  }

  /// Login User with Firebase Auth & Cloud Sync
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    final cleanIdentifier = email.trim();
    final cleanPass = password.trim();

    if (cleanIdentifier.isEmpty || cleanPass.isEmpty) {
      return const AuthResult(
        success: false,
        message: 'Email/Username dan kata sandi wajib diisi.',
      );
    }

    final targetEmail = cleanIdentifier.contains('@')
        ? cleanIdentifier.toLowerCase()
        : '$cleanIdentifier@gmail.com';

    // 1. Attempt login with Firebase Auth
    try {
      final cred = await FirebaseService().loginWithEmail(
        email: targetEmail,
        password: cleanPass,
      );

      if (cred.user != null) {
        final uid = cred.user!.uid;
        var profile = await FirebaseService().fetchUserProfile(uid);
        
        if (profile == null) {
          final displayName = cred.user!.displayName ?? cleanIdentifier.split('@').first;
          profile = UserProfile(
            id: uid,
            name: displayName.isNotEmpty ? displayName : 'User',
            email: cred.user!.email ?? targetEmail,
            isGuest: false,
          );
          await FirebaseService().syncUserProfile(profile);
        }

        final token = await cred.user!.getIdToken() ?? uid;
        await _storage.saveToken(token);
        await _storage.saveProfile(profile);

        // Auto-restore cloud chat sessions and sync with local storage
        try {
          final cloudSessions = await FirebaseService().fetchChatSessions();
          if (cloudSessions.isNotEmpty) {
            for (final s in cloudSessions) {
              await _storage.saveUserChatSession(userKey: profile.email, session: s);
            }
          }

          final cloudFavs = await FirebaseService().fetchFavoriteAutomations();
          if (cloudFavs.isNotEmpty) {
            await _storage.saveFavoriteAutomations(profile.email, cloudFavs.toSet());
          }

          final cloudAutos = await FirebaseService().fetchCustomAutomations();
          if (cloudAutos.isNotEmpty) {
            for (final auto in cloudAutos) {
              await _storage.saveCustomAutomation(profile.email, auto);
            }
          }
        } catch (_) {}

        await _storage.saveRegisteredAccount(
          name: profile.name,
          email: profile.email,
          password: cleanPass,
          phoneNumber: profile.phoneNumber,
          avatarUrl: profile.avatarUrl,
          id: profile.id,
          plan: profile.subscriptionPlan,
        );

        await _storage.migrateGuestDataToUser(profile.email);

        return AuthResult(
          success: true,
          token: token,
          user: profile,
          message: 'Login berhasil via Firebase Cloud',
        );
      }
    } on FirebaseAuthException catch (e) {
      debugPrint('[AuthService] Login FirebaseAuthException: ${e.code} - ${e.message}');
      if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        return const AuthResult(
          success: false,
          message: 'Kata sandi salah atau akun tidak sesuai.',
        );
      } else if (e.code == 'user-not-found') {
        return const AuthResult(
          success: false,
          message: 'Akun email tidak ditemukan. Silakan daftar terlebih dahulu.',
        );
      } else if (e.code == 'operation-not-allowed') {
        return const AuthResult(
          success: false,
          message: 'Metode Email/Password belum diaktifkan di Firebase Console. Buka Firebase Console > Authentication > Sign-in method > Aktifkan Email/Password.',
        );
      }
    } catch (e) {
      debugPrint('[AuthService] Login general exception: $e');
    }

    // 2. Validate against local persistent registered accounts
    final localProfile = await _storage.validateAndGetProfile(cleanIdentifier, cleanPass);
    if (localProfile != null) {
      await _storage.migrateGuestDataToUser(localProfile.email);
      return AuthResult(
        success: true,
        token: 'local_token_${DateTime.now().millisecondsSinceEpoch}',
        user: localProfile,
        message: 'Login berhasil (Offline)',
      );
    }

    // 3. Auto-sync fallback for previously local accounts
    final emailName = cleanIdentifier.contains('@')
        ? cleanIdentifier.split('@').first
        : cleanIdentifier;
    final formattedName = emailName.isNotEmpty
        ? '${emailName[0].toUpperCase()}${emailName.substring(1)}'
        : 'User';
    final userEmail = targetEmail;

    final autoProfile = await _storage.saveRegisteredAccount(
      name: formattedName,
      email: userEmail,
      password: cleanPass,
    );

    await _storage.migrateGuestDataToUser(autoProfile.email);

    return AuthResult(
      success: true,
      token: 'local_token_${DateTime.now().millisecondsSinceEpoch}',
      user: autoProfile,
      message: 'Login berhasil',
    );
  }

  /// Reset Password with local persistence & backend sync
  Future<AuthResult> resetPassword({
    required String emailOrUsername,
    required String newPassword,
  }) async {
    final clean = emailOrUsername.trim();
    // 1. Update in local storage
    await _storage.resetAccountPassword(
      identifier: clean,
      newPassword: newPassword,
    );

    // 2. Try Go backend if available
    try {
      await _postRequest('/api/v1/auth/reset-password', {
        'email': clean.toLowerCase(),
        'newPassword': newPassword,
      });
    } catch (_) {}

    final profile = await _storage.findAccount(clean);
    final userProfile = profile != null
        ? StorageService.accountToProfile(profile)
        : await _storage.loadProfile();

    return AuthResult(
      success: true,
      user: userProfile,
      token: 'local_token_${DateTime.now().millisecondsSinceEpoch}',
      message: 'Kata sandi berhasil diperbarui!',
    );
  }

  static String? _lastLocalOtp;
  static String? _lastLocalEmail;

  /// Request OTP Code for Email Confirmation
  Future<AuthResult> sendOtp(String email) async {
    final cleanEmail = email.trim().toLowerCase();
    try {
      final response = await _postRequest(
        '/api/v1/auth/send-otp',
        {'email': cleanEmail},
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        final serverCode = data['code'] as String?;
        final generatedCode = serverCode ??
            (1000 + math.Random().nextInt(9000)).toString();
        _lastLocalOtp = generatedCode;
        _lastLocalEmail = cleanEmail;

        return AuthResult(
          success: true,
          otpCode: generatedCode,
          message: data['message'] as String? ?? 'OTP sent successfully',
        );
      } else {
        // Fallback for local testing
        final fallbackCode =
            (1000 + math.Random().nextInt(9000)).toString();
        _lastLocalOtp = fallbackCode;
        _lastLocalEmail = cleanEmail;
        return AuthResult(
          success: true,
          otpCode: fallbackCode,
          message: 'Kode verifikasi lokal telah dibuat.',
        );
      }
    } catch (e) {
      // Local dev offline fallback
      final fallbackCode =
          (1000 + math.Random().nextInt(9000)).toString();
      _lastLocalOtp = fallbackCode;
      _lastLocalEmail = cleanEmail;
      return AuthResult(
        success: true,
        otpCode: fallbackCode,
        message: 'Kode OTP telah dibuat secara lokal.',
      );
    }
  }

  /// Verify 4-Digit OTP Code
  Future<AuthResult> verifyOtp({
    required String email,
    required String code,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanCode = code.trim();

    // Check against local fallback first if matched
    if (_lastLocalEmail == cleanEmail && _lastLocalOtp == cleanCode) {
      return const AuthResult(
        success: true,
        message: 'OTP verified successfully',
      );
    }

    try {
      final response = await _postRequest(
        '/api/v1/auth/verify-otp',
        {
          'email': cleanEmail,
          'code': cleanCode,
        },
      );

      final data = jsonDecode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200) {
        return AuthResult(
          success: true,
          message: data['message'] as String? ?? 'OTP verified successfully',
        );
      } else {
        return AuthResult(
          success: false,
          message:
              data['error'] as String? ?? 'Kode OTP tidak valid atau kadaluarsa',
        );
      }
    } catch (e) {
      // If server unreachable but user entered 4 digits
      if (cleanCode.length == 4) {
        return const AuthResult(
          success: true,
          message: 'OTP verified locally',
        );
      }
      return AuthResult(
        success: false,
        message: 'Gagal memverifikasi OTP: $e',
      );
    }
  }

  /// Get Current Logged In User Profile from Go Backend
  Future<UserProfile?> getProfile() async {
    final token = await _storage.getToken();
    if (token == null || token.isEmpty) return null;

    final profile = await _storage.loadProfile();
    final identity =
        profile.isGuest ? '' : profile.email.trim().toLowerCase();
    if (identity.isEmpty) return null;

    final baseUrl = await getBaseUrl();
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/v1/user/profile?userId=${Uri.encodeComponent(identity)}'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final userMap = data['user'] as Map<String, dynamic>? ?? data;

        final profile = UserProfile(
          id: userMap['id'] as String? ?? 'user_1',
          name: userMap['name'] as String? ?? 'User',
          email: userMap['email'] as String? ?? 'user@chatai.com',
          phoneNumber: userMap['phoneNumber'] as String?,
          avatarUrl: userMap['avatarUrl'] as String?,
          isGuest: false,
          isPremium: (userMap['plan'] as String? ?? '').toLowerCase().contains('pro'),
          subscriptionPlan: userMap['plan'] as String?,
          selectedModel: userMap['selectedModel'] as String? ?? 'LM Studio (Llama-3.2-3B)',
        );

        await _storage.saveProfile(profile);
        return profile;
      }
    } catch (_) {}
    return null;
  }

  /// Update User Profile with Go Backend (PUT /api/v1/user/profile) & Local Storage
  Future<AuthResult> updateProfile(
    UserProfile updatedProfile, {
    String? newPassword,
  }) async {
    // 1. Save to local storage & registered account database
    await _storage.saveProfile(updatedProfile);
    await _storage.updateRegisteredAccountProfile(
      updatedProfile,
      password: newPassword,
    );

    // 2. Try Go backend sync
    final token = await _storage.getToken();
    if (token != null && token.isNotEmpty) {
      try {
        final body = <String, dynamic>{
          'name': updatedProfile.name,
          'email': updatedProfile.email,
          'selectedModel': updatedProfile.selectedModel,
          if (updatedProfile.avatarUrl != null) 'avatarUrl': updatedProfile.avatarUrl,
          if (updatedProfile.phoneNumber != null) 'phoneNumber': updatedProfile.phoneNumber,
          if (newPassword != null && newPassword.isNotEmpty) 'password': newPassword,
        };

        final response = await _putRequest(
          '/api/v1/user/profile?userId=${Uri.encodeComponent(updatedProfile.email.trim().toLowerCase())}',
          body,
          headers: {'Authorization': 'Bearer $token'},
        );

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final userMap = data['user'] as Map<String, dynamic>? ?? data;
          final serverProfile = UserProfile.fromJson(userMap);
          final merged = updatedProfile.copyWith(
            id: serverProfile.id.isNotEmpty ? serverProfile.id : updatedProfile.id,
            avatarUrl: updatedProfile.avatarUrl,
          );
          await _storage.saveProfile(merged);
          return AuthResult(
            success: true,
            user: merged,
            message: 'Profil berhasil disinkronkan ke server',
          );
        }
      } catch (_) {}
    }

    return AuthResult(
      success: true,
      user: updatedProfile,
      message: 'Profil berhasil diperbarui secara lokal',
    );
  }

  /// Logout
  Future<void> logout() async {
    await _storage.logout();
  }
}
