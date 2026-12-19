import 'package:keystone_flutter/core/utils/validators.dart';
import 'package:material_ui/material_ui.dart';

class EmailField extends StatelessWidget {
  const new({
    required this.controller,
    this.textInputAction = TextInputAction.next,
    this.onFieldSubmitted,
    super.key,
  });

  final TextEditingController controller;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onFieldSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      textInputAction: textInputAction,
      onFieldSubmitted: onFieldSubmitted,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      decoration: const InputDecoration(labelText: 'Email'),
      validator: Validators.email,
    );
  }
}
