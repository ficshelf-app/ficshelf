import 'dart:async';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;

class CelebrationOverlay extends HookWidget {
  const CelebrationOverlay({super.key, this.onDismiss});

  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final controller = useMemoized(() => ConfettiController(duration: const Duration(seconds: 1)));

    useEffect(() {
      controller.play();
      final timer = Timer(const Duration(milliseconds: 1200), () {
        onDismiss?.call();
      });

      return () {
        timer.cancel();
        controller.dispose();
      };
    }, [controller]);

    return Stack(
      alignment: Alignment.center,
      children: [
        ConfettiWidget(
          confettiController: controller,
          blastDirectionality: .explosive,
          shouldLoop: false,
          colors: [context.primary, context.secondary, context.tertiary],
        ),
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(color: context.primary, shape: .circle),
          child: Icon(Icons.check_rounded, size: 48, color: context.colorScheme.onPrimary),
        ),
      ],
    );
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
