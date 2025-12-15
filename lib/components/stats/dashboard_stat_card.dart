import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_shelf/components/display/error_card.dart';
import 'package:fic_shelf/components/display/loading_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class DashboardStatCard extends HookWidget {
  final String title;
  final IconData icon;
  final Future<int?> valueFuture;
  final Future<int?>? previousValueFuture;
  final String? periodDescription;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.icon,
    required this.valueFuture,
    this.previousValueFuture,
    this.periodDescription,
  });

  @override
  Widget build(BuildContext context) {
    final future = useFuture(useMemoized(() {
      if (previousValueFuture != null) {
        return Future.wait([valueFuture, previousValueFuture!]);
      }
      return Future.wait([valueFuture]);
    }, [valueFuture, previousValueFuture]));

    if (future.isLoading && !future.hasData) {
      return LoadingCard(title: title, icon: icon);
    } else if (future.hasData) {
      final currentValue = future.data![0] ?? 0;
      int? previousValue;
      if (future.data!.length > 1) {
        previousValue = future.data![1] ?? 0;
      }

      Widget? subtitleWidget;
      if (previousValue != null && periodDescription != null) {
        final difference = currentValue - previousValue;
        final formattedDifference =
            NumberFormat.decimalPattern().format(difference.abs());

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
          subtitleWidget = Text(
            'No change from the $periodDescription',
            style: context.bodySmall,
          );
        }
      }

      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: .circular(12.0)),
        child: Column(
          crossAxisAlignment: .start,
          mainAxisAlignment: .center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: .center,
              children: [
                Icon(icon, size: 40, color: context.secondary),
                const SizedBox(width: 20),
                Column(
                  crossAxisAlignment: .start,
                  mainAxisAlignment: .center,
                  children: [
                    Text(title, style: context.bodyMedium),
                    Text(
                      NumberFormat.decimalPattern().format(currentValue),
                      style: context.titleLarge,
                    ),
                  ],
                ),
              ],
            ),
            if (subtitleWidget != null) ...[
              const SizedBox(height: 8),
              subtitleWidget,
            ],
          ],
        ).paddingAll(16.0),
      );
    } else {
      return ErrorCard(title: title);
    }
  }
}