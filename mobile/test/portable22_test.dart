import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/features/auth/local_account_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Desktop theme toggle persists and updates active route', (
    t,
  ) async {
    t.view.physicalSize = const Size(1366, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'local.profile': '{"name":"Sara","role":"patient"}',
    });
    final p = await SharedPreferences.getInstance();
    await t.pumpWidget(LocalAccountApp(prefs: p));
    await t.pumpAndSettle();
    for (final dark in [true, false]) {
      await t.tap(find.byKey(const ValueKey('theme-switch')));
      await t.pumpAndSettle();
      expect(p.getBool('local.dark'), dark);
      expect(
        Theme.of(t.element(find.byKey(const ValueKey('local-tab-0'))))
            .brightness,
        dark ? Brightness.dark : Brightness.light,
      );
    }
  });
}
