import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/branding_header.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

@RoutePage()
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomContentPadding = MediaQuery.of(context).padding.bottom;
    final scheme = M3ETheme.of(context).colorScheme;
    final typeScale = M3ETheme.of(context).typeScale;

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SingleChildScrollView(
        padding: .fromLTRB(24, 24, 24, bottomContentPadding),
        child: Column(
          children: [
            const BrandingHeader(subtitle: 'A modern fanfiction tracker', iconSize: 80),
            const SizedBox(height: 48),
            M3ECard(
              variant: M3ECardVariant.filled,
              color: scheme.surfaceContainerLow,
              padding: EdgeInsets.zero,
              child: M3EListItemScope(
                // Embedded items skip their own card wrapper, so supply the
                // stock list-item padding (16 horizontal, 8 vertical) here.
                child: Padding(
                  padding: const .symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    children: [
                      const M3EListItem(headline: 'Version', trailing: Text('1.0.0')),
                      M3EListItem(
                        headline: 'Source Code',
                        supportingText: 'github.com/ficshelf-app/ficshelf',
                        trailing: const Icon(M3EIcons.open_in_new, size: 20),
                        onTap: () => launchUrl(Uri.parse('https://github.com/ficshelf-app/ficshelf')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'FicShelf is designed to help you organize and track your fanfiction reading across different platforms.',
              textAlign: .center,
              style: typeScale.bodyLarge.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ).toCenter(),
    );
  }
}
