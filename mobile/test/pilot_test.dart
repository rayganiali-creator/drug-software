import 'package:medsmarter_mobile/pilot/records.dart';
import 'package:medsmarter_mobile/features/auth/local_care.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:medsmarter_mobile/pilot/session.dart';
import 'package:medsmarter_mobile/pilot/portal.dart';
import 'package:flutter/material.dart';

class LoopbackOverrides extends HttpOverrides {}

class DirectoryFixture extends PilotSession {
  DirectoryFixture() {
    user = {'id': '12345678', 'name': 'User', 'role': 'patient'};
  }
  @override
  Future<JsonMap> call(String path, JsonMap data) async {
    if (path == 'search')
      return {
        'people': [
          {'id': '87654321', 'name': 'Kian', 'role': 'pharmacist'},
        ],
      };
    return {'messages': [], 'more': false};
  }
}

void main() {
  test('late alert excludes recorded, disabled and expired doses', () async {
    SharedPreferences.setMockInitialValues({
      'local.medications': ['A', 'B', 'C'],
      'local.reminder.A': ['480'],
      'local.reminder.B': ['600'],
      'local.reminder.C': ['660'],
      'local.doseAlerts.B': false,
      'local.doseEnd.C': '2025-01-01',
    });
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime(2026, 1, 1, 8);
    expect(pendingAlerts(prefs, now).first, '2026-01-01 08:30');
    await prefs.setStringList('local.doses.2026-01-01', [
      'A:480\t08:00\t08:10',
    ]);
    expect(pendingAlerts(prefs, now).first, '2026-01-02 08:30');
  });

  test('HTTPS only', () async {
    final session = PilotSession(origin: 'http://invalid.test');
    addTearDown(session.dispose);
    await expectLater(
      session.login('x', 'y', 'admin'),
      throwsA(isA<PilotError>()),
    );
  });
  test('real loopback: login, discovery and bidirectional messages', () async {
    final service = await Process.start('python3', [
      '../pilot/loopback_test.py',
    ]);
    addTearDown(() {
      service.kill();
    });
    final line = await service.stdout
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .first
        .timeout(const Duration(seconds: 10));
    final args = jsonDecode(line);
    final network = HttpOverrides.runWithHttpOverrides(
      () => http.Client(),
      LoopbackOverrides(),
    );
    addTearDown(network.close);
    PilotSession make() => PilotSession(
      origin: 'https://demo.invalid',
      client: MockClient((request) async {
        final forwarded =
            http.Request(
                'POST',
                Uri.parse('http://127.0.0.1:${args[0]}${request.url.path}'),
              )
              ..headers.addAll(request.headers)
              ..bodyBytes = request.bodyBytes;
        final result = await http.Response.fromStream(
          await network.send(forwarded),
        );
        return result;
      }),
    );
    final patient = make(), pharmacy = make();
    addTearDown(patient.dispose);
    addTearDown(pharmacy.dispose);
    await patient.login('09000000001', args[1], 'patient');
    await pharmacy.login('09000000002', args[2], 'pharmacist');
    final found = await patient.call('search', {
      'role': 'pharmacist',
      'q': 'کیان',
    });
    final peer = found['people'].single['id'];
    expect(peer, pharmacy.user!['id']);
    SharedPreferences.setMockInitialValues({
      'local.profile': jsonEncode({'name': 'demo', 'role': 'patient'}),
      'local.medications': ['A'],
      'local.profilePhoto': 'secret',
      'local.checkin.2026-01-01': 'note',
    });
    await patient.call('consent', {'allow': true});
    final records = PilotRecords(patient);
    await records.ensureOwn();
    await records.addCondition('demo-condition', 'Active');
    await records.addAllergy('demo-allergy', 'Severe');
    await records.addSymptom('demo-symptom', 'Mild');
    expect((await snapshot('unrelated')).containsKey('clinical'), false);
    final copy = await snapshot(patient.user!['id']);
    expect(jsonEncode(copy), isNot(contains('secret')));
    await patient.call('sync', {'profile': copy});
    expect(
      (await patient.call('ask', {'question': 'پرونده سلامت من'}))['answer'],
      contains('demo-allergy (شدید)'),
    );
    await records.removeAllergy((await records.allergies()).single['id']);
    expect(await records.allergies(), isEmpty);
    await patient.call('share', {'peer': peer, 'allow': true});
    expect(
      (await pharmacy.call('care', {
        'patient': patient.user!['id'],
      }))['profile'],
      copy,
    );
    await patient.call('consent', {'allow': false});
    await expectLater(
      pharmacy.call('care', {'patient': patient.user!['id']}),
      throwsA(isA<PilotError>().having((e) => e.status, 'status', 403)),
    );

    for (final pair in [(patient, pharmacy), (pharmacy, patient)]) {
      await pair.$1.call('send', {
        'peer': pair.$2.user!['id'],
        'text': 'سلام',
        'nonce': 'message',
      });
      final data = await pair.$2.call('history', {'peer': pair.$1.user!['id']});
      expect(data['messages'].first['body'], 'سلام');
      expect(data['messages'].first['sender'], pair.$1.user!['id']);
    }
    await expectLater(
      (await patient.call('ask', {'question': 'test'}))['answer'],
      contains('No matching'),
    );
  }, skip: Platform.environment['PILOT_INTEGRATION'] != '1');
  testWidgets('user taps pharmacists, searches and opens a conversation', (
    tester,
  ) async {
    final s = DirectoryFixture();
    await tester.pumpWidget(MaterialApp(home: PilotPortal(s, 'patient')));
    await tester.tap(find.text('Pharmacists'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Kian');
    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kian').last);
    await tester.pumpAndSettle();
    expect(find.text('No messages yet'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
