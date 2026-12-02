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
  });

  final List<CareDirectoryCategory> categories;
  final bool english;
  final VoidCallback openSupport;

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
                  builder: (_) =>
                      _DirectoryList(category: category, english: english),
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

class _DirectoryList extends StatelessWidget {
  const _DirectoryList({required this.category, required this.english});
  final CareDirectoryCategory category;
  final bool english;

  @override
  Widget build(BuildContext context) {
    final noPatients = category == CareDirectoryCategory.patients;
    return Scaffold(
      appBar: AppBar(title: Text(category.label(english))),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            noPatients
                ? (english
                      ? 'No connected patients yet. Patient access is available after the care service is connected and the patient grants permission.'
                      : 'هنوز بیمار مرتبطی وجود ندارد. این فهرست پس از اتصال سرویس و اجازهٔ بیمار نمایش داده می‌شود.')
                : (english
                      ? 'The contact directory and messaging are unavailable while the care service is disconnected.'
                      : 'جست‌وجوی مخاطبان و ارسال پیام پس از اتصال سرویس گفت‌وگو فعال می‌شوند.'),
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
