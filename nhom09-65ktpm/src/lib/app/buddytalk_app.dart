import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_mode_controller.dart';
import '../features/auth_profile/presentation/providers/auth_provider.dart';
import '../features/chat/presentation/providers/chat_provider.dart';
import '../features/conversation_topics/presentation/providers/topics_provider.dart';
import '../features/dashboard/presentation/providers/dashboard_provider.dart';
import '../features/notifications/presentation/providers/notification_provider.dart';
import '../features/vocab_notebook/presentation/providers/vocab_provider.dart';
import 'router/app_router.dart';

class BuddyTalkApp extends StatelessWidget {
  const BuddyTalkApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeModeController>().themeMode;

    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
        ),
        ChangeNotifierProvider<ChatProvider>(
          create: (_) => ChatProvider(),
        ),
        ChangeNotifierProvider<TopicsProvider>(
          create: (_) => TopicsProvider(),
        ),
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => DashboardProvider(),
        ),
        ChangeNotifierProvider<NotificationProvider>(
          create: (_) => NotificationProvider(),
        ),
        ChangeNotifierProxyProvider<AuthProvider, VocabProvider>(
          create: (_) => VocabProvider(),
          update: (_, auth, vocab) {
            final provider = vocab ?? VocabProvider();
            provider.bindUser(auth.currentProfile?.userId);
            return provider;
          },
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        initialRoute: AppRouter.initialRoute,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
