import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/utils/app_notifications.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';

class DetailsMetadataSection extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;

  const DetailsMetadataSection({super.key, required this.isLoading, required this.fic});

  @override
  Widget build(BuildContext context) {
    final numberFormatter = NumberFormat.decimalPattern();
    final metadataTone = context.semanticColors.metadata;

    return AppSection(
      header: const AppSectionHeader(title: "More Details", subtitle: "Additional info"),
      child: Card(
        margin: const .symmetric(horizontal: AppSpacing.sm),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: .circular(AppRadius.md)),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isLoading)
              const Column(
                crossAxisAlignment: .stretch,
                spacing: AppSpacing.sm,
                children: [
                  CustomShimmer(height: 96, width: .infinity, radius: AppRadius.lg),
                  Row(
                    children: [
                      Expanded(
                        child: CustomShimmer(height: 88, width: .infinity, radius: AppRadius.lg),
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: CustomShimmer(height: 88, width: .infinity, radius: AppRadius.lg),
                      ),
                    ],
                  ),
                  CustomShimmer(height: 48, width: .infinity, radius: AppRadius.lg),
                  Row(
                    children: [
                      Expanded(
                        child: CustomShimmer(height: 76, width: .infinity, radius: AppRadius.lg),
                      ),
                      SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: CustomShimmer(height: 76, width: .infinity, radius: AppRadius.lg),
                      ),
                    ],
                  ),
                  CustomShimmer(height: 76, width: .infinity, radius: AppRadius.lg),
                ],
              )
            else
              Column(
                crossAxisAlignment: .stretch,
                children: [
                  Row(
                    children: [
                      _MetadataStatCard(
                        label: "Words",
                        value: numberFormatter.format(fic!.words),
                        icon: Icons.notes_rounded,
                      ).expanded(),
                      const SizedBox(width: AppSpacing.sm),
                      _MetadataStatCard(
                        label: "Chapters",
                        value: fic!.chapters?.toString() ?? "Unknown",
                        icon: Icons.format_list_numbered_rounded,
                      ).expanded(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _MetadataHeroStat(
                    label: "Status",
                    value: fic!.status.label,
                    icon: switch (fic!.status) {
                      .complete => Icons.done_rounded,
                      .ongoing => Icons.autorenew_rounded,
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: [
                      _MetadataDateCard(
                        label: "Created",
                        value: _formatDate(fic!.createdAt),
                      ).expanded(),
                      const SizedBox(width: AppSpacing.sm),
                      _MetadataDateCard(
                        label: "Updated",
                        value: _formatDate(fic!.updatedAt),
                      ).expanded(),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _MetadataDateCard(label: "Added", value: _formatDate(fic!.addedAt), isWide: true),
                  if (fic!.source != null)
                    Container(
                          decoration: BoxDecoration(
                            color: context.surface.alphaPercent(72),
                            borderRadius: .circular(AppRadius.lg),
                            border: Border.all(color: context.outline.alphaPercent(8)),
                          ),
                          clipBehavior: .antiAlias,
                          child: Row(
                            crossAxisAlignment: .center,
                            children: [
                              Container(
                                padding: const .all(AppSpacing.xs + AppSpacing.xxs),
                                decoration: BoxDecoration(
                                  color: metadataTone.container.alphaPercent(40),
                                  borderRadius: .circular(AppRadius.round),
                                ),
                                child: Icon(
                                  Icons.link_rounded,
                                  size: 16,
                                  color: metadataTone.color,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Column(
                                crossAxisAlignment: .start,
                                children: [
                                  Text(
                                    "Source",
                                    style: context.labelMedium?.copyWith(
                                      color: context.onSurfaceVariant,
                                      fontWeight: .w600,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.xxs),
                                  Text(
                                    fic!.source!,
                                    overflow: .ellipsis,
                                    maxLines: 2,
                                    style: context.bodySmall?.copyWith(
                                      color: fic!.source!.startsWith("http")
                                          ? metadataTone.color
                                          : context.onSurface,
                                      decoration: fic!.source!.startsWith("http")
                                          ? TextDecoration.underline
                                          : null,
                                    ),
                                  ),
                                ],
                              ).expanded(),
                            ],
                          ).paddingAll(AppSpacing.md),
                        )
                        .onTap(() async {
                          if (fic?.source?.startsWith("http") != true) return;

                          final Uri uri = .parse(fic!.source!);
                          if (!await launchUrl(uri)) {
                            if (!context.mounted) return;
                            AppNotifications.showError(context, 'Could not launch ${fic!.source}');
                          }
                        })
                        .paddingOnly(top: AppSpacing.sm),
                ],
              ),
          ],
        ).paddingAll(AppSpacing.md),
      ),
    );
  }

  String _formatDate(DateTime? value) {
    if (value == null) return "Unknown";
    return DateFormat.yMMMd().format(value.toLocal());
  }
}

@widgetbook.UseCase(name: 'Default', type: DetailsMetadataSection)
Widget buildDetailsMetadataSectionUseCase(BuildContext context) {
  return DetailsMetadataSection(
    isLoading: false,
    fic: Fic(
      id: '1',
      title: 'Manacled',
      author: 'SenLinYu',
      words: 370000,
      chapters: 77,
      source: 'https://archiveofourown.org/works/14454174',
      status: FicStatus.complete,
      readStatus: ReadStatus.finished,
      tags: '[]',
      isDeleted: false,
      createdAt: DateTime(2018, 5, 25),
      updatedAt: DateTime(2019, 8, 19),
      addedAt: DateTime.now().subtract(const Duration(days: 30)),
      modifiedAt: DateTime.now().toUtc(),
    ),
  );
}

class _MetadataHeroStat extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetadataHeroStat({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    final metadataTone = context.semanticColors.metadata;

    return Container(
      decoration: BoxDecoration(
        color: context.surface.alphaPercent(72),
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: context.outline.alphaPercent(8)),
      ),
      child: Row(
        children: [
          Container(
            padding: const .all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: metadataTone.container.alphaPercent(45),
              borderRadius: .circular(AppRadius.round),
            ),
            child: Icon(icon, color: metadataTone.color, size: 18),
          ),
          const SizedBox(width: AppSpacing.md),
          Column(
            crossAxisAlignment: .start,
            children: [
              Text(
                label,
                style: context.labelMedium?.copyWith(
                  color: context.onSurfaceVariant,
                  fontWeight: .w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(value, style: context.titleMedium?.copyWith(fontWeight: .w800)),
            ],
          ).expanded(),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}

class _MetadataStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetadataStatCard({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surface.alphaPercent(72),
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: context.outline.alphaPercent(8)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Icon(icon, size: 18, color: context.onSurfaceVariant),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: context.labelMedium?.copyWith(
              color: context.onSurfaceVariant,
              fontWeight: .w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xxs),
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: Text(value, style: context.titleLarge?.copyWith(fontWeight: .w800)),
          ),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}

class _MetadataDateCard extends StatelessWidget {
  final String label;
  final String value;
  final bool isWide;

  const _MetadataDateCard({required this.label, required this.value, this.isWide = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surface.alphaPercent(72),
        borderRadius: .circular(AppRadius.lg),
        border: Border.all(color: context.outline.alphaPercent(8)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            label,
            style: context.labelMedium?.copyWith(
              color: context.onSurfaceVariant,
              fontWeight: .w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(value, style: context.titleMedium?.copyWith(fontWeight: .w700)),
        ],
      ).paddingAll(AppSpacing.md),
    );
  }
}
