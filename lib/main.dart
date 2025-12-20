import 'package:ficshelf/hooks/theme_mode_hook.dart';
import 'package:ficshelf/router.dart';
import 'package:ficshelf/screens/auth/biometric_gate.dart';
import 'package:ficshelf/themes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:global_state_hook/global_state_hook.dart';
import 'package:share_handler/share_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:system_theme/system_theme.dart';

void main() async {
  await dotenv.load(fileName: ".env");
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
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

    useEffect(() {
      try {
        final sub = ShareHandlerPlatform.instance.sharedMediaStream.listen((SharedMedia media) {
          final url = media.content;
          if (url != null) {
            router.go("/");
            router.push('/fics/add?url=$url');
          }
        });

        ShareHandlerPlatform.instance.getInitialSharedMedia().then((initialMedia) {
          if (initialMedia != null) {
            final url = initialMedia.content;
            if (url != null) {
              router.go("/");
              router.push('/fics/add?url=$url');
            }
          }
        });
        return sub.cancel;
      } catch (e) {
        debugPrint("Sharing not supported by platform");
      }

      return null;
    }, const []);

    return BiometricGate(
      child: MaterialApp.router(
        title: 'FicShelf',
        theme: Themes.lightTheme,
        darkTheme: Themes.darkTheme,
        themeMode: themeMode.value,
        routerConfig: router,
      ),
    );
  }
}
