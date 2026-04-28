import 'package:auto_route/auto_route.dart';
import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/components/read_progress_control.dart';
import 'package:ficshelf/database/database.dart';
import 'package:flutter/material.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/utils/design_tokens.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';

class QuickUpdateSection extends StatelessWidget {
  final Fic fic;
  final bool flat;

  const QuickUpdateSection({super.key, required this.fic, this.flat = false});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: .hardEdge,
      elevation: flat ? 0 : 2,
      shape: flat
          ? RoundedRectangleBorder(
              borderRadius: .circular(AppRadius.md),
              side: const BorderSide(color: Colors.transparent),
            )
          : null,
      margin: .zero,
      child: InkWell(
        onTap: () => context.router.navigate(DetailsRoute(ficId: fic.id)),
        child: Row(
          crossAxisAlignment: .start,
          children: [
            FicCover(
              fic: fic,
              width: 80,
              height: 126,
              titleFontSize: AppTypeScale.caption,
              authorFontSize: AppTypeScale.tiny,
            ),
            const SizedBox(width: AppSpacing.md),
            Column(
              crossAxisAlignment: .start,
              children: [
                Column(
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      fic.title,
                      style: context.titleSmall?.copyWith(fontWeight: .bold),
                      maxLines: 1,
                      overflow: .ellipsis,
                    ),
                    Text(fic.author, style: context.bodySmall, maxLines: 1, overflow: .ellipsis),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                ReadProgressControl(fic: fic, compact: true),
              ],
            ).expanded(),
          ],
        ).paddingAll(AppSpacing.md),
      ),
    ).paddingAll(AppSpacing.xs);
  }
}

@widgetbook.UseCase(name: 'Default', type: QuickUpdateSection)
Widget buildQuickUpdateSectionUseCase(BuildContext context) {
  return QuickUpdateSection(
    fic: Fic(
      id: '1',
      title: 'Manacled',
      author: 'SenLinYu',
      words: 370000,
      chapters: 77,
      readChapter: 42,
      status: FicStatus.complete,
      readStatus: ReadStatus.reading,
      tags: '[]',
      isDeleted: false,
      addedAt: DateTime.now().toUtc(),
      modifiedAt: DateTime.now().toUtc(),
    ),
  );
}

