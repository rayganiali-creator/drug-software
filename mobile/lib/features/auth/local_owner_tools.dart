import '../../ui/field_frame.dart';
import '../../ui/care_art.dart';

import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _codeKey = 'local.ownerPreview.code';
const supportDraftKey = 'local.support.draft';

Future<bool> unlockLocalOwner(
  BuildContext context,
  SharedPreferences? prefs,
) async {
  if (prefs == null) return false;
  return await showDialog<bool>(
        context: context,
        builder: (_) => _OwnerCodeDialog(prefs: prefs),
      ) ??
      false;
}

class _OwnerCodeDialog extends StatefulWidget {
  const _OwnerCodeDialog({required this.prefs});
  final SharedPreferences prefs;

  @override
  State<_OwnerCodeDialog> createState() => _OwnerCodeDialogState();
}

class _OwnerCodeDialogState extends State<_OwnerCodeDialog> {
  final _code = TextEditingController();
  final _confirmation = TextEditingController();
  String? _error;
  bool _busy = false;
  bool get _setup => !widget.prefs.containsKey(_codeKey);

  @override
  void dispose() {
    _code.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  String _digest(String salt, String code) {
    final hmac = Hmac(sha256, utf8.encode(code));
    List<int> bytes = utf8.encode(salt);
    for (var i = 0; i < 16000; i++) {
      bytes = hmac.convert(bytes).bytes;
    }
    return base64Url.encode(bytes);
  }

  Future<void> _submit() async {
    if (_busy) return;
    final code = _code.text;
    if (_setup && (code.length < 8 || code != _confirmation.text)) {
      setState(
        () => _error = _t(
          'Use at least eight characters and repeat the same code.',
          'کدی با دست‌کم هشت نویسه انتخاب و همان را دوباره وارد کنید.',
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final prefs = widget.prefs;
      final stored = prefs.getString(_codeKey);
      if (stored == null) {
        final random = Random.secure();
        final salt = base64Url.encode(
          List.generate(24, (_) => random.nextInt(256)),
        );
        if (!await prefs.setString(_codeKey, '$salt:${_digest(salt, code)}')) {
          if (mounted)
            setState(
              () => _error = _t('Could not save the code.', 'کد ذخیره نشد.'),
            );
          return;
        }
      } else {
        final parts = stored.split(':');
        if (parts.length != 2 || _digest(parts[0], code) != parts[1]) {
          await Future<void>.delayed(const Duration(milliseconds: 850));
          if (mounted)
            setState(
              () => _error = _t(
                'The code is incorrect.',
                'کد واردشده درست نیست.',
              ),
            );
          return;
        }
      }
      if (mounted) Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _t(String en, String fa) =>
      Directionality.of(context) == TextDirection.rtl ? fa : en;

  @override
  Widget build(BuildContext context) => AlertDialog(
    icon: const Center(child: CareArt(Motif.key, width: 76)),
    title: Text(
      _setup
          ? _t('Set a local test code', 'ساخت کد آزمایشی مدیر')
          : _t('Local owner preview', 'ورود آزمایشی مدیر'),
    ),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_setup)
            Text(
              _t(
                'This code unlocks the test panel on this device only.',
                'این کد فقط پنل آزمایشی همین دستگاه را باز می‌کند.',
              ),
            ),
          FieldFrame(
            label: _t('Test code', 'کد آزمایشی'),
            child: TextField(
              controller: _code,
              autofocus: true,
              obscureText: true,
              maxLength: 64,
              enableSuggestions: false,
              autocorrect: false,
              enabled: !_busy,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.lock_outline),
              ),
            ),
          ),
          if (_setup)
            FieldFrame(
              label: _t('Repeat code', 'تکرار کد'),
              child: TextField(
                controller: _confirmation,
                obscureText: true,
                maxLength: 64,
                enableSuggestions: false,
                autocorrect: false,
                enabled: !_busy,
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                ),
              ),
            ),
          if (_error case final String error)
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _busy ? null : () => Navigator.of(context).pop(false),
        child: Text(_t('Cancel', 'انصراف')),
      ),
      FilledButton(
        onPressed: _busy ? null : _submit,
        child: Text(_t('Open panel', 'باز کردن پنل')),
      ),
    ],
  );
}

class SupportDraftScreen extends StatefulWidget {
  const SupportDraftScreen({super.key, required this.prefs, this.initialText});
  final SharedPreferences? prefs;
  final String? initialText;

  @override
  State<SupportDraftScreen> createState() => _SupportDraftScreenState();
}

class _SupportDraftScreenState extends State<SupportDraftScreen> {
  static const _channel = MethodChannel('medsmarter/support');
  late final _draft = TextEditingController(
    text: widget.initialText ?? widget.prefs?.getString(supportDraftKey),
  );
  bool _busy = false;
  String? _status;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  String _t(String en, String fa) =>
      Directionality.of(context) == TextDirection.rtl ? fa : en;

  Future<void> _submit({required bool share}) async {
    final text = _draft.text.trim();
    if (text.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final saved =
          await widget.prefs?.setString(supportDraftKey, text) ?? false;
      if (!mounted) return;
      final localStatus = saved
          ? _t(
              'Draft saved on this device.',
              'پیش‌نویس روی همین دستگاه ذخیره شد.',
            )
          : _t('The draft could not be saved.', 'ذخیرهٔ پیش‌نویس انجام نشد.');
      if (!share) {
        setState(() => _status = localStatus);
        return;
      }
      try {
        await _channel.invokeMethod<void>('share', text);
        if (mounted)
          setState(
            () => _status = _t(
              'Choose the support contact in the sharing app.',
              'گیرندهٔ پشتیبانی را در برنامه‌ای که برای اشتراک انتخاب می‌کنید مشخص کنید.',
            ),
          );
      } on MissingPluginException {
        if (mounted) await _copy(text);
      } on PlatformException {
        if (mounted) await _copy(text);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted)
      setState(
        () => _status = _t(
          'Copied for sharing.',
          'متن برای اشتراک‌گذاری کپی شد.',
        ),
      );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t('Contact support', 'تماس با پشتیبانی'))),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Center(child: CareArt(Motif.support, width: 110)),
        Text(
          _t(
            'Write a suggestion, complaint or bug report. To send it, share it with the developers using a messaging app or email.',
            'پیام خود را بنویسید. برای ارسال به پشتیبانی، آن را از طریق ایمیل یا پیام‌رسان به اشتراک بگذارید.',
          ),
        ),
        const SizedBox(height: 16),
        FieldFrame(
          label: _t('Your feedback', 'متن پیام شما'),
          child: TextField(
            controller: _draft,
            minLines: 4,
            maxLines: 10,
            maxLength: 3000,
            enabled: !_busy,
            onChanged: (_) => setState(() => _status = null),
            decoration: InputDecoration(
              alignLabelWithHint: true,
              floatingLabelBehavior: FloatingLabelBehavior.always,
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy || _draft.text.trim().isEmpty
              ? null
              : () => _submit(share: true),
          icon: const Icon(Icons.share_outlined),
          label: Text(_t('Share with support', 'اشتراک‌گذاری با پشتیبانی')),
        ),
        OutlinedButton(
          onPressed: _busy || _draft.text.trim().isEmpty
              ? null
              : () => _submit(share: false),
          child: Text(_t('Save draft', 'ذخیرهٔ پیش‌نویس')),
        ),
        if (_status case final String status) Text(status),
      ],
    ),
  );
}
