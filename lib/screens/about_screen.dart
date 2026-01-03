import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/auth/branding_header.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            const BrandingHeader(subtitle: 'A modern fanfiction tracker', iconSize: 80),
            const SizedBox(height: 48),
            Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: context.outlineVariant),
              ),
              child: Column(
                children: [
                  const ListTile(title: Text('Version'), trailing: Text('0.1.1')),
                  ListTile(
                    title: const Text('Source Code'),
                    subtitle: const Text('github.com/ficshelf-app/ficshelf'),
                    trailing: const Icon(Icons.open_in_new, size: 20),
                    onTap: () => launchUrl(Uri.parse('https://github.com/ficshelf-app/ficshelf')),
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
              textAlign: TextAlign.center,
              style: context.bodyLarge?.copyWith(color: context.onSurfaceVariant),
            ),
          ],
        ),
      ).toCenter(),
    );
  }
}
