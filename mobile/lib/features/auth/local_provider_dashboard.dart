import 'package:flutter/material.dart';

import '../../design/theme.dart';
import '../../medsmarter_ui.dart';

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
            padding: const EdgeInsets.only(top: 18, bottom: 28),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.showProfile
                            ? _t('Home', 'خانه')
                            : _t('Patients', 'بیماران'),
                        style: context.text.h1,
                      ),
                    ),
                    Icon(widget.icon, color: colors.accent, size: 24),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (widget.showProfile) ...[
                Raised3D(
                  baseColor: colors.surface,
                  borderRadius: 16,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: colors.textPrimary.withValues(
                                    alpha: 0.10,
                                  ),
                                  offset: const Offset(0, 2),
                                  blurRadius: 6,
                                  spreadRadius: -2,
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              radius: 25,
                              backgroundColor: colors.surface,
                              foregroundColor: colors.accent,
                              child: Icon(widget.icon),
                            ),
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
                      const SizedBox(height: 8),
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: PuffyButton(
                          label: _t('Edit profile', 'ویرایش پروفایل'),
                          icon: Icons.edit_outlined,
                          compact: true,
                          isSoftMint: true,
                          onPressed: widget.onEditProfile,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
              ],
              Raised3D(
                baseColor: colors.surface,
                borderRadius: 20,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: colors.accent.withOpacity(0.34),
                            offset: const Offset(0, 4),
                            blurRadius: 12,
                            spreadRadius: -2,
                          ),
                        ],
                      ),
                      child: CircleAvatar(
                        radius: 21,
                        backgroundColor: colors.accentContainer,
                        foregroundColor: colors.accent,
                        child: const Icon(Icons.people_outline_rounded),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _t('Active patients', 'بیماران فعال'),
                        style: context.text.h3,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 13,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.lerp(colors.surface, Colors.white, 0.55)!,
                            colors.surface,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.75),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Color.lerp(
                              colors.surface,
                              Colors.black,
                              0.16,
                            )!,
                            offset: const Offset(0, 3),
                            blurRadius: 0,
                          ),
                          BoxShadow(
                            color: colors.textPrimary.withOpacity(0.16),
                            offset: const Offset(0, 7),
                            blurRadius: 6,
                            spreadRadius: -2,
                          ),
                        ],
                      ),
                      child: Text(
                        context.isRtl ? '۰' : '0',
                        style: context.text.h2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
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
              ),
              const SizedBox(height: 6),
              if (_searchByCode)
                Raised3D(
                  baseColor: colors.surface,
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: TextFormField(
                    enabled: false,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      prefixIcon: const Icon(Icons.badge_outlined),
                      labelText: _t('National ID', 'کد ملی بیمار'),
                      helperText: _t(
                        'Available after the care service is connected.',
                        'پس از اتصال سرویس درمان فعال می‌شود.',
                      ),
                      helperMaxLines: 3,
                    ),
                  ),
                )
              else
                Raised3D(
                  baseColor: colors.surface,
                  borderRadius: 16,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: TextFormField(
                    initialValue: _nameQuery,
                    onChanged: (value) => setState(() => _nameQuery = value),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      prefixIcon: const Icon(Icons.search_rounded),
                      labelText: _t(
                        'Search by patient name',
                        'جست‌وجوی نام بیمار',
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Raised3D(
                baseColor: colors.surface,
                borderRadius: 18,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
    return Raised3D(
      baseColor: selected ? colors.accentContainer : colors.surface,
      borderRadius: 22,
      margin: EdgeInsets.zero,
      depth: 3,
      neon: selected ? colors.accent : null,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
      child: Text(
        label,
        style: context.text.label.copyWith(
          color: selected ? colors.accent : colors.textSecondary,
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
    );
  }
}
