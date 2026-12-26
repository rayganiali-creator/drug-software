import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:medsmarter_mobile/pilot/session.dart';

class Device extends PilotSession {
  JsonMap? remote;
  int version = 0;
  bool enabled = true;
  @override
  Future<JsonMap> call(String path, JsonMap data) async {
    if (path == 'restore_profile')
      return {'base': '$version', 'profile': remote};
    if (path == 'sync') {
      expect(data['base'], '$version');
      remote = data['profile'];
      version++;
    }
    return {'base': '$version', 'enabled': enabled, 'alerts': []};
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('private snapshots, second device, conflict and revoke', () async {
    SharedPreferences.setMockInitialValues({
      'local.medications': ['legacy'],
      'account.a.local.medications': ['A'],
      'account.b.local.medications': ['B'],
      'account.a.local.doseStart.A': 120,
      'account.a.local.reminder.A': ['08:00'],
      'account.a.local.taken.2026-01-01': ['A'],
      'account.a.local.checkin.2026-01-01': 'note',
      'account.a.local.profilePhoto': 'private',
    });
    final s = Device()..user = {'id': 'a', 'name': 'Test', 'role': 'patient'};
    addTearDown(s.dispose);
    final m = s.monitor;
    await m.refresh();
    expect(s.remote!['medications'].single['drug'], 'A');
    expect(s.remote.toString(), isNot(contains('private')));
    final storage = await SharedPreferences.getInstance();
    for (final key in storage.getKeys().where(
      (k) => k.startsWith('account.a.'),
    )) {
      await storage.remove(key);
    }
    await m.refresh();
    expect(storage.getInt('account.a.local.doseStart.A'), 120);
    expect(storage.getString('account.a.local.checkin.2026-01-01'), 'note');
    expect(storage.getStringList('account.b.local.medications'), ['B']);
    await storage.setStringList('account.a.local.medications', ['new']);
    s.remote = {...s.remote!, 'medications': []};
    s.version++;
    await m.refresh();
    expect(m.state.value?['conflict'], true);
    await m.refresh(useServer: true);
    expect(storage.getStringList('account.a.local.medications'), isEmpty);
    await storage.setStringList('account.a.local.medications', ['changed']);
    s.version++;
    await m.refresh();
    await m.refresh(useServer: false);
    expect(s.remote!['medications'].single['drug'], 'changed');
    s.enabled = false;
    await storage.setStringList('account.a.local.medications', ['offline']);
    await m.refresh();
    expect(s.remote!['medications'].single['drug'], 'changed');
  });
}
