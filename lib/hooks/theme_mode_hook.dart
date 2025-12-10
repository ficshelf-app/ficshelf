import 'package:fic_tracker/hooks/global_state_hook.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

GlobalHookResult<ThemeMode> useThemeMode() => useGlobalState<ThemeMode>(
  'theme-mode',
  switch (SchedulerBinding.instance.platformDispatcher.platformBrightness) {
    .light => .light,
    .dark => .dark,
  },
);
