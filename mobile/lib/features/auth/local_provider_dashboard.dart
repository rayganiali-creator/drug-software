import 'package:flutter/material.dart';

import '../../design/theme.dart';

class LocalProviderDashboard extends StatefulWidget {
  const LocalProviderDashboard({
    super.key,
    required this.role,
    required this.name,
    required this.affiliationLabel,
    required this.affiliation,
    required this.icon,
    required this.showProfile,
    required this.onEditProfile,
  });

  final String role;
  final String name;
  final String affiliationLabel;
  final String affiliation;
  final IconData icon;
  final bool showProfile;
  final VoidCallback onEditProfile;

  @override
  State<LocalProviderDashboard> createState() => _LocalProviderDashboardState();
}

class _LocalProviderDashboardState extends State<LocalProviderDashboard> {
  String _nameQuery = '';
  bool _searchByCode = false;

  String _t(String en, String fa) => context.isRtl ? fa : en;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(
                widget.showProfile
                    ? _t('Home', 'خانه')
                    : _t('Patients', 'بیماران'),
                style: context.text.h1,
              ),
              const SizedBox(height: 16),
              if (widget.showProfile) ...[
                Card(
                  color: colors.primaryContainer,
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 25,
                              backgroundColor: colors.surface,
                              foregroundColor: colors.accent,
                              child: Icon(widget.icon),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(widget.name, style: context.text.h2),
                                  Text(widget.role, style: context.text.label),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '${widget.affiliationLabel}: ${widget.affiliation.isEmpty ? _t('Not set', 'ثبت نشده') : widget.affiliation}',
                        ),
                        TextButton.icon(
                          onPressed: widget.onEditProfile,
                          icon: const Icon(Icons.edit_outlined),
                          label: Text(_t('Edit profile', 'ویرایش پروفایل')),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.people_outline_rounded, color: colors.accent),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _t('Active patients', 'بیماران فعال'),
                          style: context.text.h3,
                        ),
                      ),
                      Text(context.isRtl ? '۰' : '0', style: context.text.h2),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(_t('By name', 'بر اساس نام')),
                    selected: !_searchByCode,
                    onSelected: (_) => setState(() => _searchByCode = false),
                  ),
                  ChoiceChip(
                    label: Text(_t('By national ID', 'بر اساس کد ملی')),
                    selected: _searchByCode,
                    onSelected: (_) => setState(() => _searchByCode = true),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_searchByCode)
                TextField(
                  enabled: false,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.badge_outlined),
                    labelText: _t('National ID', 'کد ملی بیمار'),
                    helperText: _t(
                      'Available after the care service is connected.',
                      'پس از اتصال سرویس درمان فعال می‌شود.',
                    ),
                    helperMaxLines: 3,
                  ),
                )
              else
                TextFormField(
                  initialValue: _nameQuery,
                  onChanged: (value) => setState(() => _nameQuery = value),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search_rounded),
                    labelText: _t(
                      'Search by patient name',
                      'جست‌وجوی نام بیمار',
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Text(
                _nameQuery.trim().isEmpty || _searchByCode
                    ? _t(
                        'No connected patients',
                        'هنوز بیمار مرتبطی وجود ندارد',
                      )
                    : _t('No matching patients', 'بیمار منطبقی پیدا نشد'),
                style: context.text.h3,
              ),
              const SizedBox(height: 6),
              Text(
                _t(
                  'Medication records require permission from the patient and confirmation by the care service.',
                  'مشاهدهٔ پروندهٔ دارویی به اجازهٔ خود بیمار و تأیید آن توسط سرویس درمان نیاز دارد.',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
