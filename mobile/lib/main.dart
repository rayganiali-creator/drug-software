import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'config.dart';
import 'features/auth/local_account_app.dart';
import 'core/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SharedPreferences? prefs;
  try {
    prefs = await SharedPreferences.getInstance();
  } catch (_) {
    // Preferences are a convenience; the app works without them.
  }
  if (AppConfig.debugAutoSignIn == null && AppConfig.debugInitialRoute == null) {
    runApp(LocalAccountApp(prefs: prefs));
    return;
  }
  final controller = await AppController.create(
    prefs: prefs,
    initialAccountId: AppConfig.debugAutoSignIn,
  );
  runApp(
    MedSmarterApp(
      controller: controller,
      initialLocation: AppConfig.debugInitialRoute ?? '/home',
    ),
  );
}
