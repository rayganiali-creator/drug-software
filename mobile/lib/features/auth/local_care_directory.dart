import '../../components/glass_surface.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../design/theme.dart';

enum CareDirectoryCategory {
  patients(
    'Patients',
    'بیماران',
    Icons.favorite_border_rounded,
    Color(0xFFC45F74),
  ),
  doctors(
    'Doctors',
    'پزشکان',
    Icons.medical_services_outlined,
    Color(0xFF527AC5),
  ),
  pharmacists(
    'Pharmacists',
    'داروسازان',
    Icons.medication_outlined,
    Color(0xFF278775),
  ),
  companies(
    'Pharmaceutical companies',
    'شرکت‌های دارویی',
    Icons.science_outlined,
    Color(0xFF8565AD),
  ),
  support('Support', 'پشتیبانی', Icons.headset_mic_outlined, Color(0xFFAC7139));

  const CareDirectoryCategory(this.english, this.persian, this.icon, this.tint);
  final String english;
  final String persian;
  final IconData icon;
  final Color tint;

  String label(bool english) => english ? this.english : persian;
}

enum _Wallpaper {
  role,
  soft,
  dots,
  grid,
  waves,
  plain;

  String label(bool english) => switch (this) {
    role => english ? 'Conversation icons' : 'آیکن‌های گفت‌وگو',
    soft => english ? 'Soft pattern' : 'طرح کم‌رنگ',
    dots => english ? 'Fine dots' : 'نقطه‌های ریز',
    grid => english ? 'Diagonal grid' : 'شبکهٔ مورب',
    waves => english ? 'Soft waves' : 'موج‌های ملایم',
    plain => english ? 'Solid color' : 'رنگ یکدست',
  };
}

class _RoleAvatar extends StatelessWidget {
  const _RoleAvatar(this.category);

  final CareDirectoryCategory category;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = Color.lerp(category.tint, scheme.onSurface, 0.28)!;
    return CircleAvatar(
      backgroundColor: Color.alphaBlend(
        category.tint.withValues(alpha: 0.14),
        scheme.surface,
      ),
      foregroundColor: accent,
      child: Icon(category.icon, size: 20),
    );
  }
}

class CareDraft {
  const CareDraft(this.text, this.createdAt, this.document);

  final String text;
  final TimeOfDay createdAt;
  final ({String name, String uri})? document;
}

class LocalCareDirectory extends StatelessWidget {
  const LocalCareDirectory({
    super.key,
    required this.categories,
    required this.english,
    required this.prefs,
    this.openSupport,
    required this.drafts,
  });

  final List<CareDirectoryCategory> categories;
  final bool english;
  final SharedPreferences? prefs;
  final VoidCallback? openSupport;
  final Map<CareDirectoryCategory, List<CareDraft>> drafts;

  String _t(String en, String fa) => english ? en : fa;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        children: [
          GlassSurface(
            radius: 34,
            color: Theme.of(context).colorScheme.primaryContainer,
            padding: const EdgeInsets.all(20),
            margin: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                const Icon(Icons.forum_outlined, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _t('Conversations', 'گفت‌وگو'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
              ],
            ),
          ),
          for (final category in categories)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: GlassSurface(
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  tileColor: Colors.transparent,
                  leading: _RoleAvatar(category),
                  title: Text(category.label(english)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => LocalCareChat(
                        category: category,
                        english: english,
                        prefs: prefs,
                        drafts: drafts.putIfAbsent(category, () => []),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (openSupport case final open?)
            ListTile(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: Theme.of(context).colorScheme.surface
                  .withValues(alpha: 0.86),
              leading: const _RoleAvatar(CareDirectoryCategory.support),
              title: Text(_t('Contact support', 'تماس با پشتیبانی')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: open,
            ),
        ],
      ),
    ),
  );
}

class LocalCareChat extends StatefulWidget {
  const LocalCareChat({
    super.key,
    required this.prefs,
    this.shareDraft,
    this.initialText,
    this.persistDraft,
    required this.category,
    required this.english,
    required this.drafts,
  });
  final CareDirectoryCategory category;
  final bool english;
  final List<CareDraft> drafts;
  final SharedPreferences? prefs;
  final ValueChanged<String>? shareDraft;
  final String? initialText;
  final Future<bool> Function(String)? persistDraft;

  @override
  State<LocalCareChat> createState() => _DirectoryListState();
}

class _DirectoryListState extends State<LocalCareChat> {
  static const _documents = MethodChannel('medsmarter/chat_documents');
  late final _composer = TextEditingController(text: widget.initialText);
  String get _wallpaperKey => 'chat.wallpaper.${widget.category.name}';
  late _Wallpaper _wallpaper =
      _Wallpaper.values
          .where(
            (value) => value.name == widget.prefs?.getString(_wallpaperKey),
          )
          .firstOrNull ??
      _Wallpaper.role;

