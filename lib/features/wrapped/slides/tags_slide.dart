import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:ficshelf/features/wrapped/wrapped_stats.dart';
import 'package:material_ui/material_ui.dart';

const _minimumTopTagFics = 3;
const _shown = 5;

class TagsSlide extends WrappedSlide {
  const new({required this.tags, required this.ficCount, super.key});

  final List<Ranked> tags;
  final int ficCount;

  static TagsSlide? from({required List<Ranked> tags, required int ficCount}) =>
      (tags.firstOrNull?.fics ?? 0) >= _minimumTopTagFics
      ? TagsSlide(tags: tags.take(_shown).toList(), ficCount: ficCount)
      : null;

  @override
  WrappedPalette get palette => WrappedPalette.plum;

  @override
  Widget build(BuildContext context) {
    final [top, ...rest] = tags;
    final share = shareOf(top.fics / ficCount);

    return Padding(
      padding: const .symmetric(horizontal: WrappedSpace.xxl),
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.xl,
        children: [
          Entrance(
            100,
            child: Padding(
              padding: const .symmetric(horizontal: WrappedSpace.xxs),
              child: Text(
                'Your top tags',
                style: WrappedText.label.copyWith(color: palette.accent),
              ),
            ),
          ),
          Entrance(
            200,
            kind: .pop,
            child: Container(
              padding: const .all(WrappedSpace.xxl),
              decoration: BoxDecoration(
                color: palette.foreground,
                borderRadius: .circular(WrappedRadius.hero),
              ),
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: WrappedColors.plumInk),
                child: Column(
                  crossAxisAlignment: .start,
                  spacing: WrappedSpace.xxs,
                  children: [
                    Row(
                      crossAxisAlignment: .baseline,
                      textBaseline: .alphabetic,
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        Text(
                          '#1',
                          style: WrappedText.number(88).copyWith(color: palette.background),
                        ),
                        Text(
                          plural(top.fics, 'fic'),
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                    Text(top.name, style: WrappedText.serif(46).copyWith(height: 1.05)),
                    if (share != null)
                      Text(
                        'Tagged on $share of the fics you finished.',
                        style: const TextStyle(fontSize: 15, height: 1.4),
                      ),
                  ],
                ),
              ),
            ),
          ),
          Column(
            spacing: WrappedSpace.hairline,
            children: [
              for (final (i, tag) in rest.indexed)
                Entrance(
                  500 + i * 80,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    padding: const .symmetric(
                      horizontal: WrappedSpace.xl,
                      vertical: WrappedSpace.md,
                    ),
                    decoration: BoxDecoration(
                      color: palette.foreground.alphaPercent(10),
                      borderRadius: groupedRadius(i, rest.length),
                    ),
                    child: Row(
                      spacing: WrappedSpace.lg,
                      children: [
                        SizedBox(
                          width: 40,
                          child: Text(
                            '#${i + 2}',
                            style: WrappedText.number(24).copyWith(color: palette.accent),
                          ),
                        ),
                        Text(
                          tag.name,
                          style: WrappedText.serif(22).copyWith(height: 1.15),
                        ).expanded(),
                        Text(
                          plural(tag.fics, 'fic'),
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
