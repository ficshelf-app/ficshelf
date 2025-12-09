import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/models/refresh_required.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:file_saver/file_saver.dart';
import 'package:fic_tracker/models/fic.dart';

class SettingsScreen extends HookWidget {
  const SettingsScreen({super.key});

  Future<Map<String, dynamic>> _fetchUserData(String uid) async {
    final docSnapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();
    return docSnapshot.data() ?? {};
  }

  Future<void> _exportData(BuildContext context, String uid) async {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Exporting data...')));
    try {
      final QuerySnapshot<Map<String, dynamic>> snapshot =
          await FirebaseFirestore.instance
              .collection('fics')
              .where('addedBy', isEqualTo: uid)
              .get();

      final List<Fic> fics = snapshot.docs
          .map((doc) => Fic.fromJson(doc.id, doc.data()))
          .toList();

      final List<Map<String, dynamic>> jsonList = fics
          .map((fic) => fic.toJson())
          .toList();

      final String jsonString = jsonEncode(jsonList);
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

  Future<bool> _importData(BuildContext context, String uid) async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (result != null && result.files.single.bytes != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Importing data...')));
        final String jsonString = utf8.decode(result.files.single.bytes!);
        final List<dynamic> jsonList = jsonDecode(jsonString);

        final WriteBatch batch = FirebaseFirestore.instance.batch();
        final CollectionReference ficsCollection = FirebaseFirestore.instance
            .collection('fics');

        for (final item in jsonList) {
          final Map<String, dynamic> ficData = Map<String, dynamic>.from(item);
          ficData['addedBy'] = uid;
          ficData['added'] = ficData["added"] == null
              ? null
              : DateTime.parse(ficData['added']);
          ficData['created'] = ficData["created"] == null
              ? null
              : DateTime.parse(ficData['created']);
          ficData['updated'] = ficData["updated"] == null
              ? null
              : DateTime.parse(ficData['updated']);
          ficData['finished'] = ficData["finished"] == null
              ? null
              : DateTime.parse(ficData['finished']);

          if (ficData['id'] != null) {
            final String docId = ficData['id'];
            ficData.remove('id');
            batch.set(
              ficsCollection.doc(docId),
              ficData,
              SetOptions(merge: true),
            );
          } else {
            batch.set(ficsCollection.doc(), ficData);
          }
        }
        await batch.commit();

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

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    final refreshTrigger = useRefreshTrigger();

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Settings')),
        body: const Center(child: Text('Please log in to view settings.')),
      );
    }

    final userDataFuture = useMemoized(() => _fetchUserData(user.uid), [
      user.uid,
    ]);
    final userDataSnapshot = useFuture(userDataFuture);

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
              ).paddingStart(16),
              background: Container(color: context.primary),
            ),
          ),
          SliverList(
            delegate: SliverChildListDelegate([
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Card(
                  color: context.surfaceVariant,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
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
                        userDataSnapshot.connectionState ==
                                ConnectionState.waiting
                            ? const Center(child: CircularProgressIndicator())
                            : userDataSnapshot.hasError
                            ? Center(
                                child: Text('Error: ${userDataSnapshot.error}'),
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildInfoRow(
                                    context,
                                    Icons.email,
                                    'Email',
                                    user.email ?? 'N/A',
                                  ),
                                  _buildInfoRow(
                                    context,
                                    Icons.badge,
                                    'User ID',
                                    user.uid,
                                  ),
                                  _buildInfoRow(
                                    context,
                                    Icons.calendar_today,
                                    'Registered On',
                                    () {
                                      final Timestamp? registeredOnTimestamp =
                                          userDataSnapshot
                                              .data?['registeredOn'];
                                      if (registeredOnTimestamp != null) {
                                        return DateFormat.yMMMd().format(
                                          registeredOnTimestamp.toDate(),
                                        );
                                      }
                                      return 'N/A';
                                    }(),
                                  ),
                                ],
                              ),
                      ],
                    ),
                  ),
                ),
              ),

              // General Settings Section
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Card(
                  color: context.surfaceVariant,
                  elevation: 0,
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
                          Icons.arrow_forward_ios,
                          size: 18,
                          color: context.onSurfaceVariant,
                        ),
                        onTap: () {
                          // TODO: Implement theme selection
                        },
                      ),
                      const Divider(indent: 16, endIndent: 16),
                      ListTile(
                        leading: Icon(
                          Icons.notifications,
                          color: context.onSurfaceVariant,
                        ),
                        title: Text('Notifications', style: context.bodyLarge),
                        subtitle: Text(
                          'Manage notification preferences',
                          style: context.bodyMedium?.copyWith(
                            color: context.onSurfaceVariant,
                          ),
                        ),
                        trailing: Icon(
                          Icons.arrow_forward_ios,
                          size: 18,
                          color: context.onSurfaceVariant,
                        ),
                        onTap: () {
                          // TODO: Implement notification settings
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
                        onTap: () => _exportData(context, user.uid),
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
                          if (await _importData(context, user.uid)) {
                            refreshTrigger.value++;
                          }
                        },
                      ),
                      // Add more settings ListTiles here as needed
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 20.0,
                ),
                child: ElevatedButton(
                  onPressed: () async {
                    try {
                      await FirebaseAuth.instance.signOut();
                      if (context.mounted) {
                        context.replace('/login');
                      }
                    } catch (e) {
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
                    style: context.titleMedium?.copyWith(
                      color: context.onError,
                    ),
                  ),
                ),
              ),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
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
      ),
    );
  }
}
