import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/app/app.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  testWidgets('shows unauthenticated when there is no session', (tester) async {
    final repo = _MockAuthRepository();
    when(() => repo.user).thenAnswer((_) => Stream.value(null));

    await tester.pumpWidget(KeystoneApp(authRepository: repo));
    await tester.pump();

    expect(find.text('unauthenticated'), findsOneWidget);
  });
}
