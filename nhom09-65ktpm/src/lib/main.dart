import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';

import 'app/buddytalk_app.dart';
import 'app/router/routes/index.dart';
import 'core/network/firebase_config.dart';
import 'core/network/supabase_config.dart';
import 'core/theme/theme_mode_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  await FirebaseConfig.initialize();
  await SupabaseConfig.initialize();
  final themeController = await ThemeModeController.load();
  registerAllRoutes();
  runApp(
    ChangeNotifierProvider.value(
      value: themeController,
      child: const BuddyTalkApp(),
    ),
  );
}
