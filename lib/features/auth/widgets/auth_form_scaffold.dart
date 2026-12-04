import 'package:ficshelf/core/utils/design_tokens.dart';
import 'package:ficshelf/core/widgets/branding_header.dart';
import 'package:material_ui/material_ui.dart';

class AuthFormScaffold extends StatelessWidget {
  const new({
    required this.formKey,
    required this.title,
    required this.subtitle,
    required this.children,
    super.key,
    this.headerGap = 32,
  });
  final GlobalKey<FormState> formKey;
  final String title;
  final String subtitle;
  final double headerGap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const .all(AppSpacing.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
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
            ),
          ),
        ),
      ),
    );
  }
}
