import 'dart:math';

import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';

class AddFicModalContent extends HookWidget {
  const AddFicModalContent({super.key});

  @override
  Widget build(BuildContext context) {
    final urlController = useTextEditingController();

    void onPaste() async {
      final data = await Clipboard.getData('text/plain');
      if (data != null) {
        urlController.text = data.text ?? '';
      }
    }

    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: const Text('Add Fanfiction'),
      content: SizedBox(
        width: min(context.width - 32, 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: urlController,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: 'URL',
                helperText: 'Enter fanfiction URL',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.paste_outlined),
                  onPressed: onPaste,
                ),
              ),
              keyboardType: TextInputType.url,
              autofocus: true,
            ),
          ],
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            GoRouter.of(context).pop();
            GoRouter.of(context).push('/add_fic');
          },
          child: const Text('Enter Manually'),
        ),
        FilledButton(
          onPressed: () {
            final url = urlController.text;
            if (url.isNotEmpty) {
              GoRouter.of(context).pop();
              GoRouter.of(context).push('/add_fic?url=$url');
            }
          },
          child: const Text('Add'), // Changed text
        ),
      ],
    );
  }
}
