import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/pilot/portal.dart';
import 'package:medsmarter_mobile/pilot/session.dart';
import 'package:medsmarter_mobile/features/auth/local_care.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Client extends PilotSession {
  final log = <String>[];
  JsonMap last = {};
  bool fail = false;
  @override
  Future<JsonMap> call(String path, JsonMap data) async {
    log.add(path);
    if (path == 'search')
      return {
        'people': [
          {'name': 'Support', 'id': 'b', 'role': 'admin', 'connected': true},
        ],
      };
    if (path == 'history')
      return {
        'messages': [
          <String, dynamic>{
            'id': 1,
            'sender': 'a',
            'body': 'Hello',
            'created': 123,
            'deleted': false,
          },
        ],
      };
    if (path == 'events') return Completer<JsonMap>().future;
    last = data;
    if (fail) throw const PilotError(503);
    return {};
  }
}

void main() {
  testWidgets('reply by swipe, secondary click, menu and send guard', (
    t,
  ) async {
    final c = Client()
      ..user = {'name': 'Patient', 'role': 'patient', 'id': 'a'};
    await t.pumpWidget(
      MaterialApp(home: PilotPortal(c, 'patient', support: true)),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Support'));
    await t.pumpAndSettle();
    await t.drag(find.text('Hello'), const Offset(140, 0));
    await t.pumpAndSettle();
    expect(find.textContaining('↪'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close).last);
    await t.pumpAndSettle();
    await t.tap(find.text('Hello'), buttons: 2);
    await t.pumpAndSettle();
    expect(find.text('Reply'), findsOneWidget);
    await t.tap(find.text('Reply'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'thanks');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(c.log.where((e) => e == 'send').length, 1);
    expect(c.last['reply_to'], 1);
    await t.tap(find.byIcon(Icons.more_horiz_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit message'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(c.log.contains('edit_message'), false);
    await t.tap(find.byIcon(Icons.more_horiz_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('Edit message'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'changed');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(c.last['text'], 'changed');
    await t.tap(find.byIcon(Icons.more_horiz_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete for both'));
    await t.pumpAndSettle();
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(c.log.contains('delete_message'), false);
    await t.tap(find.byIcon(Icons.more_horiz_rounded));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete for both'));
    await t.pumpAndSettle();
    await t.tap(find.text('Delete'));
    await t.pumpAndSettle();
    expect(c.log.contains('delete_message'), true);
    c.fail = true;
    await t.enterText(find.byType(TextField).last, 'unsent');
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(
      t.widget<TextField>(find.byType(TextField).last).controller!.text,
      'unsent',
    );
    await t.pumpWidget(const SizedBox());
  });
  test('dates, muted times, removal and duplicate schedules', () async {
    SharedPreferences.setMockInitialValues({
      'local.medications': <String>['A'],
      'local.doseBegin.A': '2027-01-02',
      'local.doseEnd.A': '2027-01-02',
      'local.reminder.A': <String>['480', '480', '600'],
      'local.muted.A': <String>['600'],
    });
    final p = await SharedPreferences.getInstance();
    expect(doseMinutesOn(p, 'A', DateTime(2027, 1, 1)), isEmpty);
    expect(doseMinutesOn(p, 'A', DateTime(2027, 1, 2)), [480, 600]);
    final before = pendingAlerts(p, DateTime(2027, 1, 2, 6));
    expect(before.any((v) => v.contains('10:30')), false);
    expect(before, isNotEmpty);
    await p.setStringList('local.medications', []);
    expect(pendingAlerts(p, DateTime(2027, 1, 2, 6)), isEmpty);
  });
}
