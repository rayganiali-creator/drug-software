import 'glass_surface.dart';

import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/app_scope.dart';
import '../design/theme.dart';
import '../design/tokens.g.dart';
import 'app_icon.dart';
import 'display.dart';

/// Always-visible reminder that all data is fictional.
class DemoBanner extends StatelessWidget {
  const DemoBanner({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    // Persistent chrome: cap text scaling so it cannot take over small screens.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Semantics(
        container: true,
        child: Container(
          width: double.infinity,
          color: c.warningContainer,
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: Space.s3,
            vertical: Space.s1,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AppIcon(
                'alertTriangle',
                size: IconSizes.xs,
                color: c.onWarningContainer,
              ),
              const SizedBox(width: Space.s2),
              Flexible(
                child: Text(
                  context.t('demo.banner'),
                  textAlign: TextAlign.center,
                  style: context.text.caption.copyWith(
                    color: c.onWarningContainer,
                    fontWeight: FontWeight.w700,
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

/// Ambient color behind translucent surfaces.
class AppBackdrop extends StatelessWidget {
  const AppBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: colors.background,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      colors.background,
                      Color.alphaBlend(
                        const Color(0xFF7CBFD1)
                            .withValues(alpha: dark ? .12 : .16),
                        colors.background,
                      ),
                    ],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: -100,
                      right: -100,
                      width: 450,
                      height: 500,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              colors.primary.withValues(
                                alpha: dark ? .22 : .19,
                              ),
                              colors.primary.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 230,
                      left: -150,
                      width: 420,
                      height: 460,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              const Color(0xFFAD9BDF)
                                  .withValues(alpha: dark ? .18 : .26),
                              const Color(0x00AD9BDF),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -160,
                      right: -80,
                      width: 440,
                      height: 500,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              const Color(0xFFE7B895)
                                  .withValues(alpha: dark ? .10 : .26),
                              const Color(0x00E7B895),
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
          child,
        ],
      ),
    );
  }
}

/// Blur a bounded panel so the rest of the screen avoids a backdrop pass.
class GlassBlur extends StatelessWidget {
  const GlassBlur({super.key, required this.radius, required this.child});

  final BorderRadius radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: radius,
    child: BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: child,
    ),
  );
}

/// Page frame: title (a semantic header), optional actions, responsive gutters and max width.
class ScreenScaffold extends StatelessWidget {
  const ScreenScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    required this.children,
    this.leading,
    this.screenIcon,
    this.bottom,
    this.visuallyHiddenTitle = false,
  });
  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final List<Widget> children;
  final Widget? leading;
  final IconData? screenIcon;
  final Widget? bottom; // pinned below the scroll area (e.g. composer)
  final bool visuallyHiddenTitle;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final gutter = width >= Breakpoints.expanded
        ? LayoutTokens.gutterExpanded
        : width >= Breakpoints.medium
        ? LayoutTokens.gutterMedium
        : LayoutTokens.gutterCompact;
    final colors = context.colors;
    final header = GlassSurface(
      radius: 22,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (screenIcon == null)
              Container(
                width: 3,
                height: 25,
                margin: const EdgeInsetsDirectional.only(end: 10),
                decoration: BoxDecoration(
                  color: colors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            if (leading != null) ...[leading!, const SizedBox(width: Space.s2)],
            if (screenIcon case final icon?) ...[
              CircleAvatar(
                radius: 17,
                backgroundColor: colors.primaryContainer,
                foregroundColor: colors.onPrimaryContainer,
                child: Icon(icon, size: 19),
              ),
              const SizedBox(width: Space.s2),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: context.text.h2),
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: context.text.bodySmall),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
    return AppBackdrop(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: LayoutTokens.contentMaxWidth,
                  ),
                  child: ListView(
                    padding: EdgeInsetsDirectional.fromSTEB(
                      gutter,
                      Space.s4,
                      gutter,
                      Space.s8,
                    ),
                    children: [
                      if (visuallyHiddenTitle)
                        Semantics(
                          header: true,
                          child: SizedBox(
                            height: 0,
                            child: Text(
                              title,
                              style: const TextStyle(fontSize: 0),
                            ),
                          ),
                        )
                      else
                        header,
                      if (!visuallyHiddenTitle)
                        const SizedBox(height: Space.s5),
                      ...children,
                    ],
                  ),
                ),
              ),
            ),
            ?bottom,
          ],
        ),
      ),
    );
  }
}

/// Loads a future and shows loading / error / content. Supports reload and local updates.
class AsyncView<T> extends StatefulWidget {
  const AsyncView({
    super.key,
    required this.load,
    required this.builder,
    this.loadingRows = 2,
  });
  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data, void Function(T) update)
  builder;
  final int loadingRows;
  @override
  State<AsyncView<T>> createState() => _AsyncViewState<T>();
}

class _AsyncViewState<T> extends State<AsyncView<T>> {
  late Future<T> _future = widget.load();
  T? _override;

  void _reload() => setState(() {
    _override = null;
    _future = widget.load();
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return ErrorState(
            title: context.t('common.errorTitle'),
            body: context.t('common.errorBody'),
            retryLabel: context.t('common.retry'),
            onRetry: _reload,
          );
        }
        if (snap.connectionState != ConnectionState.done) {
          return LoadingState(
            label: context.t('common.loading'),
            rows: widget.loadingRows,
          );
        }
        return widget.builder(
          context,
          _override ?? snap.requireData,
          (v) => setState(() => _override = v),
        );
      },
    );
  }
}

/// Lays children out in equal columns on wide screens, stacks them on compact.
class ResponsiveColumns extends StatelessWidget {
  const ResponsiveColumns({
    super.key,
    required this.children,
    this.minColumnWidth = 320,
    this.gap = Space.s4,
  });
  final List<Widget> children;
  final double minColumnWidth;
  final double gap;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final cols = (box.maxWidth / minColumnWidth).floor().clamp(
        1,
        children.length,
      );
      if (cols <= 1) {
        return Column(
          children: [
            for (var i = 0; i < children.length; i++)
              Padding(
                padding: EdgeInsets.only(
                  bottom: i == children.length - 1 ? 0 : gap,
                ),
                child: children[i],
              ),
          ],
        );
      }
      final colWidth = (box.maxWidth - gap * (cols - 1)) / cols;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final c in children) SizedBox(width: colWidth, child: c),
        ],
      );
    },
  );
}
