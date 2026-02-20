import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class DetailsMetadataSection extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;

  const DetailsMetadataSection({super.key, required this.isLoading, required this.fic});

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "Metadata", subtitle: "Additional info"),
      child: Card(
        margin: const .symmetric(horizontal: 8),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: .circular(12)),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isLoading)
              const Column(
                crossAxisAlignment: .stretch,
                spacing: 8,
                children: [
                  CustomShimmer(height: 14, width: 150),
                  CustomShimmer(height: 14, width: 120),
                  CustomShimmer(height: 14, width: 180),
                ],
              )
            else
              Column(
                crossAxisAlignment: .stretch,
                children: [
                  _MetadataRow(
                    label: "Words",
                    value: NumberFormat.decimalPattern().format(fic!.words),
                  ),
                  if (fic!.chapters != null)
                    _MetadataRow(label: "Chapters", value: fic!.chapters.toString()),
                  _MetadataRow(label: "Status", value: fic!.status.label),
                  _MetadataRow(
                    label: "Added",
                    value: DateFormat.yMMMd().format(fic!.addedAt.toLocal()),
                  ),
                  if (fic!.createdAt != null)
                    _MetadataRow(
                      label: "Created",
                      value: DateFormat.yMMMd().format(fic!.createdAt!.toLocal()),
                    ),
                  if (fic!.updatedAt != null)
                    _MetadataRow(
                      label: "Updated",
                      value: DateFormat.yMMMd().format(fic!.updatedAt!.toLocal()),
                    ),
                  if (fic!.source != null)
                    Row(
                      children: [
                        Text(
                          "Source: ",
                          style: context.bodySmall?.copyWith(color: context.onSurfaceVariant),
                        ),
                        Flexible(
                          child: InkWell(
                            onTap: !fic!.source!.startsWith("http")
                                ? null
                                : () async {
                                    final Uri uri = .parse(fic!.source!);
                                    if (!await launchUrl(uri)) {
                                      if (!context.mounted) return;
                                      AppNotifications.showError(
                                        context,
                                        'Could not launch ${fic!.source}',
                                      );
                                    }
                                  },
                            child: Text(
                              fic!.source!,
                              overflow: .ellipsis,
                              style: context.bodySmall?.copyWith(
                                color: fic!.source!.startsWith("http")
                                    ? context.primary
                                    : context.onSurfaceVariant,
                                decoration: fic!.source!.startsWith("http")
                                    ? TextDecoration.underline
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ).paddingOnly(top: 12),
                ],
              ),
          ],
        ).paddingAll(12),
      ),
    );
  }
}

class _MetadataRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetadataRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        Text(label, style: context.bodySmall?.copyWith(color: context.onSurfaceVariant)),
        Text(value, style: context.bodySmall?.copyWith(fontWeight: .bold)),
      ],
    ).paddingSymmetric(vertical: 4);
  }
}
