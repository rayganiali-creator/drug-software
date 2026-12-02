import 'package:flutter/material.dart';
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

  testWidgets('A conversation draft is shown as unsent', (tester) async {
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
    await tester.enterText(find.byType(TextField), 'یک پیش‌نویس آزمایشی');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('نگه‌داشتن پیش‌نویس'));
    await tester.pumpAndSettle();
    expect(find.text('یک پیش‌نویس آزمایشی'), findsOneWidget);
    expect(find.text('پیش‌نویس · ارسال نشده'), findsOneWidget);
  });
}
