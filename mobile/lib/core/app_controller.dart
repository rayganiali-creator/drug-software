// ignore_for_file: prefer_initializing_formals
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:http/http.dart' as http;

import '../api/api_session.dart';
import '../api/medication_client.dart';
import '../api/assistant_client.dart';
import '../api/safety_client.dart';
import '../api/records_client.dart';
import 'offline_queue.dart';
import '../auth/auth_controller.dart';
import '../config.dart';
import 'formatters.dart';
import 'l10n.dart';
import 'models.dart';
import 'services.dart';

/// App-wide state: language, theme mode, strings and services. Persisted preferences are
/// best-effort (a storage failure never blocks the UI).
class AppController extends ChangeNotifier {
  AppController({
    required this.strings,
    required this.data,
    required this.services,
    required this.auth,
    required this.api,
    Locale? locale,
    ThemeMode? themeMode,
    String? palette,
    double? fontScale,
    SharedPreferences? prefs,
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now,
       _locale = locale ?? const Locale('fa'),
       _themeMode = themeMode ?? ThemeMode.system,
       _palette = _normalizePalette(palette),
       _fontScale = _normalizeFontScale(fontScale),
       _prefs = prefs {
    auth.addListener(_syncApi);
    _syncApi();
    if (auth.accountId == null) offlineQueue.purgeStored(); // started signed out (expired or signed out earlier): nothing queued under a past session is kept
  }

  String? _apiAccount;

  /// Keeps the API session in step with the demo sign-in: a signed-in account gets a (dev-only) API session in the
  /// background, signing out forgets the tokens. Failure just leaves the API-backed screens in their "not connected" state.
  void _syncApi() {
    final account = auth.accountId;
    if (account == _apiAccount) return;
    _apiAccount = account;
    if (account == null) {
      api.clear();
      offlineQueue.clear(); // queued reports are removed with the session
      return;
    }
    api.login(account).then((_) {
      if (_apiAccount == account) notifyListeners();
    });
  }

  final AppStrings strings;
  final DemoData data;
  final AppServices services;

  /// Demo sign-in state (see AuthController). The router redirects on its changes.
  final AuthController auth;

  /// Authorised API access (token in memory only) and the medication reference client built on it.
  final ApiSession api;
  late final MedicationClient medications = MedicationClient(api);
  late final RecordsClient records = RecordsClient(api);
  late final OfflineQueue offlineQueue = OfflineQueue(
    prefs: _prefs,
    now: clock,
  );
  late final AssistantClient assistant = AssistantClient(api);
  late final SafetyClient safety = SafetyClient(api);
  final SharedPreferences? _prefs;

  /// Injectable clock so "next dose" and greetings are testable.
  final DateTime Function() clock;
  Locale _locale;
  ThemeMode _themeMode;
  String _palette;
  double _fontScale;

  static const fontScaleOptions = <double>[0.9, 1.0, 1.15, 1.3];
  static String _normalizePalette(String? value) =>
      const {
        'teal',
        'blue',
        'sage',
        'plum',
        'midnight',
        'charcoal',
        'honey',
        'nude',
      }.contains(value)
      ? value!
      : 'charcoal';
  static double _normalizeFontScale(double? value) =>
      value != null && fontScaleOptions.contains(value) ? value : 1.0;

  Locale get locale => _locale;
  ThemeMode get themeMode => _themeMode;
  String get palette => _palette;
  double get fontScale => _fontScale;
  Formatters get fmt => Formatters(_locale);
  TextDirection get textDirection =>
      _locale.languageCode == 'fa' ? TextDirection.rtl : TextDirection.ltr;

  String t(String key, [Map<String, Object>? params]) =>
      strings.t(_locale, key, params);
  String loc(Localized v) => v.of(_locale);

  void setLocale(Locale l) {
    _locale = l;
    _prefs?.setString('locale', l.languageCode);
    notifyListeners();
  }

  void setThemeMode(ThemeMode m) {
    _themeMode = m;
    _prefs?.setString('theme', m.name);
    notifyListeners();
  }

  void setPalette(String value) {
    final next = _normalizePalette(value);
    if (next == _palette) return;
    _palette = next;
    _prefs?.setString('palette', next);
    notifyListeners();
  }

  void setFontScale(double value) {
    final next = _normalizeFontScale(value);
    if (next == _fontScale) return;
    _fontScale = next;
    _prefs?.setDouble('fontScale', next);
    notifyListeners();
  }

  static Future<AppController> create({
    AssetBundle? bundle,
    SharedPreferences? prefs,
    AppServices Function(DemoData)? servicesBuilder,
    DateTime Function()? clock,
    String? initialAccountId,
    http.Client? httpClient,
  }) async {
    final b = bundle ?? rootBundle;
    final strings = await AppStrings.load(b);
    final raw = await b.loadString('assets/shared/demo-data.json');
    final data = DemoData(jsonDecode(raw) as Map<String, dynamic>);
    final lang = prefs?.getString('locale');
    final theme = prefs?.getString('theme');
    final palette = prefs?.getString('palette');
    final fontScale = prefs?.getDouble('fontScale');
    return AppController(
      strings: strings,
      data: data,
      services: servicesBuilder?.call(data) ?? MockServices(data, now: clock),
      clock: clock,
      api: ApiSession(baseUrl: AppConfig.apiBaseUrl, client: httpClient),
      auth: await AuthController.create(
        bundle: b,
        prefs: prefs,
        clock: clock,
        initialAccountId: initialAccountId,
      ),
      locale: lang == 'en' ? const Locale('en') : const Locale('fa'),
      themeMode:
          ThemeMode.values.where((m) => m.name == theme).firstOrNull ??
          ThemeMode.system,
      palette: palette,
      fontScale: fontScale,
      prefs: prefs,
    );
  }
}
