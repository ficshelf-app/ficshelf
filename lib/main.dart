import 'dart:io' show Platform;
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/screens/auth/biometric_gate.dart';
import 'package:ficshelf/services/auto_sync_service.dart';
import 'package:ficshelf/themes.dart';
import 'package:ficshelf/hooks/state_hooks.dart';
import 'package:ficshelf/services/connection_service.dart';
import 'package:ficshelf/services/user_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:share_handler/share_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_theme/system_theme.dart';

void main() async {
  await dotenv.load(fileName: ".env");
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  await SystemTheme.accentColor.load();
  await initializeSettingsPrefs();
  await UserService().initialize();
  await ConnectionService().initialize();
  if (UserService().currentUser.value?.isOnline == true) {
    await AutoSyncService().start();
  }
  runApp(const FicShelfApp());
}

class FicShelfApp extends HookWidget {
  const FicShelfApp({super.key});

  @override
  Widget build(BuildContext context) {
    final db = useDb();

    useEffect(() {
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return null;

      final sub = ShareHandlerPlatform.instance.sharedMediaStream.listen((SharedMedia media) async {
        final url = media.content;
        if (url != null) {
          final fic = await db.getFicForSource(url);
          if (fic != null) {
            router.push('/fics/edit', extra: {'ficToEdit': fic, 'ficIdToEdit': fic.id});
          } else {
            router.push('/fics/add?url=$url');
          }
        }
      });

      ShareHandlerPlatform.instance.getInitialSharedMedia().then((initialMedia) async {
        if (initialMedia != null) {
          final url = initialMedia.content;
          if (url != null) {
            final fic = await db.getFicForSource(url);
            if (fic != null) {
              router.push('/fics/edit', extra: {'ficToEdit': fic, 'ficIdToEdit': fic.id});
            } else {
              router.push('/fics/add?url=$url');
            }
          }
        }
      });

      return sub.cancel;
    }, const []);

    return MaterialApp.router(
      title: 'FicShelf',
      theme: Themes.lightTheme,
      darkTheme: Themes.darkTheme,
      routerConfig: router,
      builder: (context, child) => BiometricGate(child: child!),
    );
  }
}
