import 'package:flutter/material.dart';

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
  final Map<CareDirectoryCategory, List<String>> drafts;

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
              leading: Icon(category.icon),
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
            leading: const Icon(Icons.support_agent_outlined),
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
  final List<String> drafts;

  @override
  State<_DirectoryList> createState() => _DirectoryListState();
}

class _DirectoryListState extends State<_DirectoryList> {
  final _composer = TextEditingController();

  String _t(String en, String fa) => widget.english ? en : fa;

  @override
  void dispose() {
    _composer.dispose();
    super.dispose();
  }

  void _addDraft() {
    final value = _composer.text.trim();
    if (value.isEmpty) return;
    setState(() {
      widget.drafts.add(value);
      _composer.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.category.label(widget.english))),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: colors.surfaceContainerHigh,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                _t(
                  'The care service is disconnected. Drafts here stay on this phone until the app closes.',
                  'سرویس گفت‌وگو متصل نیست. پیش‌نویس‌ها تا زمان باز بودن برنامه روی همین گوشی می‌مانند.',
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
                    padding: const EdgeInsets.all(14),
                    itemCount: widget.drafts.length,
                    itemBuilder: (context, index) => Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Card(
                        color: colors.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.drafts[widget.drafts.length - index - 1],
                              ),
                              Text(
                                _t('Draft · not sent', 'پیش‌نویس · ارسال نشده'),
                                style: Theme.of(context).textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _composer,
                      maxLength: 3000,
                      minLines: 1,
                      maxLines: 4,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: _t('Message draft', 'پیش‌نویس پیام'),
                        counterText: '',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    onPressed: _composer.text.trim().isEmpty ? null : _addDraft,
                    tooltip: _t('Keep draft', 'نگه‌داشتن پیش‌نویس'),
                    icon: const Icon(Icons.edit_note_rounded),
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
