import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/fic_cover_image.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FicDetailCard extends StatelessWidget {
  final String title;
  final Fic? fic;
  final IconData icon;

  const FicDetailCard({
    super.key,
    required this.title,
    required this.fic,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: () {
          GoRouterHelper(context).push('/fic/${fic!.id}');
        },
        child: SizedBox(
          height: 100,
          child: Row(
            crossAxisAlignment: .center,
            children: [
              Icon(icon, size: 40, color: context.primary),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisAlignment: .start,
                  mainAxisSize: .max,
                  children: [
                    Text(title, style: context.bodyMedium),
                    Text(
                      fic!.title,
                      maxLines: 1,
                      style: context.titleMedium!.copyWith(fontWeight: .bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text('by ${fic!.author}', style: context.bodyMedium),
                    const Spacer(),
                    Text(
                      '${NumberFormat.decimalPattern().format(fic!.words)} words',
                      style: context.bodySmall,
                    ),
                  ],
                ).paddingOnly(right: 16),
              ),
              FicCoverImage(
                title: fic!.title,
                author: fic!.author,
                height: 100,
                width: 70,
                titleFontSize: 8,
                authorFontSize: 6,
              ),
            ],
          ),
        ).paddingAll(16.0),
      ),
    );
  }
}
