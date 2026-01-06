import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:global_state_hook/global_state_hook.dart';

class ThemeModeSerializer extends Serializer<ThemeMode> {
  @override
  // ignore: prefer_function_declarations_over_variables
  final ThemeMode Function(String str) deserialize = (str) =>
      ThemeMode.values.firstWhere((mode) => mode.name == str);
  @override
  // ignore: prefer_function_declarations_over_variables
  final String Function(ThemeMode value) serialize = (value) => value.name;
}

GlobalHookResult<ThemeMode> useThemeMode() => useGlobalState<ThemeMode>(
  'theme-mode',
  switch (SchedulerBinding.instance.platformDispatcher.platformBrightness) {
    .light => .light,
    .dark => .dark,
  },
  persisted: true,
  serializer: ThemeModeSerializer(),
);
