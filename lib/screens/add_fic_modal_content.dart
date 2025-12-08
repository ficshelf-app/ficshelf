import 'dart:math';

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
      insetPadding: EdgeInsets.symmetric(horizontal: 16),
      title: const Text('Add Fanfiction'),
      content: SizedBox(
        width: min(MediaQuery.of(context).size.width - 32, 400),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: urlController,
              decoration: InputDecoration(
                border: OutlineInputBorder(),
                labelText: 'URL',
                helperText: 'Enter fanfiction URL',
                suffixIcon: IconButton(
                  icon: Icon(Icons.paste_outlined),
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
            Navigator.of(context).pop();
            context.push('/fic-details');
          },
          child: const Text('Enter Manually'),
        ),
        FilledButton(
          onPressed: () {
            final url = urlController.text;
            if (url.isNotEmpty) {
              Navigator.of(context).pop();
              context.push('/fic-details?url=$url');
            }
          },
          child: const Text('Add'), // Changed text
        ),
      ],
    );
  }
}
