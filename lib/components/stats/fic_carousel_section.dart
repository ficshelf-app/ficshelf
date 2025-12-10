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
    final inProgressFicsFuture = useFuture(
      useMemoized(
        () => client
            .from('fics')
            .select()
            .eq('user', user!.id)
            .eq('read_status', 'in_progress')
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

    final bool isLoading =
        (inProgressFicsFuture.isLoading &&
            inProgressFicsFuture.hasData == false) ||
        (unreadFicsFuture.isLoading && unreadFicsFuture.hasData == false) ||
        (latestFicsFuture.isLoading && latestFicsFuture.hasData == false);

    final inProgressFics =
        inProgressFicsFuture.data?.map((doc) => Fic.fromJson(doc)).toList() ??
        [];
    final unreadFics =
        unreadFicsFuture.data?.map((doc) => Fic.fromJson(doc)).toList() ?? [];
    final latestFics =
        latestFicsFuture.data?.map((doc) => Fic.fromJson(doc)).toList() ?? [];

    if (inProgressFicsFuture.hasError) {
      debugPrint("inProgressFicsFuture error: ${inProgressFicsFuture.error}");
    }

    if (unreadFicsFuture.hasError) {
      debugPrint("unreadFicsFuture error: ${unreadFicsFuture.error}");
    }

    if (latestFicsFuture.hasError) {
      debugPrint("latestFicsFuture error: ${latestFicsFuture.error}");
    }

    List<Fic> carouselFics;
    String carouselTitle;

    if (inProgressFics.isNotEmpty) {
      carouselFics = inProgressFics;
      carouselTitle = 'In-Progress Fics';
    } else if (unreadFics.isNotEmpty) {
      carouselFics = unreadFics;
      carouselTitle = 'Unread Fics';
    } else {
      carouselFics = latestFics;
      carouselTitle = 'Recently Added Fics';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: .min,
      children: [
        (!isLoading
                ? Text(carouselTitle)
                : const CustomShimmer(width: 128, height: 20))
            .paddingStart(9),
        SizedBox(height: 208, child: FicCoverCarousel(fics: carouselFics)),
      ],
    );
  }
}
