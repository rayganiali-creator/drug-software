import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/design/theme.dart';
import 'package:medsmarter_mobile/features/auth/local_account_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Palette 2 is the default and every palette keeps its number across modes',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'local.profile': '{"name":"Sara","role":"patient"}',
        'local.english': true,
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(LocalAccountApp(prefs: prefs));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byKey(const ValueKey('local-tab-0'))))
            .brightness,
        Brightness.light,
      );
      await tester.tap(find.byKey(const ValueKey('local-tab-4')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      final chips = find.byType(ChoiceChip);
      expect(chips, findsNWidgets(4));
      expect(tester.widget<ChoiceChip>(chips.at(1)).selected, isTrue);
      final names = ['midnight', 'charcoal', 'honey', 'nude'];
      const backgrounds = [
        (Color(0xFFF7F8FB), Color(0xFF131624)),
        (Color(0xFFF2F6FC), Color(0xFF0B1527)),
        (Color(0xFFFAF6F0), Color(0xFF1B1410)),
        (Color(0xFFF5F0EA), Color(0xFF1C1918)),
      ];
      for (var index = 0; index < names.length; index++) {
        final chip = chips.at(index);
        expect(
          find.descendant(of: chip, matching: find.text('${index + 1}')),
          findsOneWidget,
        );
        for (final dark in [true, false]) {
          await tester.tap(find.byTooltip(dark ? 'Dark' : 'Light'));
          await tester.pumpAndSettle();
          if (!tester.widget<ChoiceChip>(chip).selected) {
            await tester.tap(chip);
            await tester.pumpAndSettle();
          }
          expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
          final palette = paletteFromName(names[index]);
          final background = dark
              ? backgrounds[index].$2
              : backgrounds[index].$1;
          expect(tester.element(chip).colors.background, background);
          expect(paletteColors(palette, dark).$1, background);
          expect(prefs.getBool('local.dark'), dark);
        }
        if (index != 1) expect(prefs.getString('local.palette'), names[index]);
      }
    },
  );

  testWidgets('Profile removal requires a one-second hold and confirmation', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local.profile': '{"name":"Sara","role":"patient"}',
      'local.english': true,
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(LocalAccountApp(prefs: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('local-tab-4')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();

    final target = find.text('Remove local profile');
    await tester.ensureVisible(target);
    expect(find.text('Hold for 1 second'), findsOneWidget);
    final shortHold = await tester.startGesture(tester.getCenter(target));
    await tester.pump(const Duration(milliseconds: 999));
    expect(find.byType(AlertDialog), findsNothing);
    await shortHold.up();
    await tester.pumpAndSettle();

    final hold = await tester.startGesture(tester.getCenter(target));
    await tester.pump(const Duration(seconds: 1));
    await hold.up();
    await tester.pumpAndSettle();
    expect(find.text('Remove local profile?'), findsOneWidget);
    expect(prefs.getString('local.profile'), isNotNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(prefs.getString('local.profile'), isNotNull);
  });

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
              expect(find.text('AI medsmarter'), findsOneWidget);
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
