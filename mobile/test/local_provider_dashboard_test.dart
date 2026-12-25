import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/features/auth/local_account_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final role in ['physician', 'pharmacist', 'industry']) {
    testWidgets('$role home and patient tabs protect unconnected records', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'local.profile':
            '{"name":"آزمون","role":"$role","affiliation":"تخصص نمونه"}',
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(LocalAccountApp(prefs: prefs));
      await tester.pumpAndSettle();
      expect(find.text('آزمون'), findsOneWidget);
      expect(find.textContaining('تخصص نمونه'), findsOneWidget);
      expect(find.text('بیماران فعال'), findsOneWidget);
      await tester.tap(find.text('بیماران'));
      await tester.pumpAndSettle();
      expect(find.text('آزمون'), findsNothing);
      expect(find.text('بیماران فعال'), findsOneWidget);
      await tester.tap(find.text('بر اساس کد ملی'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      expect(find.text('هنوز بیمار مرتبطی وجود ندارد'), findsOneWidget);
    });
  }

  testWidgets('A conversation draft and its attachment are shown as unsent', (
    tester,
  ) async {
    const channel = MethodChannel('medsmarter/chat_documents');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'pick');
      return {'name': 'example.pdf', 'uri': 'content://documents/example'};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    SharedPreferences.setMockInitialValues({
      'local.profile': '{"name":"آزمون","role":"physician"}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(LocalAccountApp(prefs: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.text('گفت‌وگو'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داروسازان'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('پیوست سند'));
    await tester.pumpAndSettle();
    expect(find.text('example.pdf'), findsOneWidget);
    await tester.tap(find.byTooltip('حذف سند'));
    await tester.pumpAndSettle();
    expect(find.text('example.pdf'), findsNothing);
    await tester.tap(find.byTooltip('پیوست سند'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'یک پیش‌نویس آزمایشی');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('نگه‌داشتن پیش‌نویس'));
    await tester.pumpAndSettle();
    expect(find.text('یک پیش‌نویس آزمایشی'), findsOneWidget);
    expect(find.textContaining('پیش‌نویس · ارسال نشده'), findsOneWidget);
    expect(find.text('example.pdf'), findsOneWidget);
    expect(find.byTooltip('حذف سند'), findsNothing);
  });

  testWidgets('Chat backgrounds are saved independently by role', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local.profile': '{"name":"آزمون","role":"physician"}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(LocalAccountApp(prefs: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.text('گفت‌وگو'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('داروسازان'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('پس‌زمینهٔ گفت‌وگو'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('۶'));
    await tester.pumpAndSettle();
    expect(prefs.getString('chat.wallpaper.pharmacists'), 'plain');
    expect(prefs.getString('chat.wallpaper.support'), isNull);
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('تماس با پشتیبانی'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('پیوست سند'), findsOneWidget);
    await tester.tap(find.byTooltip('پس‌زمینهٔ گفت‌وگو'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('۵'));
    await tester.pumpAndSettle();
    expect(prefs.getString('chat.wallpaper.support'), 'waves');
    await tester.tap(find.byTooltip('پس‌زمینهٔ گفت‌وگو'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('۱۶'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('۱۶'));
    await tester.pumpAndSettle();
    expect(prefs.getString('chat.wallpaper.support'), 'plumCrescent');
    expect(prefs.getString('chat.wallpaper.pharmacists'), 'plain');
  });
}
