import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/app/app.dart';

void main() {
  testWidgets('renders KeystoneApp', (tester) async {
    await tester.pumpWidget(const KeystoneApp());
    expect(find.text('Keystone'), findsOneWidget);
  });
}
