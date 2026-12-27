part of 'session.dart';

const _alerts = MethodChannel('medsmarter/dose_alerts');
Future<void> notification(String method, bool english) async {
  try {
    await _alerts.invokeMethod<void>(method, {'english': english});
  } on PlatformException {
    return;
  } on MissingPluginException {
    return;
  }
}

Future<JsonMap> snapshot(String uid, [String name = '']) async {
  final storage = await SharedPreferences.getInstance();
  final p = AccountPreferences(storage, uid);
  final days =
      p
          .getKeys()
          .where(
            (k) =>
                RegExp(r'^local\.(checkin|doses|taken)\.\d{4}-\d{2}-\d{2}$')
                    .hasMatch(k),
          )
          .toList()
        ..sort();
  return {
    'name': name,
    'journal': {for (final key in days) key: p.get(key)},
    if (storage.containsKey('pilot.record.$uid'))
      'clinical': jsonDecode(storage.getString('pilot.record.$uid')!),
    'medications': [
      for (final name in p.getStringList('local.medications') ?? <String>[])
        {
          'drug': name,
          'details': jsonEncode({
            for (final k in [
              'generic',
              'brand',
              'strength',
              'reason',
              'notes',
              'origin',
              'doseBegin',
              'muted',
              'doseForm',
              'doseAmount',
              'reminder',
              'doseMode',
              'doseInterval',
              'doseStart',
              'doseDays',
              'doseEnd',
              'doseAlerts',
            ])
              if (p.containsKey('local.$k.$name')) k: p.get('local.$k.$name'),
          }),
        },
    ],
    'history': [
      for (final key in days.reversed)
        if (key.startsWith('local.doses.'))
          ...doseHistory(
            p,
            key.substring(12),
          ).map((v) => '${key.substring(12)} · $v')
        else if (key.startsWith('local.taken.'))
          '${key.substring(12)} · ${p.get(key)}',
    ].join('\n'),
    'status': [
      for (final key in days.reversed)
        if (key.startsWith('local.checkin.'))
          '${key.substring(14)} · ${p.getString(key)}',
    ].join('\n'),
  };
}

String fingerprint(JsonMap data) => sha256
    .convert(utf8.encode(jsonEncode({...data}..remove('name'))))
    .toString();

Future<void> restoreCare(
  String uid,
  JsonMap data,
  SharedPreferences storage,
) async {
  final p = AccountPreferences(storage, uid);
  final meds = data['medications'] as List;
  final fields = <String, dynamic>{
    'local.medications': meds.map((m) => m['drug'] as String).toList(),
  };
  for (final m in meds) {
    final details = jsonDecode(m['details']) as JsonMap;
    for (final e in details.entries) {
      final v = e.value;
      final valid = switch (e.key) {
        'doseForm' ||
        'doseAmount' ||
        'doseMode' ||
        'generic' ||
        'brand' ||
        'strength' ||
        'reason' ||
        'notes' ||
        'origin' ||
        'doseBegin' ||
        'doseEnd' => v is String,
        'doseStart' || 'doseInterval' => v is int,
        'doseAlerts' => v is bool,
        'reminder' ||
        'muted' ||
        'doseDays' => v is List && v.every((x) => x is String),
        _ => false,
      };
      if (!valid) throw const PilotError(400);
      fields['local.${e.key}.${m["drug"]}'] = v;
    }
  }
  final journal = data['journal'] as JsonMap?;
  if (journal != null) {
    for (final e in journal.entries) {
      if (!RegExp(r'^local\.(checkin|taken|doses)\.\d{4}-\d{2}-\d{2}$')
          .hasMatch(e.key))
        throw const PilotError(400);
      fields[e.key] = e.value;
    }
  }
  final writes = <Future<bool>>[];
  for (final key in p.getKeys()) {
    if (!fields.containsKey(key) &&
        (RegExp(
              r'^local\.(generic|brand|strength|reason|notes|origin|doseBegin|muted|doseForm|doseAmount|doseMode|doseStart|doseEnd|doseInterval|doseDays|doseAlerts|reminder)\.',
            ).hasMatch(key) ||
            journal != null &&
                RegExp(r'^local\.(checkin|taken|doses)\.\d{4}-\d{2}-\d{2}$')
                    .hasMatch(key)))
      writes.add(p.remove(key));
  }
  for (final e in fields.entries) {
    final v = e.value;
    writes.add(switch (v) {
      String x => p.setString(e.key, x),
      bool x => p.setBool(e.key, x),
      int x => p.setInt(e.key, x),
      List x => p.setStringList(e.key, x.cast<String>().toList()),
      _ => throw const PilotError(400),
    });
  }
  final key = 'pilot.record.$uid';
  writes.add(
    data['clinical'] == null
        ? storage.remove(key)
        : storage.setString(key, jsonEncode(data['clinical'])),
  );
  if ((await Future.wait(writes)).contains(false)) throw const PilotError(500);
}

