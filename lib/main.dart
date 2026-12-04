import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'theme/app_theme.dart';
import 'services/in_app_notification_service.dart';
import 'services/storage_service.dart';
import 'services/firebase_service.dart';
import 'services/locale_service.dart';
import 'services/ai_cache_service.dart';
import 'models/user_profile.dart';
import 'screens/onboarding_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (Auth, Firestore, Storage, Realtime Database)
  await FirebaseService().initialize();

  // Initialize Smart AI Response Cache
  await AiCacheService().init();

  // Initialize In-App Notification Service
  await InAppNotificationService().init();
  
  // Check auth status
  final isLoggedIn = await StorageService().isLoggedIn();
  UserProfile? userProfile;
  if (isLoggedIn) {
    userProfile = await StorageService().loadProfile();
  }

  // Initialize LocaleService based on user's preference (default: Indonesia)
  if (userProfile != null && userProfile.preferredLanguage.isNotEmpty) {
    LocaleService().setLanguage(userProfile.preferredLanguage);
  } else {
    LocaleService().setLanguage('Indonesia');
  }

  // Enable edge-to-edge mode for transparent system nav bar & status bar
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Color(0x00000001),
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    ),
  );

  runApp(AgentraApp(isLoggedIn: isLoggedIn, userProfile: userProfile));
}

class AgentraApp extends StatelessWidget {
  final bool isLoggedIn;
  final UserProfile? userProfile;
  
  const AgentraApp({super.key, required this.isLoggedIn, this.userProfile});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.languageNotifier,
      builder: (context, currentLang, _) {
        return MaterialApp(
          navigatorKey: InAppNotificationService.navigatorKey,
          title: 'Agentra',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            overscroll: false,
            physics: const ClampingScrollPhysics(),
          ),
          home: isLoggedIn && userProfile != null
              ? HomeScreen(userProfile: userProfile!)
              : const OnboardingScreen(),
        );
      },
    );
  }
}
