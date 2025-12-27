import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:ficshelf/components/display/custom_shimmer.dart';
import 'package:ficshelf/components/fic/fic_cover_carousel.dart';
import 'package:ficshelf/components/fic/fic_see_all_cover.dart';
import 'package:ficshelf/hooks/supabase_hooks.dart';
import 'package:ficshelf/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class FicCarouselSection extends HookWidget {
  final int refreshTrigger;

  const FicCarouselSection({super.key, required this.refreshTrigger});

  @override
  Widget build(BuildContext context) {
    final client = useClient();
    final user = useCurrentUser();
    final readingFicsFuture = useFuture(
      useMemoized(
        () => client
            .from('fics')
            .select()
            .eq('user', user!.id)
            .eq('read_status', 'reading')
            .order('added_at')
            .limit(5),
        [refreshTrigger],
      ),
    );

    final recentlyFinishedFicsFuture = useFuture(
      useMemoized(
        () => client
            .from('fics')
            .select()
            .eq('user', user!.id)
            .eq('read_status', 'finished')
            .order('finished_at', ascending: false)
            .limit(5),
        [refreshTrigger],
      ),
    );

    final latestFicsFuture = useFuture(
      useMemoized(
        () => client
            .from('fics')
            .select()
            .eq('user', user!.id)
            .eq('read_status', 'unread')
            .order('added_at')
            .limit(5),
        [refreshTrigger],
      ),
    );

    final carouselSelected = useState("latest");

    final bool isLoading =
        (readingFicsFuture.isLoading && !readingFicsFuture.hasData) ||
        (recentlyFinishedFicsFuture.isLoading && !recentlyFinishedFicsFuture.hasData) ||
        (latestFicsFuture.isLoading && !latestFicsFuture.hasData);

    final readingFics = readingFicsFuture.data?.map(Fic.fromJson).toList() ?? [];
    final recentlyFinishedFics = recentlyFinishedFicsFuture.data?.map(Fic.fromJson).toList() ?? [];
    final latestFics = latestFicsFuture.data?.map(Fic.fromJson).toList() ?? [];

    if (readingFicsFuture.hasError) {
      debugPrint("inProgressFicsFuture error: ${readingFicsFuture.error}");
    }

    if (recentlyFinishedFicsFuture.hasError) {
      debugPrint("recentlyFinishedFicsFuture error: ${recentlyFinishedFicsFuture.error}");
    }

    if (latestFicsFuture.hasError) {
      debugPrint("latestFicsFuture error: ${latestFicsFuture.error}");
    }

    useEffect(() {
      if (readingFicsFuture.hasData && readingFicsFuture.data!.isNotEmpty) {
        carouselSelected.value = "reading";
      } else if (recentlyFinishedFicsFuture.hasData &&
          recentlyFinishedFicsFuture.data!.isNotEmpty) {
        carouselSelected.value = "recentlyFinished";
      } else {
        carouselSelected.value = "latest";
      }

      return null;
    }, [readingFicsFuture.data, recentlyFinishedFicsFuture.data, latestFicsFuture.data]);

    final fics = switch (carouselSelected.value) {
      "reading" => readingFics,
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
                      if (readingFics.isNotEmpty)
                        ChoiceChip(
                          label: const Text("Now Reading"),
                          visualDensity: .compact,
                          selected: carouselSelected.value == "reading",
                          onSelected: (value) =>
                              carouselSelected.value = value ? "reading" : carouselSelected.value,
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
                      ChoiceChip(
                        label: const Text("Just Added"),
                        visualDensity: .compact,
                        selected: carouselSelected.value == "latest",
                        onSelected: (value) =>
                            carouselSelected.value = value ? "latest" : carouselSelected.value,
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
                  "reading" => "reading",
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
