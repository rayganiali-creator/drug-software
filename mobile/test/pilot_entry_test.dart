import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/pilot/portal.dart';
import 'package:medsmarter_mobile/pilot/session.dart';

class RecordingSession extends PilotSession {
  String? asked;
  @override
  Future<JsonMap> call(String path, JsonMap data) async {
    if (path == 'assistant_history') return {'turns': []};
    if (path != 'ask') throw StateError(path);
    asked = data['question'] as String;
    return {'answer': 'Example answer with a reference'};
  }

  List<String?>? loginFields;
  List<String?>? newAccount;

  @override
  Future<void> login(String phone, String code, String? role) async {
    loginFields = [phone, code, role];
  }

  @override
  Future<void> register(
    String phone,
    String code,
    String role,
    String name, {
    String? certificateNumber,
  }) async {
    newAccount = [phone, code, role, name, certificateNumber];
  }
}

void main() {
  testWidgets('existing account enters with phone and password only', (
    tester,
  ) async {
    final session = RecordingSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: PilotLogin(session, null)));
    expect(find.text('Register'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .focusNode
          .hasFocus,
      isTrue,
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-phone')),
      '۰۹۰۰۰۰۰۰۰۰۱',
    );
    await tester.tap(find.byKey(const ValueKey('auth-password')));
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      'secure passphrase',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    expect(session.loginFields, ['09000000001', 'secure passphrase', null]);
  });

  testWidgets('registration collects credentials before choosing a role', (
    tester,
  ) async {
    final session = RecordingSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: PilotLogin(session, null)));
    await tester.tap(find.text('Register'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('auth-phone')),
      '09000000001',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-certificate')),
      '۱۲۳۴۵',
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-password')),
      'secure passphrase',
    );
    await tester.ensureVisible(find.text('Continue'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Example Name');
    await tester.tap(find.text('Account type'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Patient').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account and sign in'));
    expect(session.newAccount, [
      '09000000001',
      'secure passphrase',
      'patient',
      'Example Name',
      '12345',
    ]);
  });

  testWidgets('assistant composer sends through the session after consent', (
    tester,
  ) async {
    final session = RecordingSession()
      ..user = {'id': 'patient-1', 'name': 'User', 'role': 'patient'};
    addTearDown(session.dispose);
    await tester.pumpWidget(
      MaterialApp(home: PilotPortal(session, 'patient', ai: true)),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'What is an ECG?');
    final button = find.widgetWithIcon(IconButton, Icons.arrow_upward_rounded);
    expect(tester.widget<IconButton>(button).onPressed, isNull);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(session.asked, 'What is an ECG?');
    expect(find.text('Example answer with a reference'), findsOneWidget);
  });
}
