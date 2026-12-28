import 'package:buddytalk/app/buddytalk_app.dart';
import 'package:buddytalk/app/router/routes/index.dart';
import 'package:buddytalk/core/theme/theme_mode_controller.dart';
import 'package:buddytalk/features/auth_profile/presentation/providers/auth_provider.dart';
import 'package:buddytalk/features/auth_profile/presentation/screens/profile_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('defaults to system mode and persists the selected mode', () async {
    final controller = await ThemeModeController.load();

    expect(controller.themeMode, ThemeMode.system);

    await controller.setThemeMode(ThemeMode.dark);

    expect(controller.themeMode, ThemeMode.dark);
    expect(
      (await SharedPreferences.getInstance()).getString('theme_mode'),
      'dark',
    );
    expect((await ThemeModeController.load()).themeMode, ThemeMode.dark);
    controller.dispose();
  });

  testWidgets('profile lets the user choose dark mode', (tester) async {
    final themeController = await ThemeModeController.load();
    final authProvider = AuthProvider(autoRestore: false);
    addTearDown(themeController.dispose);
    addTearDown(authProvider.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeModeController>.value(
            value: themeController,
          ),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: const MaterialApp(home: ProfileTab()),
      ),
    );

    await tester.tap(find.text('Tối'));
    await tester.pumpAndSettle();

    expect(themeController.themeMode, ThemeMode.dark);
    expect(
      (await SharedPreferences.getInstance()).getString('theme_mode'),
      'dark',
    );
  });

  testWidgets('applies the selected mode to MaterialApp', (tester) async {
    final themeController = await ThemeModeController.load();
    addTearDown(themeController.dispose);
    registerAllRoutes();

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeModeController>.value(
        value: themeController,
        child: const BuddyTalkApp(),
      ),
    );
    await tester.pump();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );

    await themeController.setThemeMode(ThemeMode.dark);
    await tester.pump();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });
}
