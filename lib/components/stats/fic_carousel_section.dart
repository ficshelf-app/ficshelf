import 'package:awesome_extensions/awesome_extensions.dart';
import 'package:fic_tracker/components/display/custom_shimmer.dart';
import 'package:fic_tracker/components/fic/fic_cover_carousel.dart';
import 'package:fic_tracker/hooks/supabase_hooks.dart';
import 'package:fic_tracker/models/fic.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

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

    final unreadFicsFuture = useFuture(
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

    final latestFicsFuture = useFuture(
      useMemoized(
        () => client
            .from('fics')
            .select()
            .eq('user', user!.id)
            .order('added_at')
            .limit(5),
        [refreshTrigger],
      ),
    );

    final carouselSelected = useState("latest");

    final bool isLoading =
        (readingFicsFuture.isLoading && !readingFicsFuture.hasData) ||
        (unreadFicsFuture.isLoading && !unreadFicsFuture.hasData) ||
        (latestFicsFuture.isLoading && !latestFicsFuture.hasData);

    final readingFics =
        readingFicsFuture.data?.map(Fic.fromJson).toList() ?? [];
    final unreadFics = unreadFicsFuture.data?.map(Fic.fromJson).toList() ?? [];
    final latestFics = latestFicsFuture.data?.map(Fic.fromJson).toList() ?? [];

    if (readingFicsFuture.hasError) {
      debugPrint("inProgressFicsFuture error: ${readingFicsFuture.error}");
    }

    if (unreadFicsFuture.hasError) {
      debugPrint("unreadFicsFuture error: ${unreadFicsFuture.error}");
    }

    if (latestFicsFuture.hasError) {
      debugPrint("latestFicsFuture error: ${latestFicsFuture.error}");
    }

    useEffect(
      () {
        if (readingFicsFuture.hasData && readingFicsFuture.data!.isNotEmpty) {
          carouselSelected.value = "reading";
        } else if (unreadFicsFuture.hasData &&
            unreadFicsFuture.data!.isNotEmpty) {
          carouselSelected.value = "unread";
        } else {
          carouselSelected.value = "latest";
        }

        return null;
      },
      [
        readingFicsFuture.hasData,
        unreadFicsFuture.hasData,
        latestFicsFuture.hasData,
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: .min,
      children: [
        (!isLoading
                ? Row(
                    spacing: 4,
                    children: [
                      if (readingFics.isNotEmpty)
                        ChoiceChip(
                          label: const Text("Currently Reading"),
                          visualDensity: .compact,
                          selected: carouselSelected.value == "reading",
                          onSelected: (value) => carouselSelected.value = value
                              ? "reading"
                              : carouselSelected.value,
                        ),
                      if (unreadFics.isNotEmpty)
                        ChoiceChip(
                          label: const Text("Unread"),
                          visualDensity: .compact,
                          selected: carouselSelected.value == "unread",
                          onSelected: (value) => carouselSelected.value = value
                              ? "unread"
                              : carouselSelected.value,
                        ),

                      ChoiceChip(
                        label: const Text("Recently Added"),
                        visualDensity: .compact,
                        selected: carouselSelected.value == "latest",
                        onSelected: (value) => carouselSelected.value = value
                            ? "latest"
                            : carouselSelected.value,
                      ),
                    ],
                  )
                : const CustomShimmer(width: 128, height: 20))
            .paddingStart(9),
        SizedBox(
          height: 208,
          child: FicCoverCarousel(
            fics: switch (carouselSelected.value) {
              "reading" => readingFics,
              "unread" => unreadFics,
              _ => latestFics,
            },
          ),
        ),
      ],
    );
  }
}
