import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'core/constants/supabase_constants.dart';
import 'core/services/supabase_service.dart';
import 'core/services/vocab_sync_service.dart';
import 'core/services/tts_service.dart';
import 'features/onboarding/views/splash_screen.dart';
import 'features/auth/views/login_screen.dart';
import 'features/home/views/main_screen.dart';
import 'core/widgets/auth_sync_listener.dart';
import 'core/widgets/global_chat_overlay.dart';
import 'core/widgets/app_inactivity_guard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await VocabSyncService.instance.init();
  await TtsService.instance.initPreferences();

  final service = SupabaseService.instance;
  if (service.isConfigured) {
    try {
      await Supabase.initialize(
        url: SupabaseConstants.url,
        publishableKey: SupabaseConstants.anonKey,
      );
      debugPrint('Supabase initialized successfully!');
    } catch (e) {
      debugPrint('Supabase initialization failed: $e');
    }
  } else {
    debugPrint(
      'Supabase is not configured yet. Falling back to local offline mode.',
    );
  }

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const ProviderScope(child: MyApp()));
}

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthSyncListener(
      onSessionInvalidated: () =>
          rootNavigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
            (_) => false,
          ),
      onSessionRestored: () =>
          rootNavigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute<void>(builder: (_) => const MainScreen()),
            (_) => false,
          ),
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        title: 'App HocZiTa',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        builder: (context, child) {
          return AppInactivityGuard(
            child: GlobalChatOverlay(child: child ?? const SizedBox.shrink()),
          );
        },
        home: const SplashScreen(),
      ),
    );
  }
}
