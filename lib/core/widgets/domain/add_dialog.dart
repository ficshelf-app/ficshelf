import 'package:ficshelf/core/widgets/m3e_surfaces.dart';
import 'package:auto_route/auto_route.dart';
import 'package:ficshelf/core/utils/error_reporter.dart';
import 'package:ficshelf/injector.dart';
import 'package:ficshelf/router.gr.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

class FicAddDialog extends HookWidget {
  const FicAddDialog({super.key});

  String? _validate(String? value) {
    final url = value?.trim() ?? '';
    if (url.isEmpty) {
      return 'Please enter a URL';
    }
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      return 'URL must start with http:// or https://';
    }
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAbsolutePath) {
      return 'Please enter a valid URL';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final errorReporter = getIt<ErrorReporter>();
    final urlController = useTextEditingController();
    final urlError = useState<String?>(null);

    Future<void> onPaste() async {
      try {
        final data = await Clipboard.getData('text/plain');
        if (data != null) {
          urlController.text = data.text ?? '';
          await HapticFeedback.selectionClick();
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

    void submit() {
      final error = _validate(urlController.text);
      if (error != null) {
        urlError.value = error;
        HapticFeedback.vibrate();
        return;
      }
      HapticFeedback.mediumImpact();
      final url = urlController.text;
      Navigator.of(context).pop();
      context.router.push(AddRoute(url: url));
    }

    void enterManually() {
      HapticFeedback.selectionClick();
      Navigator.of(context).pop();
      context.router.push(AddRoute());
    }

    return M3ESurface(
      child: M3EDialog(
        icon: const Icon(M3EIcons.add_link),
        title: 'Add Fanfiction',
        content: M3ETextField(
          controller: urlController,
          label: 'URL',
          keyboardType: TextInputType.url,
          errorText: urlError.value,
          onChanged: (_) {
            if (urlError.value != null) {
              urlError.value = _validate(urlController.text);
            }
          },
          onSubmitted: (_) => submit(),
          trailing: M3EIconButton(
            icon: const Icon(M3EIcons.content_paste),
            tooltip: 'Paste URL',
            onPressed: onPaste,
            variant: .standard,
          ),
        ),
        actions: [
          M3EButton.text(onPressed: enterManually, child: const Text('Enter Manually')),
          M3EButton(onPressed: submit, child: const Text('Add to Library')),
        ],
      ),
    );
  }
}
