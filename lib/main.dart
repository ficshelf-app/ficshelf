import 'dart:io' show Platform;
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/routes/auth/biometric_gate.dart';
import 'package:ficshelf/themes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:share_handler/share_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_theme/system_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  await SystemTheme.accentColor.load();
  await configureDependencies();
  runApp(const FicShelfApp());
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

    return MaterialApp.router(
      title: 'FicShelf',
      theme: Themes.lightTheme,
      darkTheme: Themes.darkTheme,
      routerConfig: router.config(includePrefixMatches: true),
      builder: (context, child) => BiometricGate(child: child!),
    );
  }
}