class CareMonitor {
  CareMonitor(this.s);
  final PilotSession s;
  final state = ValueNotifier<JsonMap?>(null);
  Timer? timer;
  bool sync = false, english = false;
  String seen = '';
  VoidCallback? onRestored;
  Timer? pending;
  void schedule() {
    if (!sync) return;
    pending?.cancel();
    pending = Timer(const Duration(seconds: 2), () => refresh());
  }

  int revision = 0;
  void stop() {
    revision++;
    timer?.cancel();
    sync = false;
    seen = '';
    pending?.cancel();
    state.value = null;
  }

  void start() {
    stop();
    if (![
      'patient',
      'physician',
      'pharmacist',
      'industry',
    ].contains(s.user?['role']))
      return;
    timer = Timer.periodic(const Duration(seconds: 30), (_) => refresh());
    unawaited(refresh());
  }

  Future<void> refresh({bool? useServer}) async {
    final n = ++revision;
    try {
      var result = await s.call('care', {});
      if (n != revision) return;
      sync =
          result['enabled'] == true &&
          s.user?['role'] == 'patient' &&
          result['base'] is String;
      if (sync) {
        final uid = s.user!['id'] as String;
        final name = s.user!['name'] as String;
        final storage = await SharedPreferences.getInstance();
        final prefs = AccountPreferences(storage, uid);
        final local = await snapshot(uid, name);
        if (n != revision) return;
        final stamp = fingerprint(local);
        final saved = prefs.getString('sync.saved');
        final base = result['base'];
        if (base != prefs.getString('sync.base')) {
          final remote = await s.call('restore_profile', {});
          if (n != revision) return;
          if (remote['base'] != base ||
              (useServer != null && state.value?['base'] != base))
            return refresh();
          final copy = remote['profile'] as JsonMap?;
          if (copy != null) {
            final empty =
                (local['medications'] as List).isEmpty &&
                local['clinical'] == null &&
                (local['journal'] as Map).isEmpty;
            if (useServer == null &&
                stamp != saved &&
                !(empty && saved == null) &&
                stamp != fingerprint(copy)) {
              state.value = {...result, 'conflict': true};
              return;
            }
            if (useServer != false) {
              if (stamp != fingerprint(await snapshot(uid, name)) ||
                  n != revision)
                return;
              await restoreCare(uid, copy, storage);
              if (n != revision) return;
              onRestored?.call();
              await prefs.setString(
                'sync.saved',
                fingerprint(await snapshot(uid, name)),
              );
              await prefs.setString('sync.base', base);
              if (n == revision) state.value = result;
              return;
            }
          }
        }
        if (stamp != saved || base != prefs.getString('sync.base')) {
          result = await s.call('sync', {'profile': local, 'base': base});
          if (n != revision) return;
          await prefs.setString('sync.saved', stamp);
          await prefs.setString('sync.base', result['base']);
        }
      }
      if (n != revision) return;
      state.value = result;
      final warnings = (result['alerts'] as List)
          .map((a) => [a['id'], a['text']])
          .toList();
      final current = jsonEncode(warnings);
      if (warnings.isNotEmpty && seen != current)
        unawaited(notification('clinical', english));
      seen = current;
    } catch (_) {
      if (n == revision) state.value = {'error': true};
    }
  }
}
