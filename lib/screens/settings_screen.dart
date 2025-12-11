import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/hooks/refresh_trigger_hook.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
import 'package:fic_tracker/hooks/theme_mode_hook.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';

class SettingsScreen extends HookWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final client = useClient();
    final auth = useAuth();
    final user = useCurrentUser();
    final refreshTrigger = useRefreshTrigger();
    final brightness = useThemeMode();

    Future<void> exportData() async {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Exporting data...')));
      try {
        final String jsonString = jsonEncode(
          await client.from('fics').select().eq('user', user!.id).order('id'),
        );

        final String fileName =
            'fic_tracker_export_${DateTime.now().toIso8601String().split('.').first}.json';

        await FileSaver.instance.saveFile(
          name: fileName,
          bytes: utf8.encode(jsonString),
          mimeType: MimeType.json,
        );

        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Data exported to $fileName')));
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error exporting data: $e')));
        }
      }
    }

    Future<bool> importData() async {
      try {
        FilePickerResult? result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json'],
        );

        if (result != null && result.files.single.bytes != null) {
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Importing data...')));
          }

          final String jsonString = utf8.decode(result.files.single.bytes!);
          final List<dynamic> jsonList = jsonDecode(jsonString);

          await client.from('fics').upsert([
            for (final item in jsonList)
              {
                'user': user!.id,
                'title': item['title'],
                'author': item['author'],
                'words': item['words'],
                'source': item['source'].startsWith("NOLINK")
                    ? null
                    : item['source'],
                'description': item['description'],
                'chapters': item['chapters'],
                'status': item['status'] ?? "complete",
                'read_status': item['read_status'] ?? "unread",
                'created_at': item['created_at'] == null
                    ? null
                    : DateTime.parse(item['created_at']).toIso8601String(),
                'updated_at': item['updated_at'] == null
                    ? null
                    : DateTime.parse(item['updated_at']).toIso8601String(),
                'added_at': DateTime.parse(item['added_at']).toIso8601String(),
                'finished_at': item['finished_at'] == null
                    ? null
                    : DateTime.parse(item['finished_at']).toIso8601String(),
                'tags': item['tags'],
              },
          ]);

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Data imported successfully!')),
            );

            return true;
          }
        } else if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No file selected or file is empty.')),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error importing data: $e')));
        }
      }

      return false;
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.0,
            floating: true,
            pinned: true,
            automaticallyImplyLeading: false,
            backgroundColor: context.primary,
            foregroundColor: context.onPrimary,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                "Settings",
                style: context.headlineSmall?.copyWith(
                  color: context.onPrimary,
                ),
              ).paddingStart(8),
              background: Container(color: context.primary),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              Card(
                color: Theme.of(context).brightness == .dark
                    ? context.surfaceVariant
                    : null,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Account Details',
                      style: context.titleLarge?.copyWith(
                        color: context.onSurfaceVariant,
                      ),
                    ),
                    const Divider(height: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoRow(
                          context,
                          Icons.email,
                          'Email',
                          user!.email ?? 'N/A',
                        ),
                        _buildInfoRow(context, Icons.badge, 'User ID', user.id),
                        _buildInfoRow(
                          context,
                          Icons.calendar_today,
                          'Registered On',
                          user.createdAt,
                        ),
                      ],
                    ),
                  ],
                ).paddingAll(16.0),
              ).paddingSymmetric(vertical: 16.0, horizontal: 8),

              Card(
                color: Theme.of(context).brightness == .dark
                    ? context.surfaceVariant
                    : null,
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: Column(
                  children: [
                    ListTile(
                      leading: Icon(
                        Icons.brightness_medium,
                        color: context.onSurfaceVariant,
                      ),
                      title: Text('App Theme', style: context.bodyLarge),
                      subtitle: Text(
                        'Light, Dark, or System Default',
                        style: context.bodyMedium?.copyWith(
                          color: context.onSurfaceVariant,
                        ),
                      ),
                      trailing: Icon(
                        switch (brightness.value) {
                          .light => Icons.wb_sunny,
                          .dark => Icons.nightlight_round,
                          .system => throw UnimplementedError(),
                        },
                        size: 18,
                        color: context.onSurfaceVariant,
                      ),
                      onTap: () {
                        brightness.value = switch (brightness.value) {
                          .light => .dark,
                          .dark => .light,
                          .system => throw UnimplementedError(),
                        };
                      },
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: Icon(
                        Icons.download,
                        color: context.onSurfaceVariant,
                      ),
                      title: Text('Export Data', style: context.bodyLarge),
                      subtitle: Text(
                        'Export all your fic data to a JSON file',
                        style: context.bodyMedium?.copyWith(
                          color: context.onSurfaceVariant,
                        ),
                      ),
                      trailing: Icon(
                        Icons.arrow_forward_ios,
                        size: 18,
                        color: context.onSurfaceVariant,
                      ),
                      onTap: () => exportData(),
                    ),
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: Icon(
                        Icons.upload_file,
                        color: context.onSurfaceVariant,
                      ),
                      title: Text('Import Data', style: context.bodyLarge),
                      subtitle: Text(
                        'Import fic data from a JSON file',
                        style: context.bodyMedium?.copyWith(
                          color: context.onSurfaceVariant,
                        ),
                      ),
                      trailing: Icon(
                        Icons.arrow_forward_ios,
                        size: 18,
                        color: context.onSurfaceVariant,
                      ),
                      onTap: () async {
                        if (await importData()) {
                          refreshTrigger.value++;
                        }
                      },
                    ),
                    // Add more settings ListTiles here as needed
                  ],
                ),
              ).paddingSymmetric(horizontal: 8.0),
              ElevatedButton(
                onPressed: () async {
                  try {
                    await auth.signOut();

                    if (context.mounted) {
                      context.replace('/login');
                    }
                  } catch (e) {
                    // ignore: use_build_context_synchronously
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Error logging out: $e')),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.error,
                  foregroundColor: context.onError,
                  padding: const EdgeInsets.symmetric(vertical: 15.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
                child: Text(
                  'Log Out',
                  style: context.titleMedium?.copyWith(color: context.onError),
                ),
              ).paddingSymmetric(horizontal: 8.0, vertical: 20.0),
              const SizedBox(
                height: 40,
              ), // Provide some extra space at the bottom
            ]),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    IconData icon,
    String title,
    String value,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: context.onSurfaceVariant, size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: context.labelLarge?.copyWith(color: context.onSurface),
            ),
            Text(
              value,
              style: context.bodyMedium?.copyWith(
                color: context.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ],
    ).paddingSymmetric(vertical: 8.0);
  }
}
