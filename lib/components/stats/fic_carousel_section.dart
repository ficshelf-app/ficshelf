import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/components/fic/fic_cover_carousel.dart';
import 'package:ficshelf/components/fic/fic_see_all_cover.dart';
import 'package:ficshelf/hooks/error_hooks.dart';
import 'package:ficshelf/hooks/repository_hooks.dart';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class FicCarouselSection extends HookWidget {
  final int refreshTrigger;

  const FicCarouselSection({super.key, required this.refreshTrigger});

  @override
  Widget build(BuildContext context) {
    final repository = useFicRepository();
    final user = useCurrentUser();
    final errorReporter = useErrorReporter();
    final recentlyFinishedFicsFuture = useFuture(
      useMemoized(() => repository.getRecentlyFinishedFics(user!.id, 5), [refreshTrigger]),
    );

    final latestFicsFuture = useFuture(
      useMemoized(() => repository.getLatestUnreadFics(user!.id, 5), [refreshTrigger]),
    );

    final carouselSelected = useState("latest");

    final bool isLoading =
        (recentlyFinishedFicsFuture.isLoading && !recentlyFinishedFicsFuture.hasData) ||
        (latestFicsFuture.isLoading && !latestFicsFuture.hasData);

    final recentlyFinishedFics = recentlyFinishedFicsFuture.data ?? [];
    final latestFics = latestFicsFuture.data ?? [];

    if (recentlyFinishedFicsFuture.hasError) {
      errorReporter.handle(recentlyFinishedFicsFuture.error, recentlyFinishedFicsFuture.stackTrace);
    }

    if (latestFicsFuture.hasError) {
      errorReporter.handle(latestFicsFuture.error, latestFicsFuture.stackTrace);
    }

    useEffect(() {
      if (carouselSelected.value == "recentlyFinished" &&
          (!recentlyFinishedFicsFuture.hasData || !recentlyFinishedFicsFuture.data!.isNotEmpty)) {
        carouselSelected.value = "latest";
      }

      return null;
    }, [recentlyFinishedFicsFuture.data, latestFicsFuture.data]);

    final fics = switch (carouselSelected.value) {
      "recentlyFinished" => recentlyFinishedFics,
      _ => latestFics,
    };

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        (!isLoading
                ? Row(
                    spacing: 4,
                    children: [
                      ChoiceChip(
                        label: const Text("Just Added"),
                        visualDensity: .compact,
                        selected: carouselSelected.value == "latest",
                        onSelected: (value) =>
                            carouselSelected.value = value ? "latest" : carouselSelected.value,
                      ),
                      if (recentlyFinishedFics.isNotEmpty)
                        ChoiceChip(
                          label: const Text("Recently Finished"),
                          visualDensity: .compact,
                          selected: carouselSelected.value == "recentlyFinished",
                          onSelected: (value) => carouselSelected.value = value
                              ? "recentlyFinished"
                              : carouselSelected.value,
                        ),
                    ],
                  )
                : const CustomShimmer(width: 128, height: 20))
            .paddingStart(9),
        SizedBox(
          height: 208,
          child: FicCoverCarousel(
            fics: fics,
            seeAll: FicSeeAllCover(
              onTap: () {
                final readStatus = switch (carouselSelected.value) {
                  "recentlyFinished" => "finished",
                  _ => "unread",
                };
                GoRouter.of(context).go('/fics?readStatus=$readStatus');
              },
            ),
          ),
        ),
      ],
    );
  }
}
