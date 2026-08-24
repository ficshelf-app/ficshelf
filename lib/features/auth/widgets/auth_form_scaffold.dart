import 'package:awesome_extensions/awesome_extensions_flutter.dart';
import 'package:ficshelf/core/widgets/branding_header.dart';
import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:material_ui/material_ui.dart';

class AuthFormScaffold extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  final String title;
  final String subtitle;
  final double headerGap;
  final List<Widget> children;

  const AuthFormScaffold({
    super.key,
    required this.formKey,
    required this.title,
    required this.subtitle,
    required this.children,
    this.headerGap = 32,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const .all(AppSpacing.xl),
        child: Form(
          key: formKey,
          child: PageStorage(
            bucket: PageStorageBucket(),
            child: AutofillGroup(
              child: Column(
                mainAxisAlignment: .center,
                crossAxisAlignment: .stretch,
                children: [
                  BrandingHeader(title: title, subtitle: subtitle),
                  SizedBox(height: headerGap),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ).toCenter(),
    );
  }
}
