import '../../ui/field_frame.dart';
import '../../ui/care_art.dart';
import '../../components/glass_surface.dart';

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../design/theme.dart';

String _t(BuildContext context, String en, String fa) =>
    context.isRtl ? fa : en;

const assistantServerKey = 'local.server.baseUrl';
const assistantSourceKey = 'local.assistant.source';
const assistantKnowledgeKey = 'local.assistant.knowledge';
const assistantTrainedAtKey = 'local.assistant.trainedAt';

const _maxKnowledge = 200000;
const _timeout = Duration(seconds: 12);

String? assistantServer(SharedPreferences? prefs) {
  final value = prefs?.getString(assistantServerKey);
  return value == null || value.trim().isEmpty ? null : value.trim();
}

String? assistantSource(SharedPreferences? prefs) {
  final value = prefs?.getString(assistantSourceKey);
  return value == null || value.trim().isEmpty ? null : value.trim();
}

String? assistantKnowledge(SharedPreferences? prefs) {
  final value = prefs?.getString(assistantKnowledgeKey);
  return value == null || value.trim().isEmpty ? null : value;
}

DateTime? assistantTrainedAt(SharedPreferences? prefs) =>
    DateTime.tryParse(prefs?.getString(assistantTrainedAtKey) ?? '');

String assistantSourceLabel(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null || uri.host.isEmpty) return url;
  final path = uri.path.isEmpty ? '' : uri.path;
  return '${uri.host}$path';
}

String _normaliseUrl(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return trimmed;
  return trimmed.contains('://') ? trimmed : 'https://$trimmed';
}

/// Checks that the address answers at all. Any HTTP answer below 500 counts as reachable, because a bare API root often replies 404.
Future<bool> testAssistantServer(String address) async {
  final url = _normaliseUrl(address);
  if (url.isEmpty) return false;
  try {
    final res = await http.get(Uri.parse(url)).timeout(_timeout);
    return res.statusCode < 500;
  } catch (_) {
    return false;
  }
}

/// Fetches the user's own source and stores its text as the assistant's knowledge.
/// Returns the stored text; throws [AssistantSourceException] with a key the screen translates.
Future<String> trainAssistant(SharedPreferences? prefs, String source) async {
  final url = _normaliseUrl(source);
  if (url.isEmpty) throw const AssistantSourceException('empty');
  final http.Response res;
  try {
    res = await http.get(Uri.parse(url)).timeout(_timeout);
  } catch (_) {
    throw const AssistantSourceException('unreachable');
  }
  if (res.statusCode < 200 || res.statusCode >= 300) {
    throw AssistantSourceException('status', res.statusCode);
  }
  final body = utf8.decode(res.bodyBytes, allowMalformed: true);
  final text = _readableText(body);
  if (text.trim().isEmpty) throw const AssistantSourceException('empty');
  final stored = text.length > _maxKnowledge
      ? text.substring(0, _maxKnowledge)
      : text;
  await prefs?.setString(assistantKnowledgeKey, stored);
  await prefs?.setString(assistantSourceKey, url);
  await prefs?.setString(
    assistantTrainedAtKey,
    DateTime.now().toIso8601String(),
  );
  return stored;
}

Future<void> disconnectAssistant(SharedPreferences? prefs) async {
  await prefs?.remove(assistantKnowledgeKey);
  await prefs?.remove(assistantSourceKey);
  await prefs?.remove(assistantTrainedAtKey);
}

/// Turns a fetched body into plain lines: JSON strings are collected, HTML is stripped, text is kept as-is.
String _readableText(String body) {
  final trimmed = body.trimLeft();
  if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
    try {
      final decoded = jsonDecode(body);
      final out = <String>[];
      _collectStrings(decoded, out);
      if (out.isNotEmpty) return out.join('\n');
    } catch (_) {}
  }
  return body
      .replaceAll(
        RegExp(r'<script[\s\S]*?</script>', caseSensitive: false),
        ' ',
      )
      .replaceAll(RegExp(r'<style[\s\S]*?</style>', caseSensitive: false), ' ')
      .replaceAll(RegExp(r'<[^>]+>'), '\n')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll(RegExp(r'\n\s*\n+'), '\n')
      .trim();
}

void _collectStrings(Object? value, List<String> out) {
  if (value is String) {
    final text = value.trim();
    if (text.length >= 3) out.add(text);
    return;
  }
  if (value is List) {
    for (final item in value) {
      _collectStrings(item, out);
    }
    return;
  }
  if (value is Map) {
    for (final entry in value.entries) {
      final key = '${entry.key}';
      if (key == 'id' || key == 'url' || key == 'href') continue;
      _collectStrings(entry.value, out);
    }
  }
}

