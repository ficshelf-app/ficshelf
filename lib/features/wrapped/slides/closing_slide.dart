import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/wrapped/wrapped_slide.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class ClosingSlide extends WrappedSlide {
  const new({required this.year, required this.otherYears, required this.onPlayYear, super.key});

  final int year;
  final List<int> otherYears;
  final ValueChanged<int> onPlayYear;

  @override
  WrappedPalette get palette => WrappedPalette.navyFoil;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: WrappedSlide.horizontalPadding,
      child: Column(
        mainAxisAlignment: .center,
        crossAxisAlignment: .start,
        spacing: WrappedSpace.sectionLarge,
        children: [
          Column(
            crossAxisAlignment: .start,
            spacing: WrappedSpace.sm,
            children: [
              Entrance(
                100,
                child: Text('That was', style: WrappedText.label.copyWith(color: palette.accent)),
              ),
              Entrance(
                200,
                kind: .pop,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('$year', style: WrappedText.number(132)),
                ),
              ),
            ],
          ),
          if (otherYears.isNotEmpty)
            Entrance(
              400,
              child: Column(
                crossAxisAlignment: .start,
                spacing: WrappedSpace.md,
                children: [
                  Text(
                    'Revisit another year',
                    style: WrappedText.label.copyWith(color: palette.accent),
                  ),
                  Wrap(
                    spacing: WrappedSpace.sm,
                    runSpacing: WrappedSpace.sm,
                    children: [
                      for (final other in otherYears)
                        _Pill(label: '$other', palette: palette, onTap: () => onPlayYear(other)),
                    ],
                  ),
                ],
              ),
            ),
          Entrance(
            550,
            child: _Pill(
              label: 'Replay $year',
              icon: M3EIcons.replay_rounded,
              filled: true,
              palette: palette,
              onTap: () => onPlayYear(year),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const new({
    required this.label,
    required this.palette,
    required this.onTap,
    this.icon,
    this.filled = false,
  });

  final String label;
  final WrappedPalette palette;
  final VoidCallback onTap;
  final IconData? icon;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final ink = filled ? palette.background : palette.foreground;
    final shape = StadiumBorder(
      side: filled ? .none : BorderSide(color: palette.foreground.alphaPercent(50)),
    );

    return Material(
      color: filled ? palette.foreground : Colors.transparent,
      shape: shape,
      clipBehavior: .antiAlias,
      child: InkWell(
        onTap: onTap,
        customBorder: shape,
        child: Padding(
          padding: const .symmetric(horizontal: WrappedSpace.xl, vertical: WrappedSpace.md),
          child: Row(
            mainAxisSize: .min,
            spacing: WrappedSpace.sm,
            children: [
              if (icon case final icon?) Icon(icon, size: AppIconSize.md, color: ink),
              Text(label, style: WrappedText.label.copyWith(color: ink)),
            ],
          ),
        ),
      ),
    );
  }
}