  Future<void> _chooseWallpaper() async {
    final choice = await showModalBottomSheet<_Wallpaper>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.80,
      ),
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            ListTile(title: Text(_t('Chat background', 'پس‌زمینهٔ گفت‌وگو'))),
            for (final wallpaper in _Wallpaper.values)
              ListTile(
                leading: _WallpaperSwatch(widget.category, wallpaper),
                title: Text(wallpaper.label(widget.english)),
                trailing: wallpaper == _wallpaper
                    ? const Icon(Icons.check_rounded)
                    : null,
                selected: wallpaper == _wallpaper,
                onTap: () => Navigator.of(context).pop(wallpaper),
              ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    setState(() => _wallpaper = choice);
    await widget.prefs?.setString(_wallpaperKey, choice.name);
  }

  ({String name, String uri})? _document;
  bool _picking = false;

  String _t(String en, String fa) => widget.english ? en : fa;

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  Future<void> _pickDocument() async {
    setState(() => _picking = true);
    try {
      final file = await _documents.invokeMapMethod<String, String>('pick');
      if (!mounted) return;
      final name = file?['name'];
      final uri = file?['uri'];
      if (name != null && uri != null) {
        setState(() => _document = (name: name, uri: uri));
      }
    } on PlatformException {
      if (mounted) _showPickerError();
    } on MissingPluginException {
      if (mounted) _showPickerError();
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _showPickerError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _t(
            'Could not open the document picker.',
            'باز کردن فایل‌گزین ممکن نشد.',
          ),
        ),
      ),
    );
  }

  Future<void> _addDraft() async {
    final value = _composer.text.trim();
    if (value.isEmpty && _document == null) return;
    setState(() {
      widget.drafts.add(CareDraft(value, TimeOfDay.now(), _document));
      _document = null;
      _composer.clear();
    });
    final persist = widget.persistDraft;
    if (persist == null || value.isEmpty) return;
    final saved = await persist(value);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved
              ? _t(
                  'Draft saved on this device.',
                  'پیش‌نویس روی همین دستگاه ذخیره شد.',
                )
              : _t(
                  'Draft kept for this session.',
                  'پیش‌نویس تا بستن برنامه نگه داشته شد.',
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final document = _document;
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 68,
        titleSpacing: 0,
        actions: [
          IconButton(
            tooltip: _t('Chat background', 'پس‌زمینهٔ گفت‌وگو'),
            onPressed: _chooseWallpaper,
            icon: const Icon(Icons.wallpaper_outlined),
          ),
          if (widget.shareDraft case final share?)
            PopupMenuButton<bool>(
              tooltip: _t('More options', 'گزینه‌های بیشتر'),
              onSelected: (_) {
                final current = _composer.text.trim();
                share(
                  current.isEmpty
                      ? (widget.drafts.lastOrNull?.text ?? '')
                      : current,
                );
              },
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: true,
                  child: Text(
                    _t('Share a support draft', 'اشتراک پیش‌نویس پشتیبانی'),
                  ),
                ),
              ],
            ),
        ],
        title: Row(
          children: [
            _RoleAvatar(widget.category),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.category.label(widget.english),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _wallpaperColor(colors, widget.category),
              ),
              child: CustomPaint(
                painter: _ConversationPattern(
                  widget.category,
                  _wallpaper,
                  colors,
                ),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Material(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          child: Text(
                            _t(
                              'Offline · Drafts stay on this phone until the app closes.',
                              'آفلاین · پیش‌نویس‌ها تا بستن برنامه روی همین گوشی می‌مانند.',
                            ),
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: widget.drafts.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Text(
                                  _t(
                                    'No connected contacts in this category.',
                                    'هنوز مخاطبی در این بخش متصل نیست.',
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            )
                          : ListView.builder(
                              reverse: true,
                              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                              itemCount: widget.drafts.length,
                              itemBuilder: (context, index) {
                                final draft = widget
                                    .drafts[widget.drafts.length - index - 1];
                                return Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: FractionallySizedBox(
                                    widthFactor: 0.84,
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: Container(
                                        margin: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 9,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colors.primaryContainer,
                                          borderRadius:
                                              const BorderRadiusDirectional.only(
                                                topStart: Radius.circular(18),
                                                topEnd: Radius.circular(18),
                                                bottomStart: Radius.circular(
                                                  18,
                                                ),
                                                bottomEnd: Radius.circular(5),
                                              ),
                                        ),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            if (draft.document case final file?)
                                              _DocumentLabel(file.name),
                                            if (draft.text.isNotEmpty)
                                              Text(
                                                draft.text,
                                                style: TextStyle(
                                                  color:
                                                      colors.onPrimaryContainer,
                                                ),
                                              ),
                                            const SizedBox(height: 4),
                                            Text(
                                              '${draft.createdAt.format(context)} · ${_t('Draft · not sent', 'پیش‌نویس · ارسال نشده')}',
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(
                                                    color: colors
                                                        .onPrimaryContainer,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          GlassSurface(
            radius: 24,
            margin: const EdgeInsets.fromLTRB(8, 4, 8, 6),
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (document != null)
                    Row(
                      children: [
                        Expanded(child: _DocumentLabel(document.name)),
                        IconButton(
                          tooltip: _t('Remove document', 'حذف سند'),
                          onPressed: () => setState(() => _document = null),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Material(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              IconButton(
                                onPressed: _picking ? null : _pickDocument,
                                tooltip: _t('Attach document', 'پیوست سند'),
                                icon: const Icon(Icons.attach_file_rounded),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _composer,
                                  maxLength: 3000,
                                  minLines: 1,
                                  maxLines: 4,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    hintText: _t(
                                      'Write a message…',
                                      'پیام بنویسید…',
                                    ),
                                    counterText: '',
                                    filled: false,
                                    contentPadding:
                                        const EdgeInsetsDirectional.fromSTEB(
                                          0,
                                          13,
                                          14,
                                          13,
                                        ),
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        style: tactileControlStyle(colors),
                        onPressed:
                            document == null && _composer.text.trim().isEmpty
                            ? null
                            : _addDraft,
                        tooltip: _t('Keep draft', 'نگه‌داشتن پیش‌نویس'),
                        icon: const Icon(Icons.arrow_upward_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DocumentLabel extends StatelessWidget {
  const _DocumentLabel(this.name);

  final String name;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      const Icon(Icons.description_outlined, size: 20),
      const SizedBox(width: 6),
      Flexible(child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis)),
    ],
  );
}

Color _wallpaperColor(ColorScheme colors, CareDirectoryCategory category) =>
    Color.alphaBlend(
      category.tint.withValues(
        alpha: colors.brightness == Brightness.dark ? 0.12 : 0.09,
      ),
      colors.surface,
    );

class _WallpaperSwatch extends StatelessWidget {
  const _WallpaperSwatch(this.category, this.wallpaper);
  final CareDirectoryCategory category;
  final _Wallpaper wallpaper;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: _wallpaperColor(colors, category),
        child: CustomPaint(
          size: const Size(42, 36),
          painter: _ConversationPattern(
            category,
            wallpaper,
            colors,
            preview: true,
          ),
        ),
      ),
    );
  }
}

class _ConversationPattern extends CustomPainter {
  const _ConversationPattern(
    this.category,
    this.wallpaper,
    this.colors, {
    this.preview = false,
  });

  final CareDirectoryCategory category;
  final _Wallpaper wallpaper;
  final ColorScheme colors;
  final bool preview;

  @override
  void paint(Canvas canvas, Size size) {
    if (wallpaper == _Wallpaper.plain || size.isEmpty) return;
    final dark = colors.brightness == Brightness.dark;
    final tint = Color.lerp(category.tint, colors.onSurface, dark ? 0.3 : 0.1)!;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final scale = preview ? 0.58 : 1.0;
    canvas.scale(scale);
    final width = size.width / scale;
    final height = size.height / scale;
    final mark = Paint()
      ..color = tint.withValues(alpha: dark ? 0.21 : 0.19)
      ..strokeWidth = 1;
    switch (wallpaper) {
      case _Wallpaper.role:
      case _Wallpaper.soft:
        _paintIcons(canvas, Size(width, height), tint);
      case _Wallpaper.dots:
        for (double y = 7; y < height; y += 18) {
          for (double x = 7; x < width; x += 18) {
            canvas.drawCircle(Offset(x, y), 1.2, mark);
          }
        }
      case _Wallpaper.grid:
        for (double x = -height; x < width + height; x += 30) {
          canvas.drawLine(Offset(x, 0), Offset(x + height, height), mark);
          canvas.drawLine(Offset(x, 0), Offset(x - height, height), mark);
        }
      case _Wallpaper.waves:
        final path = Path();
        for (double y = 14; y < height + 12; y += 26) {
          path.moveTo(0, y);
          for (double x = 0; x < width; x += 64) {
            path.cubicTo(x + 16, y - 12, x + 48, y + 12, x + 64, y);
          }
        }
        canvas.drawPath(path, mark..style = PaintingStyle.stroke);
      case _Wallpaper.plain:
        break;
    }
    canvas.restore();
  }

  void _paintIcons(Canvas canvas, Size size, Color tint) {
    final icon = category.icon;
    final glyph = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 17,
          color: tint.withValues(
            alpha: wallpaper == _Wallpaper.soft ? 0.12 : 0.24,
          ),
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dot = Paint()..color = tint.withValues(alpha: 0.12);
    for (double y = 9; y < size.height; y += 54) {
      final stagger = ((y - 9) ~/ 54).isOdd ? 28.0 : 0.0;
      for (double x = 11 + stagger; x < size.width; x += 56) {
        glyph.paint(canvas, Offset(x, y));
        canvas.drawCircle(Offset(x + 30, y + 23), 1.1, dot);
      }
    }
    glyph.dispose();
  }

  @override
  bool shouldRepaint(_ConversationPattern oldDelegate) =>
      category != oldDelegate.category ||
      wallpaper != oldDelegate.wallpaper ||
      preview != oldDelegate.preview ||
      colors != oldDelegate.colors;
}
