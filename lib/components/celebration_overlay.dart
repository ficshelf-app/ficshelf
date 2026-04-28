import 'dart:math' as math;
import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class CelebrationOverlay extends HookWidget {
  const CelebrationOverlay({super.key, this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      final timer = Timer(1200.ms, () {
        onDismiss?.call();
      });

      return timer.cancel;
    }, const []);

    return Stack(
      alignment: Alignment.center,
      clipBehavior: .none,
      children: [
        ...List.generate(8, (index) {
          final angle = (index * 45.0) * math.pi / 180;
          return Transform.translate(
                offset: Offset(60 * math.cos(angle), 60 * math.sin(angle)),
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: context.primary,
                    shape: .circle,
                    boxShadow: [BoxShadow(color: context.primary.alphaPercent(50), blurRadius: 6)],
                  ),
                ),
              )
              .animate()
              .scale(
                begin: const Offset(0, 0),
                end: const Offset(1, 1),
                duration: 400.ms,
                curve: Curves.easeOutBack,
                delay: 100.ms,
              )
              .fadeOut(delay: 800.ms, duration: 300.ms);
        }),

        Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: context.primary,
                shape: .circle,
                boxShadow: [
                  BoxShadow(
                    color: context.primary.alphaPercent(40),
                    blurRadius: 20,
                    spreadRadius: 4,
                  ),
                ],
              ),
              child: Icon(Icons.check_rounded, size: 48, color: context.colorScheme.onPrimary),
            )
            .animate()
            .scale(
              begin: const Offset(0.5, 0.5),
              end: const Offset(1, 1),
              duration: 400.ms,
              curve: Curves.elasticOut,
            )
            .fadeIn(duration: 200.ms)
            .then()
            .scale(begin: const Offset(1, 1), end: const Offset(1.1, 1.1), duration: 150.ms)
            .then()
            .fadeOut(duration: 300.ms)
            .scale(begin: const Offset(1.1, 1.1), end: const Offset(0.8, 0.8), duration: 300.ms),
      ],
    ).toCenter();
  }
}

Future<void> showCelebrationOverlay(BuildContext context) async {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black26,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (dialogContext) => CelebrationOverlay(
      onDismiss: () {
        final route = ModalRoute.of(dialogContext);
        if (dialogContext.mounted && route?.isCurrent == true) {
          Navigator.of(dialogContext).pop();
        }
      },
    ),
  );
}

@widgetbook.UseCase(name: 'Default', type: CelebrationOverlay)
Widget buildCelebrationOverlayUseCase(BuildContext context) {
  return const CelebrationOverlay();
}

