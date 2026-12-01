import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/features/auth/local_account_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final palette in ['teal', 'blue', 'sage', 'plum']) {
    for (final dark in [false, true]) {
      for (final english in [false, true]) {
        testWidgets(
          'Patient appearance: $palette, dark=$dark, English=$english',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = const Size(360, 800);
            tester.platformDispatcher.textScaleFactorTestValue = 1.4;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            addTearDown(
              tester.platformDispatcher.clearTextScaleFactorTestValue,
            );
            SharedPreferences.setMockInitialValues({
              'local.profile': '{"name":"Sara","role":"patient"}',
              'local.palette': palette,
              'local.dark': dark,
              'local.english': english,
              'local.scale': 1.3,
              'local.medications': ['Example entry'],
            });
            final prefs = await SharedPreferences.getInstance();
            await tester.pumpWidget(LocalAccountApp(prefs: prefs));
            await tester.pumpAndSettle();

            if (!english) {
              final assistant = find.text('دستیار هوشمند');
              final context = tester.element(assistant);
              expect(Directionality.of(context), TextDirection.rtl);
              expect(
                Theme.of(context).brightness,
                dark ? Brightness.dark : Brightness.light,
              );
              expect(find.text('برنامه مصرف امروز'), findsOneWidget);
              await tester.tap(find.text('داروها'));
              await tester.pumpAndSettle();
              expect(find.text('فهرست داروهای شما'), findsOneWidget);
              expect(find.text('Example entry'), findsOneWidget);
              await tester.tap(assistant);
              await tester.pumpAndSettle();
              expect(find.text('دستیار متصل نیست'), findsOneWidget);
              await tester.tap(find.text('حساب'));
              await tester.pumpAndSettle();
              expect(find.text('med smarter'), findsOneWidget);
              // Rendering errors fail this test automatically.
              return;
            }

            final context = tester.element(
              find.byKey(const ValueKey('local-tab-0')),
            );
            expect(
              Theme.of(context).brightness,
              dark ? Brightness.dark : Brightness.light,
            );
            expect(
              Directionality.of(context),
              english ? TextDirection.ltr : TextDirection.rtl,
            );
            await tester.scrollUntilVisible(find.byType(CheckboxListTile), 100);
            await tester.pumpAndSettle();
            expect(find.byType(CheckboxListTile), findsOneWidget);
            expect(tester.takeException(), isNull);

            await tester.tap(find.byKey(const ValueKey('local-tab-1')));
            await tester.pumpAndSettle();
            expect(
              find.text(english ? 'Medication list' : 'فهرست داروها'),
              findsOneWidget,
            );
            await tester.tap(find.byKey(const ValueKey('local-tab-0')));
            await tester.pumpAndSettle();

            await tester.tap(find.byKey(const ValueKey('local-tab-3')));
            await tester.pumpAndSettle();
            expect(
              find.text(english ? 'AI assistant' : 'دستیار هوشمند'),
              findsWidgets,
            );
            await tester.tap(find.byKey(const ValueKey('local-tab-4')));
            await tester.pumpAndSettle();
            final link = find.byIcon(Icons.edit_note_outlined);
            await tester.scrollUntilVisible(link, 160);
            await tester.pumpAndSettle();
            await tester.tap(link);
            await tester.pumpAndSettle();
            expect(find.byType(TextField), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
