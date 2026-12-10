import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

enum CareDirectoryCategory {
  patients('Patients', 'بیماران', Icons.people_outline),
  doctors('Doctors', 'پزشکان', Icons.medical_services_outlined),
  pharmacists('Pharmacists', 'داروسازان', Icons.local_pharmacy_outlined),
  companies(
    'Pharmaceutical companies',
    'شرکت‌های دارویی',
    Icons.business_outlined,
  );

  const CareDirectoryCategory(this.english, this.persian, this.icon);
  final String english;
  final String persian;
  final IconData icon;

  String label(bool english) => english ? this.english : persian;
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
    required this.openSupport,
    required this.drafts,
  });

  final List<CareDirectoryCategory> categories;
  final bool english;
  final VoidCallback openSupport;
  final Map<CareDirectoryCategory, List<CareDraft>> drafts;

  String _t(String en, String fa) => english ? en : fa;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_t('Conversations', 'گفت‌وگو'))),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final category in categories)
          Card(
            child: ListTile(
              leading: CircleAvatar(child: Icon(category.icon)),
              title: Text(category.label(english)),
              trailing: const Icon(Icons.navigate_next),
              onTap: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => _DirectoryList(
                    category: category,
                    english: english,
                    drafts: drafts.putIfAbsent(category, () => []),
                  ),
                ),
              ),
            ),
          ),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              child: Icon(Icons.support_agent_outlined),
            ),
            title: Text(_t('Contact support', 'تماس با پشتیبانی')),
            trailing: const Icon(Icons.navigate_next),
            onTap: openSupport,
          ),
        ),
      ],
    ),
  );
}

class _DirectoryList extends StatefulWidget {
  const _DirectoryList({
    required this.category,
    required this.english,
    required this.drafts,
  });
  final CareDirectoryCategory category;
  final bool english;
  final List<CareDraft> drafts;

  @override
  State<_DirectoryList> createState() => _DirectoryListState();
}

class _DirectoryListState extends State<_DirectoryList> {
  static const _documents = MethodChannel('medsmarter/chat_documents');
  final _composer = TextEditingController();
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

  void _addDraft() {
    final value = _composer.text.trim();
    if (value.isEmpty && _document == null) return;
    setState(() {
      widget.drafts.add(CareDraft(value, TimeOfDay.now(), _document));
      _document = null;
      _composer.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final document = _document;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(child: Icon(widget.category.icon, size: 20)),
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
              decoration: BoxDecoration(color: colors.surfaceContainerLow),
              child: CustomPaint(
                painter: _ConversationPattern(
                  colors.primary.withValues(alpha: 0.12),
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
          Material(
            color: colors.surface,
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
                          borderRadius: BorderRadius.circular(26),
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

class _ConversationPattern extends CustomPainter {
  const _ConversationPattern(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (double y = 16; y < size.height; y += 24) {
      for (double x = 12; x < size.width; x += 24) {
        canvas.drawCircle(Offset(x, y), 1.15, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_ConversationPattern oldDelegate) =>
      color != oldDelegate.color;
}
