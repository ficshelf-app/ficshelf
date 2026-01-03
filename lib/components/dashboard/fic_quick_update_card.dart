import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fic/fic_cover_image.dart';
import 'package:ficshelf/components/fic/read_progress_control.dart';
import 'package:ficshelf/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class FicQuickUpdateCard extends StatelessWidget {
  final Fic fic;
  final bool compact;
  final bool flat;
  final VoidCallback? onUpdate;

  const FicQuickUpdateCard({
    super.key,
    required this.fic,
    this.onUpdate,
    this.compact = false,
    this.flat = false,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: flat ? 0 : 2,
      shape: flat
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: const BorderSide(color: Colors.transparent),
            )
          : null,
      child: InkWell(
        onTap: () {
          GoRouter.of(context).push('/fic/${fic.id}', extra: fic);
        },
        child: Row(
          crossAxisAlignment: .start,
          children: [
            FicCoverImage(
              title: fic.title,
              author: fic.author,
              width: 80,
              height: 126,
              titleFontSize: 10,
              authorFontSize: 8,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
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
                  const SizedBox(height: 8),
                  ReadProgressControl(fic: fic, onUpdate: onUpdate, compact: compact),
                ],
              ),
            ),
          ],
        ),
      ).paddingAll(12),
    );
  }
}
