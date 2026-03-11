import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';

class EditDangerZone extends StatelessWidget {
  final String ficId;
  final String title;
  final String author;

  const EditDangerZone({super.key, required this.ficId, required this.title, required this.author});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "Danger Zone", subtitle: "Destructive actions"),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: .circular(12),
              boxShadow: [
                BoxShadow(
                  color: context.error.alphaPercent(30),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: FilledButton.icon(
              onPressed: () async {
                final bool confirmDelete =
                    await showDialog<bool>(
                      context: context,
                      builder: (context) => CustomDialog(
                        icon: Icons.delete_outline_rounded,
                        title: 'Delete Fic?',
                        body:
                            'Are you sure you want to delete "$title" by $author?\n\nYou can restore it later from Settings > Deleted Fics.',
                        primaryActionLabel: 'Move to Trash',
                        primaryActionIcon: Icons.delete_sweep_outlined,
                        onPrimaryAction: () => Navigator.pop(context, true),
                        onSecondaryAction: () => Navigator.pop(context, false),
                        isDestructive: true,
                      ),
                    ) ??
                    false;

                if (confirmDelete) {
                  try {
                    final db = getIt<FicsDao>();
                    await db.deleteFic(ficId);
                    if (!context.mounted) return;
                    AppNotifications.showSuccess(context, 'Fic deleted successfully!');

                    context.router.popUntil(
                      (route) =>
                          route.settings.name != EditRoute.name &&
                          route.settings.name != DetailsRoute.name,
                    );
                  } catch (e, stackTrace) {
                    if (context.mounted) {
                      final errorReporter = getIt<ErrorReporter>();
                      errorReporter.handle(
                        e,
                        stackTrace,
                        context: context,
                        message: "Error deleting fic",
                      );
                    }
                  }
                }
              },
              icon: const Icon(Icons.delete_outline),
              label: const Text("Delete Fic"),
              style: FilledButton.styleFrom(
                backgroundColor: context.error,
                foregroundColor: context.onError,
                padding: const .all(16),
                shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
              ),
            ).paddingHorizontal(12),
          ),
        ],
      ),
    );
  }
}
