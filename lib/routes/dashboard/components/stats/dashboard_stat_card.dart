import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/routes/dashboard/components/stats/error_stat.dart';
import 'package:ficshelf/routes/dashboard/components/stats/loading_stat.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class DashboardStatCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final AsyncSnapshot<int?> snapshot;
  final AsyncSnapshot<int?>? previousSnapshot;
  final String? periodDescription;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.icon,
    required this.snapshot,
    this.previousSnapshot,
    this.periodDescription,
  });

  @override
  Widget build(BuildContext context) {
    if (snapshot.isLoading) {
      return LoadingStat(title: title, icon: icon);
    } else if (snapshot.hasData) {
      final currentValue = snapshot.data ?? 0;
      int? previousValue = previousSnapshot?.data;

      Widget? subtitleWidget;
      if (previousValue != null && periodDescription != null) {
        final difference = currentValue - previousValue;
        final formattedDifference = NumberFormat.decimalPattern().format(difference.abs());

        if (difference != 0) {
          subtitleWidget = Row(
            children: [
              Icon(
                difference > 0 ? Icons.arrow_upward : Icons.arrow_downward,
                size: 14,
                color: difference > 0 ? Colors.green : Colors.red,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  difference > 0
                      ? 'Up $formattedDifference from the $periodDescription'
                      : 'Down $formattedDifference from the $periodDescription',
                  style: context.bodySmall,
                ),
              ),
            ],
          );
        } else {
          subtitleWidget = Text('No change from the $periodDescription', style: context.bodySmall);
        }
      }

      final content = Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Text(title, style: context.titleSmall?.copyWith(color: context.onSurfaceVariant)),
              Icon(icon, size: 16, color: context.onSurfaceVariant.withAlpha(150)),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            NumberFormat.decimalPattern().format(currentValue),
            style: context.headlineSmall?.copyWith(fontWeight: .bold),
          ),
          if (subtitleWidget != null) ...[const SizedBox(height: 4), subtitleWidget],
        ],
      ).paddingAll(16.0);

      return Card(
        elevation: 0,
        margin: .zero,
        shape: RoundedRectangleBorder(borderRadius: .circular(12.0)),
        child: content,
      );
    } else {
      return ErrorStat(title: title);
    }
  }
}
