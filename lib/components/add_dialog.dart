import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/utils/error_reporter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class FicAddDialog extends HookWidget {
  const FicAddDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final errorReporter = getIt<ErrorReporter>();

    final urlController = useTextEditingController();
    final formKey = useMemoized(() => GlobalKey<FormState>());

    void onPaste() async {
      try {
        final data = await Clipboard.getData('text/plain');
        if (data != null) {
          urlController.text = data.text ?? '';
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

    return AlertDialog(
      insetPadding: const .symmetric(horizontal: 16),
      title: const Text('Add Fanfiction'),
      content: SizedBox(
        width: min(context.width - 32, 400),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: .min,
            children: [
              TextFormField(
                controller: urlController,
                decoration: InputDecoration(
                  labelText: 'URL',
                  helperText: 'Enter fanfiction URL',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.paste_outlined),
                    onPressed: onPaste,
                  ),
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
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            GoRouter.of(context).pop();
            GoRouter.of(context).push('/fics/add');
          },
          child: const Text('Enter Manually'),
        ),
        FilledButton(
          onPressed: () {
            final url = urlController.text;
            if (url.isNotEmpty) {
              GoRouter.of(context).pop();
              GoRouter.of(context).push('/fics/add?url=$url');
            }
          },
          child: const Text('Add'), // Changed text
        ),
      ],
    );
  }
}