String _fold(String value) => value
    .replaceAll('ي', 'ی')
    .replaceAll('ك', 'ک')
    .replaceAll('\u200c', ' ')
    .toLowerCase();

List<String> _terms(String question) =>
    _fold(question)
        .split(RegExp(r'[^\p{L}\p{N}]+', unicode: true))
        .where((term) => term.length >= 2)
        .toSet()
        .toList();

/// Picks the lines of the user's own source that best match the question, so every answer is traceable to that source.
String groundedReply(String knowledge, String question) {
  final terms = _terms(question);
  final lines = knowledge
      .split(RegExp(r'[\n\r]+'))
      .map((line) => line.trim())
      .where((line) => line.length >= 12)
      .toList();
  final scored = <(int, String)>[];
  for (final line in lines) {
    final folded = _fold(line);
    var score = 0;
    for (final term in terms) {
      if (folded.contains(term)) score += term.length;
    }
    if (score > 0) scored.add((score, line));
  }
  if (scored.isEmpty) {
    return 'در منبع متصل‌شدهٔ شما برای این پرسش پاسخی پیدا نشد. می‌توانید منبع دیگری را در «اتصال سرور و دستیار» وصل کنید یا از پزشک و داروساز بپرسید.';
  }
  scored.sort((a, b) => b.$1.compareTo(a.$1));
  final best = scored.take(3).map((entry) => entry.$2).toList();
  return best.join('\n\n');
}

class AssistantSourceException implements Exception {
  const AssistantSourceException(this.kind, [this.status]);
  final String kind;
  final int? status;
  @override
  String toString() => 'AssistantSourceException($kind)';
}

class AssistantConnectionScreen extends StatefulWidget {
  const AssistantConnectionScreen({super.key, required this.prefs});
  final SharedPreferences? prefs;

  @override
  State<AssistantConnectionScreen> createState() =>
      _AssistantConnectionScreenState();
}

class _AssistantConnectionScreenState extends State<AssistantConnectionScreen> {
  late final _server = TextEditingController(
    text: assistantServer(widget.prefs) ?? '',
  );
  late final _source = TextEditingController(
    text: assistantSource(widget.prefs) ?? '',
  );
  late String? _knowledge = assistantKnowledge(widget.prefs);
  late DateTime? _trainedAt = assistantTrainedAt(widget.prefs);
  bool _busy = false;

  @override
  void dispose() {
    _server.dispose();
    _source.dispose();
    super.dispose();
  }

