import 'package:material_ui/material_ui.dart';

/// Shared scaffold for auth screens: title, optional subtitle and a form,
/// centred, scrollable and width-capped for tablets and web.
class AuthFormLayout extends StatelessWidget {
  const new({
    required this.title,
    required this.formKey,
    required this.children,
    this.subtitle,
    super.key,
  });

  final String title;
  final String? subtitle;
  final GlobalKey<FormState> formKey;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final subtitle = this.subtitle;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(title, style: textTheme.headlineMedium),
                      if (subtitle != null) ...[
                        const SizedBox(height: 8),
                        Text(subtitle, style: textTheme.bodyMedium),
                      ],
                      const SizedBox(height: 32),
                      ...children,
                    ],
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
