import '../../ui/field_frame.dart';
import '../../ui/care_art.dart';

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
    final compact = MediaQuery.sizeOf(context).height < 710;
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: EdgeInsets.fromLTRB(18, compact ? 6 : 18, 18, 28),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.showProfile
                          ? _t('Home', 'خانه')
                          : _t('Patients', 'بیماران'),
                      style: context.text.h1,
                    ),
                  ),
                  CareArt(Motif.search, width: compact ? 62 : 100),
                ],
              ),
              SizedBox(height: compact ? 6 : 16),
              Card(
                margin: EdgeInsets.zero,
                color: colors.surface,
                child: Padding(
                  padding: EdgeInsets.all(compact ? 10 : 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.person_search_outlined,
                            color: colors.primaryInk,
                            size: 26,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _t('Patient search', 'جست‌وجوی بیمار'),
                              style: context.text.h3,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _RaisedChoice(
                            label: _t('By name', 'بر اساس نام'),
                            selected: !_searchByCode,
                            onTap: () => setState(() => _searchByCode = false),
                          ),
                          _RaisedChoice(
                            label: _t('By national ID', 'بر اساس کد ملی'),
                            selected: _searchByCode,
                            onTap: () => setState(() => _searchByCode = true),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_searchByCode)
                        FieldFrame(
                          label: _t('National ID', 'کد ملی بیمار'),
                          child: TextFormField(
                            enabled: false,
                            decoration: InputDecoration(
                              prefixIcon: const Icon(Icons.badge_outlined),

                              helperText: _t(
                                'Available after the care service is connected.',
                                'برای جست‌وجو با کد ملی، اتصال به سرویس درمان لازم است.',
                              ),
                              helperMaxLines: 3,
                            ),
                          ),
                        )
                      else
                        Material(
                          elevation: 2,
                          shadowColor: colors.primary.withValues(alpha: .18),
                          color: colors.surface,
                          borderRadius: BorderRadius.circular(14),
                          child: TextFormField(
                            initialValue: _nameQuery,
                            onChanged: (value) =>
                                setState(() => _nameQuery = value),
                            decoration: InputDecoration(
                              prefixIcon: const Icon(
                                Icons.person_search_outlined,
                                size: 19,
                              ),
                              labelText: _t(
                                'Search by patient name',
                                'جست‌وجوی نام بیمار',
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (widget.showProfile) ...[
                SizedBox(height: compact ? 10 : 22),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  tileColor: colors.primaryContainer,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: CircleAvatar(
                    backgroundColor: colors.primaryContainer,
                    foregroundColor: colors.primaryInk,
                    child: Icon(widget.icon),
                  ),
                  title: Text(widget.name, style: context.text.h3),
                  subtitle: Text(widget.role),
                ),
                SizedBox(height: compact ? 5 : 12),
                Text(
                  '${widget.affiliationLabel}: ${widget.affiliation.isEmpty ? _t('Not set', 'ثبت نشده') : widget.affiliation}',
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    label: Text(_t('Edit profile', 'ویرایش پروفایل')),
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: widget.onEditProfile,
                  ),
                ),
              ],
              SizedBox(height: compact ? 10 : 22),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _t('Active patients', 'بیماران فعال'),
                      style: context.text.h4,
                    ),
                  ),
                  Text(context.isRtl ? '۰' : '0', style: context.text.label),
                ],
              ),
              const Divider(),
              Card(
                margin: EdgeInsets.zero,
                color: colors.surface,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.lock_outline,
                      color: colors.textSecondary,
                    ),
                    title: Text(
                      _nameQuery.trim().isEmpty || _searchByCode
                          ? _t(
                              'No connected patients',
                              'هنوز بیمار مرتبطی وجود ندارد',
                            )
                          : _t('No matching patients', 'بیمار منطبقی پیدا نشد'),
                      style: context.text.h4,
                    ),
                    subtitle: Text(
                      _t(
                        'Medication records require permission from the patient and confirmation by the care service.',
                        'مشاهدهٔ پروندهٔ دارویی به اجازهٔ خود بیمار و تأیید آن توسط سرویس درمان نیاز دارد.',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RaisedChoice extends StatelessWidget {
  const _RaisedChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? colors.primary : colors.surface,
        foregroundColor: selected ? colors.onPrimary : colors.textSecondary,
        side: BorderSide(color: selected ? colors.primary : colors.border),
      ),
      child: Semantics(selected: selected, child: Text(label)),
    );
  }
}
