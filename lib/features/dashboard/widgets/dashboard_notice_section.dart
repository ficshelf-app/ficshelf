import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/features/dashboard/dashboard_notice.dart';
import 'package:ficshelf/features/dashboard/widgets/notice_banner.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class DashboardNoticeSection extends StatelessWidget {
  const new({
    required this.notices,
    required this.onDismiss,
    required this.onDismissAll,
    required this.onOpenFic,
    super.key,
  });
  final List<DashboardNotice> notices;
  final void Function(DashboardNotice notice) onDismiss;
  final VoidCallback onDismissAll;
  final void Function(String ficId) onOpenFic;

  @override
  Widget build(BuildContext context) {
    final active = notices.firstOrNull;
    return Column(
      children: [
        if (notices.length > 1)
          Align(
            alignment: Alignment.centerRight,
            child: M3EButton(
              style: M3EButtonStyle.text,
              size: M3EButtonSize.xs,
              onPressed: onDismissAll,
              child: const Text('Dismiss all'),
            ).paddingOnly(right: AppSpacing.sm, top: AppSpacing.xs),
          ),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 350),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                alignment: Alignment.topCenter,
                child: child,
              ),
            );
          },
          child: active == null
              ? const SizedBox(key: ValueKey('notice_hidden'))
              : NoticeBanner(
                  key: ValueKey(active.key),
                  icon: active.icon,
                  title: active.title,
                  body: active.body,
                  onDismiss: () => onDismiss(active),
                  onTap: switch (active) {
                    MilestoneNotice() => null,
                    FicUpdateNotice(:final fic) => () => onOpenFic(fic.id),
                  },
                ),
        ),
      ],
    );
  }
}
