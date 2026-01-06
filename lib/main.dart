import 'dart:io' show Platform;

import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/hooks/theme_mode_hook.dart';
import 'package:ficshelf/repositories/fic_repository.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/screens/auth/biometric_gate.dart';
import 'package:ficshelf/themes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:global_state_hook/global_state_hook.dart';
import 'package:share_handler/share_handler.dart';
import 'package:system_theme/system_theme.dart';

void main() async {
  await dotenv.load(fileName: ".env");
  WidgetsFlutterBinding.ensureInitialized();
  await FicRepository.initialize(
    url: dotenv.env["SUPABASE_URL"]!,
    anonKey: dotenv.env["SUPABASE_ANON_KEY"]!,
  );
  await GlobalStateHook.init();
  await SystemTheme.accentColor.load();
  runApp(const FicShelfApp());
}

class FicShelfApp extends HookWidget {
  const FicShelfApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = useThemeMode();
    final repository = useFicRepository();

    useEffect(() {
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return null;

      final sub = ShareHandlerPlatform.instance.sharedMediaStream.listen((SharedMedia media) async {
        final url = media.content;
        if (url != null) {
          final fic = await repository.getFicForSource(url);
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
            final fic = await repository.getFicForSource(url);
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
      themeMode: themeMode.value,
      routerConfig: router,
      builder: (context, child) => BiometricGate(child: child!),
    );
  }
}
