import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/pilot/portal.dart';
import 'package:medsmarter_mobile/pilot/session.dart';

class RecordingSession extends PilotSession {
  List<String?>? loginFields;
  List<String>? newAccount;

  @override
  Future<void> login(String phone, String code, String? role) async {
    loginFields = [phone, code, role];
  }

  @override
  Future<void> register(
    String phone,
    String code,
    String role,
    String name,
  ) async {
    newAccount = [phone, code, role, name];
  }
}

void main() {
  testWidgets('existing account enters with phone and password only', (
    tester,
  ) async {
    final session = RecordingSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: PilotLogin(session, null)));
    expect(find.text('Create account'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '09000000001');
    await tester.enterText(find.byType(TextField).at(1), 'secure passphrase');
    await tester.tap(find.text('Sign in'));
    expect(session.loginFields, ['09000000001', 'secure passphrase', null]);
  });

  testWidgets('registration collects identity before credentials', (
    tester,
  ) async {
    final session = RecordingSession();
    addTearDown(session.dispose);
    await tester.pumpWidget(MaterialApp(home: PilotLogin(session, null)));
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Example Name');
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(0), '09000000001');
    await tester.enterText(find.byType(TextField).at(1), 'secure passphrase');
    await tester.tap(find.text('Create account'));
    expect(session.newAccount, [
      '09000000001',
      'secure passphrase',
      'patient',
      'Example Name',
    ]);
  });
}
