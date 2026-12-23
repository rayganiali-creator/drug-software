import '../../ui/care_art.dart';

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
  plain,
  nightCoast,
  nightWindow,
  mintGlass,
  ivoryLeaves,
  iceFold,
  lilacMoon,
  pinePebbles,
  charcoalLeaves,
  navyFold,
  plumCrescent;

  String get asset => 'assets/chat_wallpapers/${index + 1}.webp';

  String label(bool english) {
    final number = index + 1;
    if (english) return '$number';
    return '$number'
        .split('')
        .map((digit) => '۰۱۲۳۴۵۶۷۸۹'[int.parse(digit)])
        .join();
  }
}

class _RoleAvatar extends StatelessWidget {
  const _RoleAvatar(this.category);

  final CareDirectoryCategory category;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(category.icon, size: 24, color: scheme.primary),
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final chevron = Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left_rounded
        : Icons.chevron_right_rounded;
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(4, 20, 4, 24),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        _t('Conversations', 'گفت‌وگو'),
                        style: theme.textTheme.headlineLarge,
                      ),
                    ),
                  ),
                  const CareArt(Motif.message, width: 118),
                ],
              ),
            ),

            for (final category in categories)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  minTileHeight: 76,
                  tileColor: colors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                  leading: _RoleAvatar(category),
                  title: Text(
                    category.label(english),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing: Icon(
                    chevron,
                    size: 19,
                    color: colors.onSurfaceVariant,
                  ),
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
            if (openSupport case final open?) ...[
              Divider(
                height: 28,
                indent: 20,
                endIndent: 20,
                color: colors.outlineVariant,
              ),
              ListTile(
                minTileHeight: 76,
                tileColor: colors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                leading: const _RoleAvatar(CareDirectoryCategory.support),
                title: Text(
                  _t('Contact support', 'تماس با پشتیبانی'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                trailing: Icon(
                  chevron,
                  size: 19,
                  color: colors.onSurfaceVariant,
                ),
                onTap: open,
              ),
            ],
          ],
        ),
      ),
    );
  }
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
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                _t('Chat background', 'پس‌زمینهٔ گفت‌وگو'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                final scheme = Theme.of(context).colorScheme;
                final width = (constraints.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final wallpaper in _Wallpaper.values)
                      SizedBox(
                        width: width,
                        child: Semantics(
                          selected: wallpaper == _wallpaper,
                          button: true,
                          child: Material(
                            color: scheme.surface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(
                                color: wallpaper == _wallpaper
                                    ? scheme.primary
                                    : scheme.outlineVariant,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => Navigator.of(context).pop(wallpaper),
                              child: Padding(
                                padding: const EdgeInsets.all(8),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Stack(
                                      children: [
                                        SizedBox(
                                          width: double.infinity,
                                          child: _WallpaperSwatch(
                                            widget.category,
                                            wallpaper,
                                          ),
                                        ),
                                        if (wallpaper == _wallpaper)
                                          PositionedDirectional(
                                            top: 4,
                                            end: 4,
                                            child: CircleAvatar(
                                              radius: 11,
                                              backgroundColor: scheme.primary,
                                              foregroundColor: scheme.onPrimary,
                                              child: const Icon(
                                                Icons.check_rounded,
                                                size: 15,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      wallpaper.label(widget.english),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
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
    final dark = colors.brightness == Brightness.dark;
    final bubble = dark ? const Color(0xFF1D3E38) : const Color(0xFFDEF1E9);
    final bubbleInk = dark ? const Color(0xFFE9F8F2) : const Color(0xFF17352F);
    final bubbleMetadata = dark
        ? const Color(0xFFB4D0C6)
        : const Color(0xFF4A665D);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        titleSpacing: 0,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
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
            CareArt(switch (widget.category) {
              CareDirectoryCategory.support => Motif.support,
              CareDirectoryCategory.pharmacists => Motif.medicine,
              CareDirectoryCategory.companies => Motif.parcel,
              CareDirectoryCategory.patients => Motif.team,
              CareDirectoryCategory.doctors => Motif.identity,
            }, width: 54),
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
                image: DecorationImage(
                  image: AssetImage(_wallpaper.asset),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    colors.surface.withValues(alpha: .36),
                    BlendMode.srcOver,
                  ),
                ),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Material(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(10),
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
                              child: Material(
                                color: colors.surface,
                                borderRadius: BorderRadius.circular(12),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Text(
                                    _t(
                                      'No connected contacts in this category.',
                                      'هنوز مخاطبی در این بخش متصل نیست.',
                                    ),
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: colors.onSurface),
                                  ),
                                ),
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
                                  widthFactor: 0.80,
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 8),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: bubble,
                                        boxShadow: [
                                          BoxShadow(
                                            color: colors.shadow.withValues(
                                              alpha: .09,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                        borderRadius:
                                            const BorderRadiusDirectional.only(
                                              topStart: Radius.circular(12),
                                              topEnd: Radius.circular(12),
                                              bottomStart: Radius.circular(12),
                                              bottomEnd: Radius.circular(5),
                                            ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          if (draft.document case final file?)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 6,
                                              ),
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  color: colors.surface
                                                      .withValues(alpha: .72),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 10,
                                                        vertical: 8,
                                                      ),
                                                  child: _DocumentLabel(
                                                    file.name,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          if (draft.text.isNotEmpty)
                                            Text(
                                              draft.text,
                                              style: TextStyle(
                                                color: bubbleInk,
                                              ),
                                            ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${draft.createdAt.format(context)} · ${_t('Draft · not sent', 'پیش‌نویس · ارسال نشده')}',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  color: bubbleMetadata,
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
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              boxShadow: [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: .12),
                  blurRadius: 12,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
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
                          borderRadius: BorderRadius.circular(24),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              IconButton(
                                onPressed: _picking ? null : _pickDocument,
                                tooltip: _t('Attach document', 'پیوست سند'),
                                style: IconButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                icon: const Icon(
                                  Icons.attach_file_rounded,
                                  size: 23,
                                ),
                              ),
                              Expanded(
                                child: TextField(
                                  controller: _composer,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    height: 1.55,
                                  ),
                                  maxLength: 3000,
                                  minLines: 1,
                                  maxLines: 4,
                                  onChanged: (_) => setState(() {}),
                                  decoration: InputDecoration(
                                    hintText: _t(
                                      'Write a message…',
                                      'پیام بنویسید',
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
                        style: tactileControlStyle(colors).copyWith(
                          minimumSize: const WidgetStatePropertyAll(
                            Size.square(48),
                          ),
                        ),
                        onPressed:
                            document == null && _composer.text.trim().isEmpty
                            ? null
                            : _addDraft,
                        tooltip: _t('Keep draft', 'نگه‌داشتن پیش‌نویس'),
                        icon: const Icon(Icons.save_outlined),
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
        child: Image.asset(
          wallpaper.asset,
          fit: BoxFit.cover,
          width: 120,
          height: 62,
          excludeFromSemantics: true,
        ),
      ),
    );
  }
}
