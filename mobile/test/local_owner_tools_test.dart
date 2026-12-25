import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/features/auth/local_account_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Public registration offers only the four supported choices', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(LocalAccountApp(prefs: prefs));
    await tester.pumpAndSettle();
    final create = find.text('ساخت پروفایل روی گوشی');
    await tester.ensureVisible(create);
    await tester.tap(create);
    await tester.pumpAndSettle();

    expect(find.text('نوع حساب خود را انتخاب کنید'), findsOneWidget);
    for (final label in ['بیمار', 'پزشک', 'داروساز', 'صنعت']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('مدیر داروخانه'), findsNothing);
    expect(find.text('پژوهشگر'), findsNothing);
    expect(find.text('پنل آزمایشی مدیر'), findsNothing);
  });

  testWidgets('Owner preview requires hidden activation and the device code', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'local.isAdmin': true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(LocalAccountApp(prefs: prefs));
    await tester.pumpAndSettle();
    expect(find.textContaining('کد ادمین'), findsNothing);
    expect(find.text('پنل آزمایشی مدیر'), findsNothing);

    Future<void> unlock() async {
      for (var i = 0; i < 7; i++) {
        await tester.tap(find.text('AI medsmarter'));
      }
      await tester.pumpAndSettle();
    }

    await unlock();
    expect(find.text('ساخت کد آزمایشی مدیر'), findsOneWidget);
    final fields = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextField),
    );
    await tester.enterText(fields.first, 'owner-test-code');
    await tester.enterText(fields.last, 'owner-test-code');
    await tester.tap(find.text('باز کردن پنل'));
    await tester.pumpAndSettle();
    expect(find.text('پنل آزمایشی مدیر'), findsOneWidget);
    expect(
      prefs.getString('local.ownerPreview.code'),
      isNot(contains('owner-test-code')),
    );

    await tester.tap(find.text('قفل کردن پنل'));
    await tester.pumpAndSettle();
    await unlock();
    expect(find.text('ورود آزمایشی مدیر'), findsOneWidget);
    await tester.enterText(fields.first, 'wrong-code');
    await tester.tap(find.text('باز کردن پنل'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('کد واردشده درست نیست.'), findsOneWidget);
    expect(find.text('پنل آزمایشی مدیر'), findsNothing);
  });

  testWidgets('The hidden entry also works with an existing profile', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local.profile': '{"name":"Sara","role":"patient"}',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(LocalAccountApp(prefs: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حساب'));
    await tester.pumpAndSettle();
    for (var i = 0; i < 7; i++) {
      await tester.tap(find.text('AI medsmarter'));
    }
    await tester.pumpAndSettle();
    expect(find.text('ساخت کد آزمایشی مدیر'), findsOneWidget);
  });

  for (final role in ['patient', 'physician', 'pharmacist', 'industry']) {
    testWidgets('Support is available for $role and saves a local draft', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'local.profile': '{"name":"Sara","role":"$role"}',
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(LocalAccountApp(prefs: prefs));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حساب'));
      await tester.pumpAndSettle();
      final support = find.text('تماس با پشتیبانی');
      await tester.ensureVisible(support);
      await tester.tap(support);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'یک پیشنهاد');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('نگه‌داشتن پیش‌نویس'));
      await tester.pumpAndSettle();
      expect(prefs.getString('local.support.draft'), 'یک پیشنهاد');
      expect(find.text('پیش‌نویس روی همین دستگاه ذخیره شد.'), findsOneWidget);
    });
  }
}
