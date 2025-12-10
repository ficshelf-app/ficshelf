import 'package:dynamic_color/dynamic_color.dart';
import 'package:fic_tracker/hooks/theme_mode_hook.dart';
import 'package:fic_tracker/router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MainApp());
}

class MainApp extends HookWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = useThemeMode();

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        const fallbackSeed = Color(0xFF965ED7);

        final light =
            lightDynamic ?? ColorScheme.fromSeed(seedColor: fallbackSeed);
        final dark =
            darkDynamic ??
            ColorScheme.fromSeed(
              seedColor: fallbackSeed,
              brightness: Brightness.dark,
            );

        return MaterialApp.router(
          routerConfig: router,

          theme: ThemeData(
            useMaterial3: true,
            colorScheme: light,
            inputDecorationTheme: const InputDecorationTheme(
              border: OutlineInputBorder(),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: dark,
            inputDecorationTheme: const InputDecorationTheme(
              border: OutlineInputBorder(),
            ),
          ),
          themeMode: themeMode.value,
        );
      },
    );
  }
}
