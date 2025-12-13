import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:fic_tracker/components/display/error_card.dart';
import 'package:fic_tracker/components/display/loading_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';

class DashboardStatCard extends HookWidget {
  final String title;
  final IconData icon;
  final Future<int?> valueFuture;

  const DashboardStatCard({
    super.key,
    required this.title,
    required this.icon,
    required this.valueFuture,
  });

  @override
  Widget build(BuildContext context) {
    final future = useFuture(valueFuture);

    if (future.isLoading && !future.hasData) {
      return LoadingCard(title: title, icon: icon);
    } else if (future.hasData) {
      return Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: .circular(12.0)),
        child: Row(
          crossAxisAlignment: .center,
          children: [
            Icon(icon, size: 40, color: context.secondary),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: .start,
              mainAxisAlignment: .center,
              children: [
                Text(title, style: context.bodyMedium),
                Text(NumberFormat.decimalPattern().format(future.data!), style: context.titleLarge),
              ],
            ),
          ],
        ).paddingAll(16.0),
      );
    } else {
      return ErrorCard(title: title);
    }
  }
}
