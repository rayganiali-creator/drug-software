import '../features/auth/account_preferences.dart';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/local_care.dart';

import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

part 'monitor.dart';

const pilotOrigin = String.fromEnvironment('PILOT_ORIGIN');
const hasPilot = pilotOrigin != '';
typedef JsonMap = Map<String, dynamic>;

class PilotError implements Exception {
  const PilotError(this.status);
  final int status;
}

class PilotSession extends ChangeNotifier {
  PilotSession({
    this.origin = pilotOrigin,
    http.Client? client,
    this.remember = false,
  }) : _client = client ?? http.Client();
  final String origin;
  final bool remember;
  static const _webSession = 'same-origin-cookie';
  static const _storage = MethodChannel('medsmarter/pilot_session');
  bool restoring = false;

  Future<void> restore() async {
    if (!remember) return;
    final id = _generation;
    restoring = true;
    try {
      final token = kIsWeb
          ? _webSession
          : await _storage.invokeMethod<String>('read', origin);
      if (token == null || id != _generation) return;
      final result = await _request('session', {}, token);
      if (id != _generation) return;
      _token = token;
      user = result['user'] as JsonMap;
      monitor.start();
    } on PilotError catch (error) {
      if (error.status == 401 && id == _generation) await _clearStored();
    } on Exception {
      // A temporary connection failure leaves the remembered session intact.
    } finally {
      if (id == _generation) {
        restoring = false;
        notifyListeners();
      }
    }
  }

  Future<void> _clearStored() async {
    if (!remember || kIsWeb) return;
    try {
      await _storage.invokeMethod<void>('clear');
    } on Exception {
      // The server also revokes the token during sign-out.
    }
  }

  late final monitor = CareMonitor(this);
  final http.Client _client;
  String? _token;
  JsonMap? user;
  int _generation = 0;
  Timer? _expiry;
  Timer? _idle;
  AppLifecycleListener? _lifecycle;
  void _pause() {
    _idle?.cancel();
    _idle = Timer(const Duration(minutes: 5), () => logout(automatic: true));
  }

  final drafts = <String, String>{};
  String currentChat = '';
  final answers = <String>[];
  final evidence = <Map<String, dynamic>>[];

  Future<JsonMap> _request(String path, JsonMap data, String? token) async {
    final base = Uri.parse(origin);
    if (base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasQuery ||
        base.hasFragment ||
        base.port != 443 ||
        !['', '/'].contains(base.path))
      throw const PilotError(503);
    final req = http.Request('POST', base.resolve('/v1/$path'))
      ..followRedirects = false
      ..headers['Content-Type'] = 'application/json'
      ..bodyBytes = utf8.encode(jsonEncode(data));
    if (token != null && token != _webSession)
      req.headers['Authorization'] = 'Bearer $token';
    final res = await _client.send(req).timeout(Duration(seconds: path == 'ask' ? 170 : 32));
    final bytes = <int>[];
    await for (final part in res.stream.timeout(const Duration(seconds: 10))) {
      if (bytes.length + part.length > 300000) throw const PilotError(502);
      bytes.addAll(part);
    }
    if (res.statusCode != 200) throw PilotError(res.statusCode);
    return jsonDecode(utf8.decode(bytes)) as JsonMap;
  }

  Future<void> register(
    String phone,
    String password,
    String role,
    String name,
  ) async {
    await _request('register', {
      'phone': phone,
      'code': password,
      'role': role,
      'name': name,
    }, null);
    await login(phone, password, role);
  }

  Future<void> login(String phone, String code, String? role) async {
    final id = ++_generation;
    final result = await _request('login', {
      'phone': phone,
      'code': code,
      if (role != null) 'role': role,
      if (kIsWeb && remember) 'browser_session': true,
    }, null);
    if (id != _generation) return;
    if (role != null && result['user']['role'] != role)
      throw const PilotError(403);
    drafts.clear();
    currentChat = '';
    answers.clear();
    evidence.clear();
    _token = kIsWeb && remember ? _webSession : result['token'] as String;
    user = result['user'] as JsonMap;
    if (remember && !kIsWeb) {
      try {
        await _storage.invokeMethod<void>('write', {
          'origin': origin,
          'token': _token,
        });
      } on Exception {
        // The current session can still be used on this device.
      }
      if (id != _generation) return;
    } else if (!remember) {
      _expiry?.cancel();
      _lifecycle ??= AppLifecycleListener(
        onPause: _pause,
        onResume: () => _idle?.cancel(),
      );
      _expiry = Timer(const Duration(hours: 8), () => logout(automatic: true));
    }
    monitor.start();
    notifyListeners();
  }

  Future<JsonMap> call(String path, JsonMap data) async {
    final token = _token;
    if (token == null) throw const PilotError(401);
    try {
      final result = await _request(path, data, token);
      if (_token != token) throw const PilotError(401);
      return result;
    } on PilotError catch (e) {
      if (e.status == 401 && token == _token) logout();
      rethrow;
    }
  }

  Future<void> _revoke(String token) async {
    try {
      await _request('logout', {}, token);
    } catch (_) {
      /* Server expiry remains enforced. */
    }
  }

  Future<void> setAlerts(bool enabled, bool english) async {
    if (kIsWeb) return;
    final who = user;
    final response = await call('subscribe', {'enabled': enabled});
    if (user != who) return;
    await _alerts.invokeMethod('team', {
      'origin': origin,
      'key': response['key'] ?? '',
      'english': english,
    });
  }

  void logout({bool automatic = false}) {
    if (!automatic && ['physician', 'pharmacist'].contains(user?['role'])) {
      unawaited(notification('clearTeam', false));
      if (_token != null)
        unawaited(
          _request('subscribe', {
            'enabled': false,
          }, _token).then<void>((_) {}).catchError((Object _) {}),
        );
    }

    monitor.stop();
    final old = _token;
    _generation++;
    restoring = false;
    unawaited(_clearStored());
    _idle?.cancel();
    _expiry?.cancel();
    _token = null;
    user = null;
    drafts.clear();
    currentChat = '';
    answers.clear();
    evidence.clear();
    if (old != null) unawaited(_revoke(old));
    notifyListeners();
  }

  @override
  void dispose() {
    monitor.stop();
    monitor.state.dispose();
    _generation++;
    _idle?.cancel();
    _expiry?.cancel();
    _lifecycle?.dispose();
    _client.close();
    super.dispose();
  }
}
