import 'package:material_ui/material_ui.dart';

extension BuildContextX on BuildContext {
  /// Replaces any visible snackbar with [message].
  void showSnackBar(String message, {SnackBarAction? action}) =>
      ScaffoldMessenger.of(this)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message), action: action));
}
