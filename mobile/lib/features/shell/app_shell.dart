import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../components/app_icon.dart';
import '../../components/screen.dart';
import '../../core/app_scope.dart';
import '../../design/theme.dart';
import '../../design/tokens.g.dart';

class _Dest {
  const _Dest(this.icon, this.labelKey, {this.ai = false});
  final String icon;
  final String labelKey;
  final bool ai;
}

const _dests = [
  _Dest('home', 'nav.home'),
  _Dest('pill', 'nav.medications'),
  _Dest('assistantChat', 'nav.assistant', ai: true),
  _Dest('checkCircle', 'nav.checkin'),
  _Dest('user', 'nav.profile'),
];

/// Adaptive frame: bottom bar on phones, navigation rail from the `medium` breakpoint.
class AppShell extends StatelessWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  void _go(int i) =>
      shell.goBranch(i, initialLocation: i == shell.currentIndex);

  @override
  Widget build(BuildContext context) {
    final wide = !context.isCompact;
    final path = GoRouterState.of(context).uri.path;
    final clinical =
        const {
          '/profile/records',
          '/profile/taking',
          '/profile/batches',
          '/profile/sharing',
          '/profile/safety',
          '/profile/messages',
        }.contains(path) ||
        path.startsWith('/medications/reference');
    return Scaffold(
      body: Column(
        children: [
          if (!clinical) const SafeArea(bottom: false, child: DemoBanner()),
          Expanded(
            child: wide
                ? Row(
                    children: [
                      _Rail(index: shell.currentIndex, onSelect: _go),
                      VerticalDivider(width: 1, color: context.colors.border),
                      Expanded(child: shell),
                    ],
                  )
                : shell,
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : _BottomBar(index: shell.currentIndex, onSelect: _go),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final navScale = MediaQuery.textScalerOf(context).scale(11) / 11;
    final navHeight =
        (LayoutTokens.bottomNavHeight + ((navScale - 1).clamp(0, 1) * 32))
            .toDouble();
    return Semantics(
      key: const Key('bottom-bar'),
      container: true,
      label: context.t('nav.primary'),
      child: Container(
        decoration: BoxDecoration(
          color: c.secondary,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: c.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.45),
              blurRadius: 26,
              spreadRadius: -8,
              offset: const Offset(0, -8),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          // Labels are tiny and the bar is fixed-height: cap text scaling here only.
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 2.0,
            child: SizedBox(
              height: navHeight,
              child: Row(
                children: [
                  for (var i = 0; i < _dests.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == index,
                        label: context.t(_dests[i].labelKey),
                        excludeSemantics: true,
                        onTap: () => onSelect(i),
                        child: InkWell(
                          onTap: () => onSelect(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _dests[i].ai
                                  ? Transform.translate(
                                      offset: const Offset(0, -10),
                                      child: Container(
                                        width: 48,
                                        height: 48,
                                        decoration: BoxDecoration(
                                          color: c.accent,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            ...context.elevation(3),
                                            BoxShadow(
                                              color: c.accent.withValues(
                                                alpha: 0.35,
                                              ),
                                              blurRadius: 18,
                                              spreadRadius: -2,
                                            ),
                                          ],
                                          border: i == index
                                              ? Border.all(
                                                  color: c.accent.withValues(
                                                    alpha: 0.35,
                                                  ),
                                                  width: 3,
                                                )
                                              : null,
                                        ),
                                        child: Center(
                                          child: AppIcon(
                                            _dests[i].icon,
                                            color: c.onAccent,
                                          ),
                                        ),
                                      ),
                                    )
                                  : Container(
                                      width: 56,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: i == index
                                            ? c.primaryContainer
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(15),
                                      ),
                                      child: Center(
                                        child: AppIcon(
                                          _dests[i].icon,
                                          color: i == index
                                              ? c.onPrimaryContainer
                                              : c.onSecondary,
                                        ),
                                      ),
                                    ),
                              Transform.translate(
                                offset: Offset(0, _dests[i].ai ? -10 : 0),
                                child: Text(
                                  context.t(_dests[i].labelKey),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.caption.copyWith(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: i == index
                                        ? c.primaryHover
                                        : c.onSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({required this.index, required this.onSelect});
  final int index;
  final ValueChanged<int> onSelect;
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      key: const Key('nav-rail'),
      container: true,
      label: context.t('nav.primary'),
      child: Container(
        width: LayoutTokens.railWidth,
        color: c.secondary,
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: Space.s4),
              for (var i = 0; i < _dests.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Semantics(
                    button: true,
                    selected: i == index,
                    label: context.t(_dests[i].labelKey),
                    excludeSemantics: true,
                    onTap: () => onSelect(i),
                    child: Tooltip(
                      message: context.t(_dests[i].labelKey),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(Radii.md),
                        onTap: () => onSelect(i),
                        child: Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: i == index
                                ? (_dests[i].ai
                                      ? c.accentContainer
                                      : c.primaryContainer)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(Radii.md),
                          ),
                          child: Center(
                            child: AppIcon(
                              _dests[i].icon,
                              color: i == index
                                  ? (_dests[i].ai
                                        ? c.onAccentContainer
                                        : c.onPrimaryContainer)
                                  : c.onSecondary,
                            ),
                          ),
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
