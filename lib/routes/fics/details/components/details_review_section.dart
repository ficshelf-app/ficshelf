import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/app_section.dart';
import 'package:ficshelf/components/app_section_header.dart';
import 'package:ficshelf/components/custom_shimmer.dart';
import 'package:ficshelf/components/fields/star_rating_form_field.dart';
import 'package:ficshelf/database/database.dart';
import 'package:ficshelf/database/fics_dao.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:ficshelf/models/fic_status.dart';
import 'package:ficshelf/models/read_status.dart';

class DetailsReviewSection extends StatelessWidget {
  final bool isLoading;
  final Fic? fic;
  final String ficId;

  const DetailsReviewSection({
    super.key,
    required this.isLoading,
    required this.fic,
    required this.ficId,
  });

  @override
  Widget build(BuildContext context) {
    return AppSection(
      header: const AppSectionHeader(title: "Review", subtitle: "Your thoughts"),
      child: Card(
        margin: const .symmetric(horizontal: 8),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: .circular(12)),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isLoading)
              const CustomShimmer(height: 40, width: .infinity)
            else
              StarRatingFormField(
                value: fic?.rating ?? 0,
                onChanged: (v) async {
                  try {
                    final db = getIt<FicsDao>();
                    await db.updateRating(ficId, v == 0 ? null : v);
                  } catch (e, stackTrace) {
                    if (context.mounted) {
                      final errorReporter = getIt<ErrorReporter>();
                      errorReporter.handle(
                        e,
                        stackTrace,
                        context: context,
                        message: "Error updating rating",
                      );
                    }
                  }
                },
              ).toCenter(),
            const SizedBox(height: 12),
            if (isLoading)
              const CustomShimmer(height: 14, width: 100).toCenter()
            else
              Text(
                fic?.review?.isNotEmpty == true ? fic!.review! : "No review yet.",
                textAlign: .center,
                style: context.bodyMedium?.copyWith(
                  fontStyle: fic?.review?.isNotEmpty == true ? null : FontStyle.italic,
                  color: context.onSurfaceVariant,
                ),
              ),
          ],
        ).paddingAll(12),
      ),
    );
  }
}

@widgetbook.UseCase(name: 'Default', type: DetailsReviewSection)
Widget buildDetailsReviewSectionUseCase(BuildContext context) {
  return DetailsReviewSection(
    isLoading: false,
    fic: Fic(
      id: '1',
      title: 'Sample',
      author: 'Author',
      words: 1000,
      status: FicStatus.complete,
      readStatus: ReadStatus.finished,
      rating: 9,
      review: 'An absolutely stunning piece of literature. A must-read for everyone.',
      tags: '[]',
      isDeleted: false,
      addedAt: DateTime.now().toUtc(),
      modifiedAt: DateTime.now().toUtc(),
    ),
    ficId: '1',
  );
}

@widgetbook.UseCase(name: 'No Review', type: DetailsReviewSection)
Widget buildDetailsReviewSectionNoReviewUseCase(BuildContext context) {
  return DetailsReviewSection(
    isLoading: false,
    fic: Fic(
      id: '1',
      title: 'Sample',
      author: 'Author',
      words: 1000,
      status: FicStatus.complete,
      readStatus: ReadStatus.finished,
      rating: 0,
      review: null,
      tags: '[]',
      isDeleted: false,
      addedAt: DateTime.now().toUtc(),
      modifiedAt: DateTime.now().toUtc(),
    ),
    ficId: '1',
  );
}

