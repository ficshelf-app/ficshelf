import 'package:ficshelf/core/utils/settings.dart';
import 'package:ficshelf/features/settings/widgets/ao3_settings_sheet.dart';
import 'package:ficshelf/features/settings/widgets/bookfusion_settings_sheet.dart';
import 'package:ficshelf/features/settings/widgets/ffn_settings_sheet.dart';
import 'package:ficshelf/injector.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';

typedef IntegrationsControllerState = ({
  bool hasBookFusionApiKey,
  bool hasAo3SessionToken,
  bool hasFfnSession,
  bool fichubEnabled,
  bool raceSources,
  VoidCallback onOpenBookFusionSettings,
  VoidCallback onOpenAo3Settings,
  VoidCallback onOpenFfnSettings,
  ValueChanged<bool> onFichubToggled,
  ValueChanged<bool> onRaceSourcesToggled,
});

IntegrationsControllerState useIntegrationsController() {
  final context = useContext();
  final settings = getIt<Settings>();

  return (
    hasBookFusionApiKey: useValueListenable(settings.hasBookFusionApiKey),
    hasAo3SessionToken: useValueListenable(settings.hasAo3SessionToken),
    hasFfnSession: useValueListenable(settings.hasFfnSession),
    fichubEnabled: useValueListenable(settings.fichubEnabled),
    raceSources: useValueListenable(settings.raceSources),
    onOpenBookFusionSettings: () => showBookFusionSettingsSheet(context, settings),
    onOpenAo3Settings: () => showAo3SessionSettingsSheet(context, settings),
    onOpenFfnSettings: () => showFfnSessionSettingsSheet(context, settings),
    onFichubToggled: (value) => settings.fichubEnabled.value = value,
    onRaceSourcesToggled: (value) => settings.raceSources.value = value,
  );
}
