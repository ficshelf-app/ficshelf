import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/branding_header.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

@RoutePage()
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bottomContentPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SingleChildScrollView(
        padding: .fromLTRB(24, 24, 24, bottomContentPadding),
        child: Column(
          children: [
            const BrandingHeader(subtitle: 'A modern fanfiction tracker', iconSize: 80),
            const SizedBox(height: 48),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: .circular(16),
                side: BorderSide(color: context.outlineVariant),
              ),
              child: Column(
                children: [
                  const ListTile(title: Text('Version'), trailing: Text('1.0.0')),
                  ListTile(
                    title: const Text('Source Code'),
                    subtitle: const Text('github.com/ficshelf-app/ficshelf'),
                    trailing: const Icon(Icons.open_in_new, size: 20),
                    onTap: () => launchUrl(.parse('https://github.com/ficshelf-app/ficshelf')),
                    shape: RoundedRectangleBorder(
                      borderRadius: const .only(
                        bottomLeft: .circular(16),
                        bottomRight: .circular(16),
                      ),
                      side: BorderSide(color: context.outlineVariant),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'FicShelf is designed to help you organize and track your fanfiction reading across different platforms.',
              textAlign: .center,
              style: context.bodyLarge?.copyWith(color: context.onSurfaceVariant),
            ),
          ],
        ),
      ).toCenter(),
    );
  }
}
