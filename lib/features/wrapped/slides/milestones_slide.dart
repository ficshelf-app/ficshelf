import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/database/database.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/milestones/catalog/catalog.dart';
import 'package:ficshelf/features/milestones/milestone.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

const _columns = 2;
const _featured = 4;
const _listed = 5;
const _round = Radius.circular(WrappedRadius.group);
const _tight = Radius.circular(WrappedRadius.joint);

class MilestonesSlide extends WrappedSlide {
  const new({required this.year, required this.milestones, super.key});

  final int year;
  final List<Milestone> milestones;

  static MilestonesSlide? from({required int year, required List<MilestoneUnlock> unlocks}) {
    final milestones = [
      for (final unlock in [...unlocks]..sort((a, b) => a.unlockedAt.compareTo(b.unlockedAt)))
        ?kMilestonesById[unlock.milestoneId],
    ];
    if (milestones.isEmpty) return null;
    final secretFirst = [
      ...milestones.where((m) => m.isHidden),
      ...milestones.where((m) => !m.isHidden),
    ];
    return MilestonesSlide(year: year, milestones: secretFirst);
  }

  @override
  WrappedPalette get palette => WrappedPalette.midnight;

  @override
  Widget build(BuildContext context) {
    final secret = milestones.where((m) => m.isHidden).length;
    final featured = milestones.take(_featured).toList();
    final others = milestones.skip(_featured).map((m) => m.title).toList();
    final listed = [
      ...others.take(_listed),
      if (others.length > _listed) plural(others.length - _listed, 'other'),
    ];

    return Padding(
      padding: const .symmetric(horizontal: WrappedSpace.xxl),
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .stretch,
        spacing: WrappedSpace.xxl,
        children: [
          Padding(
            padding: const .symmetric(horizontal: WrappedSpace.xxs),
            child: Column(
              crossAxisAlignment: .start,
              spacing: WrappedSpace.sm,
              children: [
                Entrance(
                  100,
                  child: Text(
                    'Milestones unlocked in $year',
                    style: WrappedText.label.copyWith(color: palette.accent),
                  ),
                ),
                Entrance(
                  250,
                  child: Text.rich(
                    TextSpan(
                      text: '${plural(milestones.length, 'new badge')}.',
                      children: [
                        if (secret > 0)
                          TextSpan(
                            text: '\n$secret ${secret == 1 ? 'was' : 'were'} secret.',
                            style: TextStyle(color: palette.accent),
                          ),
                      ],
                    ),
                    style: WrappedText.serif(44).copyWith(height: 1.05),
                  ),
                ),
              ],
            ),
          ),
          Column(
            spacing: WrappedSpace.hairline,
            children: [
              for (var row = 0; row * _columns < featured.length; row++)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: .stretch,
                    spacing: WrappedSpace.hairline,
                    children: [
                      for (var i = row * _columns; i < (row + 1) * _columns; i++)
                        (i < featured.length
                                ? Entrance(
                                    400 + i * 80,
                                    kind: .pop,
                                    child: _BadgeCard(
                                      milestone: featured[i],
                                      radius: _cornersFor(i, featured.length),
                                      palette: palette,
                                    ),
                                  )
                                : const SizedBox.shrink())
                            .expanded(),
                    ],
                  ),
                ),
            ],
          ),
          if (listed.isNotEmpty)
            Entrance(
              900,
              child: Padding(
                padding: const .symmetric(horizontal: WrappedSpace.xxs),
                child: Text('Also unlocked: ${joinNames(listed)}.', style: WrappedText.body),
              ),
            ),
        ],
      ),
    );
  }

  static BorderRadius _cornersFor(int i, int count) {
    final rows = (count + _columns - 1) ~/ _columns;
    final row = i ~/ _columns;
    final endsRow = i % _columns == _columns - 1 || i == count - 1;
    final startsRow = i % _columns == 0;
    return BorderRadius.only(
      topLeft: row == 0 && startsRow ? _round : _tight,
      topRight: row == 0 && endsRow ? _round : _tight,
      bottomLeft: row == rows - 1 && startsRow ? _round : _tight,
      bottomRight: row == rows - 1 && endsRow ? _round : _tight,
    );
  }
}

class _BadgeCard extends StatelessWidget {
  const new({required this.milestone, required this.radius, required this.palette});

  final Milestone milestone;
  final BorderRadius radius;
  final WrappedPalette palette;

  @override
  Widget build(BuildContext context) => Container(
    padding: const .symmetric(horizontal: WrappedSpace.lg, vertical: WrappedSpace.xl),
    decoration: BoxDecoration(color: palette.accent.alphaPercent(12), borderRadius: radius),
    child: Column(
      crossAxisAlignment: .start,
      spacing: WrappedSpace.md,
      children: [
        M3EShapeContainer(
          kind: .sunny,
          width: 64,
          height: 64,
          color: palette.accent,
          child: Icon(milestone.icon, size: AppIconSize.lg, color: palette.background),
        ),
        Text(
          milestone.title,
          style: const TextStyle(fontSize: 16, height: 1.2, fontWeight: FontWeight.w700),
        ),
      ],
    ),
  );
}
