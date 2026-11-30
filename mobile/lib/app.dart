import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/app_controller.dart';
import 'core/app_scope.dart';
import 'design/theme.dart';
import 'router.dart';

class MedSmarterApp extends StatefulWidget {
  const MedSmarterApp({
    super.key,
    required this.controller,
    this.initialLocation = '/home',
  });
  final AppController controller;
  final String initialLocation;
  @override
  State<MedSmarterApp> createState() => _MedSmarterAppState();
}

class _MedSmarterAppState extends State<MedSmarterApp> {
  late final GoRouter _router = buildRouter(
    initialLocation: widget.initialLocation,
    auth: widget.controller.auth,
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: widget.controller,
      child: ListenableBuilder(
        listenable: widget.controller,
        builder: (context, _) => MaterialApp.router(
          debugShowCheckedModeBanner: false,
          title: widget.controller.t('app.name'),
          theme: buildTheme(
            Brightness.light,
            palette: paletteFromName(widget.controller.palette),
          ),
          darkTheme: buildTheme(
            Brightness.dark,
            palette: paletteFromName(widget.controller.palette),
          ),
          themeMode: widget.controller.themeMode,
          locale: widget.controller.locale,
          supportedLocales: const [Locale('fa'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          routerConfig: _router,
          builder: (context, child) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: _MultipliedTextScaler(
                  media.textScaler,
                  widget.controller.fontScale,
                ),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
        ),
      ),
    );
  }
}


/// Applies the app's font-size preference on top of the platform accessibility scaler.
class _MultipliedTextScaler extends TextScaler {
  const _MultipliedTextScaler(this.base, this.factor);

  final TextScaler base;
  final double factor;

  @override
  double scale(double fontSize) => base.scale(fontSize) * factor;

  @override
  double get textScaleFactor => scale(14) / 14;

  @override
  bool operator ==(Object other) =>
      other is _MultipliedTextScaler &&
      other.base == base &&
      other.factor == factor;

  @override
  int get hashCode => Object.hash(base, factor);
}
