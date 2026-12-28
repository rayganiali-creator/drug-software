import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/medsmarter_ui.dart';
import 'package:medsmarter_mobile/pilot/safety.dart';
import 'package:medsmarter_mobile/pilot/session.dart';

class SafetyFixture extends PilotSession {
  @override
  Future<JsonMap> call(String path, JsonMap data) async => {
    'interaction': 'alert',
    'status': 'test',
    'findings': [],
    'peers': [],
    'alerts': [],
    'doses': [],
  };
}

void main() {
  testWidgets('Inline safety and per medication actions on mobile', (t) async {
    t.view.physicalSize = const Size(375, 812);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    final session = SafetyFixture()..user = {'id': 'test', 'role': 'patient'};
    int? action;
    await t.pumpWidget(
      MaterialApp(
        theme: MedSmarterTheme.lightTheme(),
        home: MedicationsListScreen(
          medications: const [
            MedicationItem(
              id: '1',
              name: 'وارفارین',
              form: MedicationForm.tablet,
              doseAmount: '1',
              times: [],
              repeatRule: '',
              reminderEnabled: false,
            ),
          ],
          onManage: (m, i) => action = i,
          onAddMedicationTap: () {},
          onSelectMedication: (_) {},
          safety: SafetyPage(session, inline: true, onHistory: () {}),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('تداخل یافت شد'), findsOneWidget);
    expect(find.text('ارسال خودکار هشدار'), findsOneWidget);
    for (final name in [
      'ویرایش نام و دوز',
      'برنامه مصرف',
      'قطع مصرف',
    ].indexed) {
      final menu = find.byTooltip('گزینه‌های دارو');
      await t.ensureVisible(menu);
      await t.pumpAndSettle();
      await t.tap(menu);
      await t.pumpAndSettle();
      await t.tap(find.text(name.$2).last);
      await t.pumpAndSettle();
      expect(action, name.$1);
    }
    await t.pumpWidget(const SizedBox());
  });
}
