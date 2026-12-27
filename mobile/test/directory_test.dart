import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:medsmarter_mobile/pilot/portal.dart';
import 'package:medsmarter_mobile/pilot/session.dart';

class DirectoryFixture extends PilotSession {
  bool accepted = false, denied = false;
  final person = {'name': 'Doctor A', 'peer': 'doc', 'role': 'physician'};
  @override
  Future<JsonMap> call(String path, JsonMap data) async {
    if (path == 'requests') return {'incoming': ifEmpty()};
    if (path == 'inbox')
      return {
        'people': [
          if (accepted) {...person, 'id': 'doc'},
        ],
      };
    if (path == 'respond') accepted = data['accept'];
    if (path == 'reviews')
      return {
        'items': [
          if (accepted && !denied) {...person, 'status': 'pending'},
        ],
      };
    if (path == 'review_reply') denied = (data['fields'] as List).isEmpty;
    return {};
  }

  List ifEmpty() => accepted ? [] : [person];
}

void main() {
  testWidgets('patient accepts chat then declines chart independently', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = DirectoryFixture()
      ..user = {'name': 'Patient', 'role': 'patient', 'id': 'P'};
    await tester.pumpWidget(MaterialApp(home: PilotPortal(s, 'patient')));
    await tester.pumpAndSettle();
    expect(find.text('Patients'), findsNothing);
    expect(find.text('Doctors'), findsOneWidget);
    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text));
      await tester.pumpAndSettle();
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tap('Accept');
    expect(s.accepted, isTrue);
    await tap('Review request');
    expect(
      tester
          .widgetList<CheckboxListTile>(find.byType(CheckboxListTile))
          .every((x) => x.value == false),
      isTrue,
    );
    await tap('Decline');
    expect(s.denied, isTrue);
    expect(find.text('Doctor A'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
