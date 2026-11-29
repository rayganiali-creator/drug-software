import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/features/auth/local_account_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final palette in ['teal', 'blue', 'sage', 'plum']) {
    for (final dark in [false, true]) {
      testWidgets('Patient appearance: $palette, dark=$dark', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 800);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({
          'local.profile': '{"name":"Sara","role":"patient"}',
          'local.palette': palette,
          'local.dark': dark,
          'local.english': !dark,
          'local.scale': 1.3,
          'local.medications': ['Example entry'],
        });
        final prefs = await SharedPreferences.getInstance();
        await tester.pumpWidget(LocalAccountApp(prefs: prefs));
        await tester.pumpAndSettle();

        final context = tester.element(find.byType(NavigationBar));
        expect(Theme.of(context).brightness, dark ? Brightness.dark : Brightness.light);
        expect(Directionality.of(context), dark ? TextDirection.rtl : TextDirection.ltr);
        expect(find.byType(CheckboxListTile), findsOneWidget);
        expect(tester.takeException(), isNull);

        for (final icon in [
          Icons.medication_outlined,
          Icons.person_outline,
          Icons.edit_note_outlined,
        ]) {
          final tab = find.descendant(
            of: find.byType(NavigationBar),
            matching: find.byIcon(icon),
          );
          await tester.tap(tab);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      });
    }
  }
}
