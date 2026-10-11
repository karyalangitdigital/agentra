import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';
import '../models/chat_session.dart';
import '../models/user_profile.dart';

class FirebaseService {
  static final FirebaseService _instance = FirebaseService._internal();
  factory FirebaseService() => _instance;
  FirebaseService._internal();

  bool _initialized = false;
  bool get isInitialized => _initialized;

  FirebaseAuth? _auth;
  FirebaseFirestore? _firestore;
  FirebaseStorage? _storage;

  FirebaseAuth get auth => _auth ?? FirebaseAuth.instance;
  FirebaseFirestore get firestore => _firestore ?? FirebaseFirestore.instance;
  FirebaseStorage get storage => _storage ?? FirebaseStorage.instance;

  User? get currentFirebaseUser => _auth?.currentUser;
  String? get currentUid => _auth?.currentUser?.uid;

  /// Initialize Firebase Core and services
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      _auth = FirebaseAuth.instance;
      _firestore = FirebaseFirestore.instance;
      _storage = FirebaseStorage.instance;

      // Enable offline persistence for Firestore
      try {
        _firestore!.settings = const Settings(
          persistenceEnabled: true,
          cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
        );
      } catch (e) {
        debugPrint('[FirebaseService] Firestore settings warning: $e');
      }

      _initialized = true;
      debugPrint('[FirebaseService] Firebase initialized successfully for project: ${DefaultFirebaseOptions.currentPlatform.projectId}');
    } catch (e) {
      debugPrint('[FirebaseService] Initialization error: $e');
    }
  }

  // ==========================================
  // 1. AUTHENTICATION SERVICE
  // ==========================================

  /// Register new user with Email and Password
  Future<UserCredential> registerWithEmail({
    required String email,
    required String password,
    required String name,
    String? phone,
  }) async {
    final cred = await auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    if (cred.user != null) {
      try {
        await cred.user!.updateDisplayName(name);
      } catch (_) {}
      
      // Save initial profile to Firestore
      try {
        final profile = UserProfile(
          id: cred.user!.uid,
          name: name,
          email: email.trim(),
          phoneNumber: phone,
          isGuest: false,
        );
        await syncUserProfile(profile);
      } catch (_) {}

      try {
        await updatePresence(true);
      } catch (_) {}
    }
    return cred;
  }

  /// Login with Email and Password
  Future<UserCredential> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final cred = await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    if (cred.user != null) {
      try {
        await updatePresence(true);
      } catch (_) {}
    }
    return cred;
  }

  /// Sign out user
  Future<void> signOut() async {
    try {
      await updatePresence(false);
      await auth.signOut();
    } catch (e) {
      debugPrint('[FirebaseService] SignOut error: $e');
    }
  }

  /// Send password reset email
  Future<void> sendPasswordReset(String email) async {
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  // ==========================================
  // 2. FIRESTORE - USER PROFILE
  // ==========================================

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) {
    return firestore.collection('users').doc(uid);
  }

  /// Sync UserProfile to Firestore
  Future<void> syncUserProfile(UserProfile profile) async {
    final uid = currentUid ?? (profile.id.isNotEmpty ? profile.id : null);
    if (uid == null || uid.isEmpty || profile.isGuest) return;

    try {
      final docRef = _userDoc(uid);
      final json = profile.toJson();
      json['id'] = uid;
      json['lastActive'] = FieldValue.serverTimestamp();
      await docRef.set(json, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirebaseService] syncUserProfile error: $e');
    }
  }

  /// Fetch UserProfile from Firestore
  Future<UserProfile?> fetchUserProfile([String? uid]) async {
    final targetUid = uid ?? currentUid;
    if (targetUid == null || targetUid.isEmpty) return null;

    try {
      final doc = await _userDoc(targetUid).get();
      if (!doc.exists || doc.data() == null) return null;
      final data = Map<String, dynamic>.from(doc.data()!);
      data['id'] = targetUid;
      return UserProfile.fromJson(data);
    } catch (e) {
      debugPrint('[FirebaseService] fetchUserProfile error: $e');
      return null;
    }
  }

  // ==========================================
  // 3. FIRESTORE - CHAT SESSIONS & MESSAGES
  // ==========================================

  /// Save or sync all chat sessions to Firestore
  Future<void> syncChatSessions(String userKey, List<ChatSession> sessions) async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return;

    try {
      final batch = firestore.batch();
      final sessionsCol = _userDoc(uid).collection('chat_sessions');

      for (final s in sessions) {
        final docRef = sessionsCol.doc(s.id);
        batch.set(docRef, {
          ...s.toJson(),
          'syncTimestamp': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      await batch.commit();
    } catch (e) {
      debugPrint('[FirebaseService] syncChatSessions error: $e');
    }
  }

  /// Sync specific session and its full message history
  Future<void> syncFullSession(String sessionId, ChatSession session) async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return;

    try {
      final sessionRef = _userDoc(uid).collection('chat_sessions').doc(sessionId);
      await sessionRef.set({
        ...session.toJson(),
        'lastSync': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirebaseService] syncFullSession error: $e');
    }
  }

  /// Fetch all chat sessions from Firestore
  Future<List<ChatSession>> fetchChatSessions() async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return [];

    try {
      final query = await _userDoc(uid)
          .collection('chat_sessions')
          .orderBy('lastUpdated', descending: true)
          .get();

      final list = <ChatSession>[];
      for (final doc in query.docs) {
        final data = Map<String, dynamic>.from(doc.data());
        data['id'] = data['id'] ?? doc.id;
        list.add(ChatSession.fromJson(data));
      }
      return list;
    } catch (e) {
      debugPrint('[FirebaseService] fetchChatSessions error: $e');
      return [];
    }
  }

  /// Delete a chat session from Firestore
  Future<void> deleteChatSession(String sessionId) async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return;

    try {
      await _userDoc(uid).collection('chat_sessions').doc(sessionId).delete();
    } catch (e) {
      debugPrint('[FirebaseService] deleteChatSession error: $e');
    }
  }

  // ==========================================
  // 4. FIRESTORE - AUTOMATIONS & FAVORITES
  // ==========================================

  /// Sync custom automations to Firestore
  Future<void> syncCustomAutomations(List<Map<String, dynamic>> automations) async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return;

    try {
      await _userDoc(uid).collection('metadata').doc('automations').set({
        'items': automations,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirebaseService] syncCustomAutomations error: $e');
    }
  }

  /// Fetch custom automations from Firestore
  Future<List<Map<String, dynamic>>> fetchCustomAutomations() async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return [];

    try {
      final doc = await _userDoc(uid).collection('metadata').doc('automations').get();
      if (!doc.exists || doc.data() == null) return [];
      final raw = doc.data()!['items'] as List<dynamic>? ?? [];
      return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      debugPrint('[FirebaseService] fetchCustomAutomations error: $e');
      return [];
    }
  }

  /// Sync favorite automations to Firestore
  Future<void> syncFavoriteAutomations(List<String> favorites) async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return;

    try {
      await _userDoc(uid).collection('metadata').doc('favorites').set({
        'ids': favorites,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirebaseService] syncFavoriteAutomations error: $e');
    }
  }

  /// Fetch favorite automations from Firestore
  Future<List<String>> fetchFavoriteAutomations() async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return [];

    try {
      final doc = await _userDoc(uid).collection('metadata').doc('favorites').get();
      if (!doc.exists || doc.data() == null) return [];
      final raw = doc.data()!['ids'] as List<dynamic>? ?? [];
      return raw.map((e) => e.toString()).toList();
    } catch (e) {
      debugPrint('[FirebaseService] fetchFavoriteAutomations error: $e');
      return [];
    }
  }

  // ==========================================
  // 5. FIRESTORE - GENERATED MEDIA VAULT
  // ==========================================

  /// Sync generated media items (Images, Music, etc.)
  Future<void> syncGeneratedMedia(List<Map<String, dynamic>> mediaList) async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return;

    try {
      await _userDoc(uid).collection('metadata').doc('generated_media').set({
        'items': mediaList,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirebaseService] syncGeneratedMedia error: $e');
    }
  }

  /// Fetch generated media items from Firestore
  Future<List<Map<String, dynamic>>> fetchGeneratedMedia() async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return [];

    try {
      final doc = await _userDoc(uid).collection('metadata').doc('generated_media').get();
      if (!doc.exists || doc.data() == null) return [];
      final raw = doc.data()!['items'] as List<dynamic>? ?? [];
      return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      debugPrint('[FirebaseService] fetchGeneratedMedia error: $e');
      return [];
    }
  }

  // ==========================================
  // 6. FIREBASE STORAGE - UPLOAD FILES & MEDIA
  // ==========================================

  /// Upload a local file to Firebase Cloud Storage and get permanent download URL
  Future<String?> uploadFile({
    required File file,
    required String folder,
    String? customFileName,
  }) async {
    final uid = currentUid ?? 'public';
    try {
      final fileName = customFileName ??
          '${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';
      final ref = storage.ref().child('users/$uid/$folder/$fileName');
      
      final uploadTask = await ref.putFile(file);
      final downloadUrl = await uploadTask.ref.getDownloadURL();
      return downloadUrl;
    } catch (e) {
      debugPrint('[FirebaseService] uploadFile error: $e');
      return null;
    }
  }

  // ==========================================
  // 7. USER PRESENCE & STATUS
  // ==========================================

  /// Update online presence in Firestore
  Future<void> updatePresence(bool isOnline) async {
    final uid = currentUid;
    if (uid == null || uid.isEmpty) return;

    try {
      await firestore.collection('users').doc(uid).set({
        'isOnline': isOnline,
        'lastActive': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      debugPrint('[FirebaseService] updatePresence error: $e');
    }
  }
}
