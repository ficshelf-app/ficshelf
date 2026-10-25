import 'dart:async';
import 'dart:io' show Platform;

import 'package:ficshelf/core/database/fics_dao.dart';
import 'package:ficshelf/core/theme/themes.dart';
import 'package:ficshelf/features/auth/biometric_gate.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:marionette_flutter/marionette_flutter.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_handler/share_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  if (kDebugMode) {
    final logCollector = PrintLogCollector();
    final originalDebugPrint = debugPrint;
    debugPrint = (message, {wrapWidth}) {
      if (message != null) {
        logCollector.addLog(message);
      }
      originalDebugPrint(message, wrapWidth: wrapWidth);
    };
    MarionetteBinding.ensureInitialized(MarionetteConfiguration(logCollector: logCollector));
  } else {
    WidgetsFlutterBinding.ensureInitialized();
  }
  await dotenv.load(isOptional: true);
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
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final db = getIt<FicsDao>();
    final router = getIt<AppRouter>();

    useEffect(() {
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return null;

      final sub = ShareHandlerPlatform.instance.sharedMediaStream.listen((media) async {
        final url = media.content;
        if (url != null) {
          final fic = await db.queryFicForSource(url).getSingleOrNull();
          if (context.mounted) {
            if (fic != null) {
              unawaited(router.push(EditRoute(ficId: fic.id)));
            } else {
              unawaited(router.push(EditRoute(url: url)));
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
              unawaited(router.push(EditRoute(ficId: fic.id)));
            } else {
              unawaited(router.push(EditRoute(url: url)));
            }
          }
        }
      });

      return sub.cancel;
    }, const []);

    return M3ETheme(
      data: Themes.m3e,
      autoTheming: true,
      dynamicColoring: true,
      child: Builder(
        builder: (context) => MaterialApp.router(
          title: 'FicShelf',
          color: Theme.of(context).colorScheme.surface,
          theme: Theme.of(context),
          routerConfig: router.config(includePrefixMatches: true),
          builder: (context, child) {
            return BiometricGate(child: child!);
          },
        ),
      ),
    );
  }
}
