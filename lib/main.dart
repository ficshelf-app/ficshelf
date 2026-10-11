import 'dart:io' show Platform;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/features/auth/biometric_gate.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:share_handler/share_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

void main() async {
  if (kDebugMode) {
    final logCollector = PrintLogCollector();
    final originalDebugPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) {
        logCollector.addLog(message);
      }
      originalDebugPrint(message, wrapWidth: wrapWidth);
    };
    MarionetteBinding.ensureInitialized(MarionetteConfiguration(logCollector: logCollector));
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  await dotenv.load(fileName: ".env", isOptional: true);
  await Supabase.initialize(
    url: _requiredEnv('SUPABASE_URL'),
    publishableKey: _requiredEnv('SUPABASE_ANON_KEY'),
  );
  await configureDependencies();
  runApp(kDebugMode ? const MarionetteDeviceConfig(child: FicShelfApp()) : const FicShelfApp());
}

String _requiredEnv(String name) {
  final value = switch (name) {
    'SUPABASE_URL' => const String.fromEnvironment('SUPABASE_URL'),
    'SUPABASE_ANON_KEY' => const String.fromEnvironment('SUPABASE_ANON_KEY'),
    _ => '',
  };
  final resolvedValue = value.isNotEmpty ? value : dotenv.env[name];
  if (resolvedValue == null || resolvedValue.trim().isEmpty) {
    throw StateError(
      'Missing required environment value: $name. '
      'Provide it in .env or with --dart-define=$name=...',
    );
  }
  return resolvedValue;
}

class FicShelfApp extends HookWidget {
  const FicShelfApp({super.key});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final router = getIt<AppRouter>();

    useEffect(() {
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return null;

      final sub = ShareHandlerPlatform.instance.sharedMediaStream.listen((SharedMedia media) async {
        final url = media.content;
        if (url != null) {
          final fic = await db.queryFicForSource(url).getSingleOrNull();
          if (context.mounted) {
            if (fic != null) {
              router.push(EditRoute(ficId: fic.id));
            } else {
              router.push(EditRoute(url: url));
            }
          }
        }
      });

      ShareHandlerPlatform.instance.getInitialSharedMedia().then((initialMedia) async {
        if (initialMedia != null) {
          final url = initialMedia.content;
          if (url != null) {
            final fic = await db.queryFicForSource(url).getSingleOrNull();
            if (fic != null) {
              router.push(EditRoute(ficId: fic.id));
            } else {
              router.push(EditRoute(url: url));
            }
          }
        }
      });

      return () => sub.cancel();
    }, const []);

    return M3ETheme(
      data: Themes.m3e,
      autoTheming: true,
      dynamicColoring: true,
      child: MaterialApp.router(
        title: 'FicShelf',
        theme: Themes.light,
        darkTheme: Themes.dark,
        themeMode: .system,
        routerConfig: router.config(includePrefixMatches: true),
        builder: (context, child) {
          final brightness = MediaQuery.platformBrightnessOf(context);
          return legacy.Localizations(
            locale: legacy.Localizations.maybeLocaleOf(context) ?? const legacy.Locale('en'),
            delegates: const [
              legacy.DefaultMaterialLocalizations.delegate,
              legacy.DefaultWidgetsLocalizations.delegate,
              DefaultMaterialLocalizations.delegate,
              DefaultCupertinoLocalizations.delegate,
            ],
            child: legacy.Theme(
              data: Themes.legacyTheme(brightness),
              child: BiometricGate(child: child!),
            ),
          );
        },
      ),
    );
  }
}
