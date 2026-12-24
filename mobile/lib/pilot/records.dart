import 'dart:convert';
import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../api/records_client.dart';
import 'session.dart';

/// The pilot owns only this local patient record. Never infer a .NET patient ID.
class PilotRecords extends RecordsClient {
  PilotRecords(this.session) : owner = session.user, super(null);
  final PilotSession session;
  final Json? owner;
  void guard() {
    if (owner == null || session.user != owner || owner!['role'] != 'patient')
      throw const RecordsException(RecordsErrorKind.unauthorized);
  }

  String get key => 'pilot.record.${owner!['id']}';
  Future<Json> read({bool create = false}) async {
    final p = await SharedPreferences.getInstance();
    guard();
    final value = p.getString(key);
    if (value == null && !create)
      throw const RecordsException(RecordsErrorKind.notFound);
    return value == null
        ? {'Conditions': [], 'Allergies': [], 'Symptoms': []}
        : jsonDecode(value) as Json;
  }

  Future<Json> save(Json data) async {
    final p = await SharedPreferences.getInstance();
    guard();
    if (!await p.setString(key, jsonEncode(data)))
      throw const RecordsException(RecordsErrorKind.server);
    if (session.user == owner && session.monitor.sync)
      unawaited(session.monitor.refresh());
    return data;
  }

  @override
  Future<Json> ensureOwn() async => save(await read(create: true));
  @override
  Future<Json> profile() async => read();
  @override
  Future<List<Json>> freshness() async {
    final d = await read();
    return [
      for (final k in d.keys)
        {
          'category': k,
          'recordCount': d[k].length,
          'neverRecorded': d[k].isEmpty,
        },
    ];
  }

  Future<List<Json>> list(String k) async =>
      ((await read())[k] as List).cast<Json>();
  Future<Json> add(String k, Json row) async {
    final d = await read();
    if (d[k].length >= 50 || row.values.first.toString().length > 200)
      throw const RecordsException(RecordsErrorKind.invalid);
    row['id'] = DateTime.now().microsecondsSinceEpoch.toString();
    d[k].add(row);
    await save(d);
    return row;
  }

  Future<void> remove(String k, String id) async {
    final d = await read();
    (d[k] as List).removeWhere((e) => e['id'] == id);
    await save(d);
  }

  @override
  Future<List<Json>> conditions() => list('Conditions');
  @override
  Future<List<Json>> allergies() => list('Allergies');
  @override
  Future<List<Json>> symptoms() => list('Symptoms');
  @override
  Future<Json> addCondition(String name, String status) =>
      add('Conditions', {'name': name, 'status': status});
  @override
  Future<Json> addAllergy(String substance, String severity) =>
      add('Allergies', {'substance': substance, 'severity': severity});
  @override
  Future<Json> addSymptom(String text, String severity) =>
      add('Symptoms', {'text': text, 'severity': severity});
  @override
  Future<void> removeCondition(String id) => remove('Conditions', id);
  @override
  Future<void> removeAllergy(String id) => remove('Allergies', id);
}