  void _message(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _saveAddresses() async {
    final server = _server.text.trim();
    final source = _source.text.trim();
    if (server.isEmpty) {
      await widget.prefs?.remove(assistantServerKey);
    } else {
      await widget.prefs?.setString(assistantServerKey, server);
    }
    if (source.isEmpty) {
      await widget.prefs?.remove(assistantSourceKey);
    } else {
      await widget.prefs?.setString(assistantSourceKey, source);
    }
  }

  Future<void> _test() async {
    if (_busy) return;
    final address = _server.text.trim().isEmpty
        ? _source.text.trim()
        : _server.text.trim();
    if (address.isEmpty) {
      _message(
        _t(
          context,
          'Enter an address first.',
          'ابتدا نشانی سرور را وارد کنید.',
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final ok = await testAssistantServer(address);
      _message(
        ok
            ? _t(context, 'Server answered.', 'سرور پاسخ داد.')
            : _t(
                context,
                'Server did not answer. Check the address and the network.',
                'سرور پاسخ نداد. نشانی سرور و اتصال اینترنت را بررسی کنید.',
              ),
      );
      if (ok) await _saveAddresses();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _train() async {
    if (_busy) return;
    final source = _source.text.trim();
    if (source.isEmpty) {
      _message(
        _t(
          context,
          'Enter the address of your knowledge source.',
          'آدرس منبع آموزشی روی سرور خود را وارد کنید.',
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      await _saveAddresses();
      final text = await trainAssistant(widget.prefs, source);
      final lines = text
          .split(RegExp(r'[\n\r]+'))
          .where((line) => line.trim().length >= 12)
          .length;
      if (!mounted) return;
      setState(() {
        _knowledge = text;
        _trainedAt = assistantTrainedAt(widget.prefs);
      });
      _message(
        _t(
          context,
          'Assistant trained from your source ($lines entries).',
          'دستیار از منبع شما آموزش دید ($lines مورد).',
        ),
      );
    } on AssistantSourceException catch (error) {
      _message(switch (error.kind) {
        'status' => _t(
          context,
          'The source answered ${error.status}.',
          'منبع با کد ${error.status} پاسخ داد.',
        ),
        'empty' => _t(
          context,
          'The source is empty or not readable.',
          'منبع خالی است یا خوانده نشد.',
        ),
        _ => _t(
          context,
          'Could not reach the source.',
          'دسترسی به منبع ممکن نشد.',
        ),
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _disconnect() async {
    setState(() => _busy = true);
    try {
      await disconnectAssistant(widget.prefs);
      if (!mounted) return;
      setState(() {
        _knowledge = null;
        _trainedAt = null;
      });
      _message(
        _t(
          context,
          'Assistant disconnected from the source.',
          'اتصال دستیار به منبع قطع شد.',
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      toolbarHeight: 74,
      actions: const [
        Padding(
          padding: EdgeInsetsDirectional.only(end: 12),
          child: CareArt(Motif.robot, width: 66),
        ),
      ],
      title: Text(_t(context, 'Server and assistant', 'اتصال سرور و دستیار')),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _card(
          context,
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(
                _knowledge == null
                    ? Icons.link_off_outlined
                    : Icons.link_rounded,
                color: _knowledge == null
                    ? context.colors.textSecondary
                    : context.colors.onSuccessContainer,
              ),
              const SizedBox(height: 6),
              Text(
                _knowledge == null
                    ? _t(context, 'Not connected', 'متصل نیست')
                    : _t(
                        context,
                        'Connected to your source',
                        'متصل به منبع شما',
                      ),
                style: context.text.h3,
              ),
              const SizedBox(height: 6),
              Text(
                _knowledge == null
                    ? _t(
                        context,
                        'The assistant answers only after you connect a source from your own server.',
                        'دستیار فقط پس از اتصال یک منبع روی سرور خودِ شما پاسخ می‌دهد.',
                      )
                    : _t(
                        context,
                        'Every answer is taken from the source below; the app never invents content.',
                        'همهٔ پاسخ‌ها از منبع زیر استخراج می‌شوند و برنامه چیزی از خود نمی‌سازد.',
                      ),
                style: context.text.bodySmall,
              ),
              if (_trainedAt case final DateTime at) ...[
                const SizedBox(height: 6),
                Text(
                  _t(
                    context,
                    'Last training: ${MaterialLocalizations.of(context).formatShortDate(at)}',
                    'آخرین آموزش: ${MaterialLocalizations.of(context).formatShortDate(at)}',
                  ),
                  style: context.text.bodySmall,
                ),
              ],
            ],
          ),
          tint: _knowledge == null ? null : context.colors.successContainer,
        ),
        FieldFrame(
          label: _t(context, 'API / server address', 'نشانی API یا سرور'),
          child: TextField(
            controller: _server,
            enabled: !_busy,
            keyboardType: TextInputType.url,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.dns_outlined),

              hintText: 'https://api.example.com',
            ),
          ),
        ),
        const SizedBox(height: 12),
        FieldFrame(
          label: _t(
            context,
            'Knowledge source on your server',
            'نشانی منبع آموزشی روی سرور',
          ),
          child: TextField(
            controller: _source,
            enabled: !_busy,
            keyboardType: TextInputType.url,
            maxLines: 2,
            minLines: 1,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.menu_book_outlined),

              hintText: 'https://example.com/knowledge.json',
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _t(
            context,
            'The source may be JSON or plain text; each entry or line becomes a searchable item for the assistant.',
            'منبع می‌تواند JSON یا متن ساده باشد؛ هر مورد یا خط، یک بخش قابل جست‌وجو برای دستیار می‌شود.',
          ),
          style: context.text.bodySmall,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _busy ? null : _test,
                icon: const Icon(Icons.wifi_tethering),
                label: Text(_t(context, 'Test', 'تست اتصال')),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: _busy ? null : _train,
                icon: const Icon(Icons.link_rounded),
                label: Text(
                  _knowledge == null
                      ? _t(context, 'Connect and train', 'اتصال و آموزش')
                      : _t(context, 'Train again', 'آموزش دوباره'),
                ),
              ),
            ),
          ],
        ),
        if (_knowledge != null) ...[
          const SizedBox(height: 12),
          TextButton.icon(
            onPressed: _busy ? null : _disconnect,
            icon: const Icon(Icons.link_off),
            label: Text(_t(context, 'Disconnect', 'قطع اتصال')),
          ),
        ],
      ],
    ),
  );
}

Widget _card(BuildContext context, Widget child, {Color? tint}) => GlassCard(
  margin: const EdgeInsets.only(bottom: 14),
  color: tint ?? context.colors.surface,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(15),
    side: BorderSide(color: context.colors.border),
  ),
  child: Padding(padding: const EdgeInsets.all(14), child: child),
);
