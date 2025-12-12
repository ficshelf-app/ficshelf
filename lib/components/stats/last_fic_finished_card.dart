import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/display/custom_shimmer.dart';
import 'package:fic_tracker/components/fic/fic_cover_image.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class LastFicFinishedCard extends HookWidget {
  final int refreshTrigger;

  const LastFicFinishedCard({super.key, required this.refreshTrigger});

  @override
  Widget build(BuildContext context) {
    final client = useClient();
    final user = useCurrentUser();

    final latestFinishedFicFuture = useFuture(
      useMemoized(
        () => client
            .from('fics')
            .select()
            .eq('user', user!.id)
            .eq('read_status', 'finished')
            .order('finished_at')
            .limit(1)
            .single(),
        [refreshTrigger],
      ),
    );

    var isLoading =
        latestFinishedFicFuture.isLoading && !latestFinishedFicFuture.hasData;

    final latestFinishedFicDoc = latestFinishedFicFuture.data;

    final latestFinishedFic = latestFinishedFicDoc != null
        ? Fic.fromJson(latestFinishedFicDoc)
        : null;

    return Card(
      elevation: 2,
      color: Theme.of(context).brightness == .dark
          ? context.surfaceVariant
          : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: isLoading
            ? null
            : () {
                GoRouterHelper(context).push('/fic/${latestFinishedFic!.id}');
              },
        child: SizedBox(
          height: 100,
          child: Row(
            crossAxisAlignment: .center,
            children: [
              Icon(Icons.check_circle, size: 40, color: context.secondary),
              const SizedBox(width: 16),
              if (!isLoading)
                FicCoverImage(
                  title: latestFinishedFic!.title,
                  author: latestFinishedFic.author,
                  height: 100,
                  width: 70,
                  titleFontSize: 8,
                  authorFontSize: 6,
                ),
              const SizedBox(width: 16),
              Column(
                crossAxisAlignment: .start,
                mainAxisAlignment: .start,
                mainAxisSize: .max,
                children: !isLoading
                    ? [
                        Text("Last Fic Finished", style: context.bodyMedium),
                        Text(
                          latestFinishedFic?.title ?? "",
                          maxLines: 1,
                          style: context.titleMedium!.copyWith(
                            fontWeight: .bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        RichText(
                          text: TextSpan(
                            children: [
                              TextSpan(text: "by ", style: context.bodyMedium),
                              TextSpan(
                                text: latestFinishedFic?.author ?? "",
                                style: context.bodyMedium?.copyWith(
                                  color: context.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        Text(
                          'Finished on ${DateFormat.yMMMd().format(latestFinishedFic!.finishedAt!)}',
                          style: context.bodySmall,
                        ),
                      ]
                    : [
                        Text("Last Fic Finished", style: context.bodyMedium),
                        const CustomShimmer(height: 24, width: 75),
                        const SizedBox(height: 4),
                        const CustomShimmer(height: 14, width: 100),
                        const Spacer(),
                        const CustomShimmer(height: 12, width: 90),
                      ],
              ).expanded(),
            ],
          ),
        ).paddingAll(16.0),
      ),
    );
  }
}
