import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/components/fic_cover.dart';
import 'package:ficshelf/components/read_progress_control.dart';
import 'package:ficshelf/database/database.dart';
import 'package:flutter/material.dart';
import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/router.gr.dart';

class FicQuickUpdateCard extends StatelessWidget {
  final Fic fic;
  final bool compact;
  final bool flat;

  const FicQuickUpdateCard({super.key, required this.fic, this.compact = false, this.flat = false});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: flat ? 0 : 2,
      shape: flat
          ? RoundedRectangleBorder(
              borderRadius: .circular(12),
              side: const BorderSide(color: Colors.transparent),
            )
          : null,
      child: InkWell(
        onTap: () {
          context.router.push(FicDetailsRoute(ficId: fic.id));
        },
        child: Row(
          crossAxisAlignment: .start,
          children: [
            FicCover(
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
                  ReadProgressControl(fic: fic, compact: compact),
                ],
              ),
            ),
          ],
        ),
      ).paddingAll(12),
    );
  }
}
