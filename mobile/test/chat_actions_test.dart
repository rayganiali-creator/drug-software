import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/pilot/portal.dart';
import 'package:medsmarter_mobile/pilot/session.dart';

class ChatSession extends PilotSession {
  final calls = <String>[];
  final wait = Completer<JsonMap>();
  final message = <String, dynamic>{
    'sender': 'me',
    'id': 1,
    'created': 100,
    'body': 'Original',
  };
  @override
  Future<JsonMap> call(String path, JsonMap data) async {
    calls.add(path);
    if (path == 'search')
      return {
        'people': [
          {'name': 'Support', 'role': 'admin', 'connected': true, 'id': 'peer'},
        ],
      };
    if (path == 'events') return wait.future;
    if (path == 'history')
      return {
        'messages': [message],
      };
    if (path == 'edit_message') message['body'] = data['text'];
    if (path == 'delete_message') message['deleted'] = true;
    return {};
  }
}

void main() {
  testWidgets('like, edit and delete own message on phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = ChatSession()
      ..user = {'id': 'me', 'role': 'patient', 'name': 'Test'};
    await tester.pumpWidget(
      MaterialApp(home: PilotPortal(s, 'patient', support: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Support'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Like'));
    await tester.pumpAndSettle();
    expect(s.calls, contains('react'));
    for (final edit in [true, false]) {
      await tester.tap(find.byIcon(Icons.more_horiz_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(edit ? 'Edit message' : 'Delete for both'));
      await tester.pumpAndSettle();
      if (edit) await tester.enterText(find.byType(TextFormField), 'Updated');
      await tester.tap(find.text(edit ? 'Save' : 'Delete'));
      await tester.pumpAndSettle();
      expect(s.calls, contains(edit ? 'edit_message' : 'delete_message'));
    }
    expect(find.text('Message deleted'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    s.dispose();
  });
}
