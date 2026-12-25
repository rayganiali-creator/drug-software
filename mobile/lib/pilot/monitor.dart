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

Future<JsonMap> snapshot([String? uid]) async {
  final p = await SharedPreferences.getInstance();
  final account = jsonDecode(p.getString('local.profile') ?? '{}');
  if (account['role'] != 'patient') throw const PilotError(403);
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
    'name': account['name'],
    if (uid != null && p.containsKey('pilot.record.$uid'))
      'clinical': jsonDecode(p.getString('pilot.record.$uid')!),
    'medications': [
      for (final name in p.getStringList('local.medications') ?? <String>[])
        {
          'drug': name,
          'details': jsonEncode({
            for (final k in [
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

class CareMonitor {
  CareMonitor(this.s);
  final PilotSession s;
  final state = ValueNotifier<JsonMap?>(null);
  Timer? timer;
  bool sync = false, english = false;
  String seen = '', last = '';
  int revision = 0;
  void stop() {
    revision++;
    timer?.cancel();
    sync = false;
    seen = '';
    last = '';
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

  Future<void> refresh() async {
    final n = ++revision;
    try {
      var result = await s.call('care', {});
      if (n != revision) return;
      if (sync && result['syncing'] == true) {
        final p = await snapshot(s.user?['id']);
        if (n != revision) return;
        final raw = jsonEncode(p);
        if (raw != last) {
          result = await s.call('sync', {'profile': p});
          if (n != revision) return;
          last = raw;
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
