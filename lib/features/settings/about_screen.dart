import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/app_info.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/app_back_button.dart';
import 'package:ficshelf/core/widgets/branding_header.dart';
import 'package:flutter/foundation.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

@RoutePage()
class AboutScreen extends StatelessWidget {
  const new({super.key, @visibleForTesting this.showAndroidAppLink});

  final bool? showAndroidAppLink;

  @override
  Widget build(BuildContext context) {
    final bottomContentPadding = MediaQuery.paddingOf(context).bottom + AppSpacing.xl;
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;
    final includeAndroidApp = showAndroidAppLink ?? kIsWeb;

    return Scaffold(
      appBar: const M3EAppBar.top(leading: AppBackButton(), title: Text('About')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: .fromLTRB(AppSpacing.xl, AppSpacing.xl, AppSpacing.xl, bottomContentPadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                children: [
                  const BrandingHeader(subtitle: 'A modern fanfiction tracker', iconSize: 80),
                  const SizedBox(height: AppSpacing.xl * 2),
                  M3EList(
                    color: scheme.surfaceContainerLow,
                    itemCount: includeAndroidApp ? 4 : 3,
                    onTap: (index) => switch (index) {
                      1 => launchUrl(Uri(scheme: 'mailto', path: 'contact@ficshelf.app')),
                      2 => launchUrl(Uri.parse('https://github.com/ficshelf-app/ficshelf')),
                      3 when includeAndroidApp => launchUrl(
                        Uri.parse(latestReleasePageUrl),
                        mode: LaunchMode.externalApplication,
                      ),
                      _ => null,
                    },
                    itemBuilder: (context, index) => switch (index) {
                      0 => const M3EListItem(headline: 'Version', trailing: Text(appVersion)),
                      1 => const M3EListItem(
                        headline: 'Contact',
                        supportingText: 'contact@ficshelf.app',
                        trailing: Icon(M3EIcons.open_in_new, size: AppIconSize.md),
                      ),
                      2 => const M3EListItem(
                        headline: 'Source code',
                        supportingText: 'github.com/ficshelf-app/ficshelf',
                        trailing: Icon(M3EIcons.open_in_new, size: AppIconSize.md),
                      ),
                      _ => const M3EListItem(
                        headline: 'Android app',
                        supportingText: 'Better performance & native integrations on GitHub',
                        trailing: Icon(M3EIcons.open_in_new, size: AppIconSize.md),
                      ),
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    'FicShelf is designed to help you organize and track your fanfiction reading across different platforms.',
                    textAlign: .center,
                    style: typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
