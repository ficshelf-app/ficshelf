import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/hooks/biometric_setting_hook.dart';
import 'package:ficshelf/hooks/refresh_trigger_hook.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';
import 'package:ficshelf/hooks/theme_mode_hook.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:intl/intl.dart';
import 'package:legalize/legalize.dart';

class SettingsScreen extends HookWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repository = useFicRepository();
    final auth = useAuth();
    final user = useCurrentUser();
    final refreshTrigger = useRefreshTrigger();
    final brightness = useThemeMode();
    final biometricSetting = useBiometricSetting();

    Future<void> exportData() async {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Exporting data...')));
      try {
        final data = await repository.exportUserData(user!.id);
        final String jsonString = jsonEncode(data);

        final String fileName = legalizeFilename(
          'ficshelf_export_${DateTime.now().toIso8601String().split('.').first}',
        );

        final String? path = await FileSaver.instance.saveAs(
          name: fileName,
          bytes: utf8.encode(jsonString),
          fileExtension: 'json',
          mimeType: MimeType.json,
        );

        if (context.mounted) {
          if (path != null && path.isNotEmpty) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text('Data exported to $path')));
          } else {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Export cancelled.')));
          }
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

          await repository.importUserData([
            for (final item in jsonList)
              {
                'user': user!.id,
                'title': item['title'],
                'author': item['author'],
                'words': item['words'],
                'source': item['source'].startsWith("NOLINK") ? null : item['source'],
                'description': item['description'],
                'chapters': item['chapters'],
                'status': item['status'] ?? "complete",
                'read_status': item['read_status'] ?? "unread",
                'created_at': item['created_at']?.convert(DateTime.parse)?.toIso8601String(),
                'updated_at': item['updated_at']?.convert(DateTime.parse)?.toIso8601String(),
                'added_at': DateTime.parse(item['added_at']).toIso8601String(),
                'finished_at': item['finished_at']?.convert(DateTime.parse)?.toIso8601String(),
                'tags': item['tags'],
              },
          ]);

          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Data imported successfully!')));

            return true;
          }
        } else if (context.mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text('No file selected or file is empty.')));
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

    Widget buildInfoRow(IconData icon, String title, String value) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: context.labelLarge?.copyWith(color: context.onSurface)),
              Text(value, style: context.bodyMedium),
            ],
          ),
        ],
      ).paddingSymmetric(vertical: 8.0);
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200.0,
            floating: true,
            pinned: true,
            automaticallyImplyLeading: false,
            backgroundColor: context.surface,
            flexibleSpace: FlexibleSpaceBar(
              title: Text("Settings", style: context.headlineSmall).paddingStart(8),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              Card(
                clipBehavior: .hardEdge,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: .circular(12.0)),
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.upload),
                      title: Text('Import Data', style: context.bodyLarge),
                      subtitle: Text('Import fic data from a JSON file', style: context.bodyMedium),
                      visualDensity: .compact,
                      onTap: () async {
                        if (await importData()) {
                          refreshTrigger.value++;
                        }
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.download),
                      title: Text('Export Data', style: context.bodyLarge),
                      subtitle: Text(
                        'Export all your fic data to a JSON file',
                        style: context.bodyMedium,
                      ),
                      visualDensity: .compact,
                      onTap: () => exportData(),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(switch (brightness.value) {
                        .light => Icons.wb_sunny,
                        .dark => Icons.nightlight_round,
                        .system => throw UnimplementedError(),
                      }),
                      title: Text('App Theme', style: context.bodyLarge),
                      visualDensity: .compact,
                      subtitle: Text('Light, Dark, or System Default', style: context.bodyMedium),
                      onTap: () {
                        brightness.value = switch (brightness.value) {
                          .light => .dark,
                          .dark => .light,
                          .system => throw UnimplementedError(),
                        };
                      },
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.fingerprint),
                      visualDensity: .compact,
                      title: Text('Fingerprint Lock', style: context.bodyLarge),
                      subtitle: Text('Lock the app on startup', style: context.bodyMedium),
                      value: biometricSetting.isEnabled,
                      onChanged: biometricSetting.isAvailable ? biometricSetting.setEnabled : null,
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.info_outline),
                      title: Text('About FicShelf', style: context.bodyLarge),
                      visualDensity: .compact,
                      onTap: () => GoRouter.of(context).push('/about'),
                    ),
                  ],
                ),
              ).paddingLTRB(8, 16, 8, 8),

              Card(
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Account', style: context.titleLarge),
                    const Divider(height: 20),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        buildInfoRow(Icons.email, 'Email', user!.email ?? 'N/A'),
                        buildInfoRow(Icons.badge, 'User ID', user.id),
                        buildInfoRow(
                          Icons.calendar_today,
                          'Registered On',
                          DateFormat.yMMMd().format(DateTime.parse(user.createdAt)),
                        ),
                      ],
                    ),
                  ],
                ).paddingLTRB(16.0, 16.0, 16.0, 8),
              ).paddingHorizontal(8),

              ElevatedButton(
                onPressed: () async {
                  try {
                    await auth.signOut();

                    if (context.mounted) {
                      context.replace('/login');
                    }
                  } catch (e) {
                    if (!context.mounted) return;

                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Error logging out: $e')));
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: context.error,
                  foregroundColor: context.onError,
                  padding: const EdgeInsets.symmetric(vertical: 15.0),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
                ),
                child: Text(
                  'Log Out',
                  style: context.titleMedium?.copyWith(color: context.onError),
                ),
              ).paddingSymmetric(horizontal: 12, vertical: 12),
              const SizedBox(height: 40),
            ]),
          ),
        ],
      ),
    );
  }
}
