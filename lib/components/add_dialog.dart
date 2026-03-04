import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:ficshelf/components/custom/custom_dialog.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/services/haptics_service.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class FicAddDialog extends HookWidget {
  const FicAddDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final errorReporter = getIt<ErrorReporter>();
    final haptics = getIt<HapticsService>();

    final urlController = useTextEditingController();
    final formKey = useMemoized(() => GlobalKey<FormState>());

    void onPaste() async {
      try {
        final data = await Clipboard.getData('text/plain');
        if (data != null) {
          urlController.text = data.text ?? '';
          await haptics.selection();
        }
      } catch (e, stackTrace) {
        if (context.mounted) {
          errorReporter.handle(
            e,
            stackTrace,
            context: context,
            message: 'Error pasting from clipboard',
          );
        }
      }
    }

    return CustomDialog(
      icon: Icons.add_link_rounded,
      title: 'Add Fanfiction',
      body: 'Enter the URL of the fanfiction you want to add to your library.',
      content: Form(
        key: formKey,
        child: TextFormField(
          controller: urlController,
          decoration: InputDecoration(
            labelText: 'URL',
            hintText: 'https://...',
            suffixIcon: IconButton(icon: const Icon(Icons.paste_outlined), onPressed: onPaste),
          ),
          keyboardType: .url,
          autofocus: true,
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please enter a URL';
            }
            if (!value.startsWith('http://') && !value.startsWith('https://')) {
              return 'URL must start with http:// or https://';
            }
            final uri = Uri.tryParse(value);
            if (uri == null || !uri.hasAbsolutePath) {
              return 'Please enter a valid URL';
            }
            return null;
          },
        ),
      ),
      primaryActionLabel: 'Add to Library',
      primaryActionIcon: Icons.add_rounded,
      onPrimaryAction: () async {
        if (formKey.currentState!.validate()) {
          await haptics.medium();
          if (!context.mounted) return;
          final url = urlController.text;
          context.router.maybePop();
          context.router.push(AddRoute(url: url));
        }
      },
      secondaryActionLabel: 'Enter Manually',
      onSecondaryAction: () async {
        await haptics.selection();
        if (!context.mounted) return;
        context.router.maybePop();
        context.router.push(AddRoute());
      },
    );
  }
}
