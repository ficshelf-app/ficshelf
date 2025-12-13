import 'package:fic_tracker/hooks/theme_mode_hook.dart';
import 'package:fic_tracker/router.dart';
import 'package:fic_tracker/screens/auth/biometric_gate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:global_state_hook/global_state_hook.dart';
import 'package:system_theme/system_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://REDACTED.supabase.co',
    anonKey:
        'REDACTED_JWT',
  );

  await GlobalStateHook.init();
  await SystemTheme.accentColor.load();
  runApp(const MainApp());
}

class MainApp extends HookWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = useThemeMode();

    return BiometricGate(
      child: MaterialApp.router(
        routerConfig: router,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: SystemTheme.accentColor.accent,
          brightness: .light,
          inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        ),
        darkTheme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: SystemTheme.accentColor.accent,
          brightness: .dark,
          inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        ),
        themeMode: themeMode.value,
      ),
    );
  }
}
