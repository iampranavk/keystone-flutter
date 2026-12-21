import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keystone_flutter/app/app.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:keystone_flutter/features/auth/data/models/app_user.dart';
import 'package:keystone_flutter/features/auth/data/models/auth_failure.dart';
import 'package:keystone_flutter/features/auth/presentation/login_page.dart';
import 'package:keystone_flutter/features/auth/presentation/magic_link_page.dart';
import 'package:keystone_flutter/features/auth/presentation/register_page.dart';
import 'package:keystone_flutter/features/auth/presentation/reset_password_page.dart';
import 'package:keystone_flutter/features/home/presentation/home_page.dart';
import 'package:keystone_flutter/features/onboarding/data/onboarding_repository.dart';
import 'package:keystone_flutter/features/onboarding/presentation/onboarding_page.dart';
import 'package:keystone_flutter/features/profile/data/models/profile.dart';
import 'package:keystone_flutter/features/profile/data/profile_repository.dart';
import 'package:keystone_flutter/features/profile/presentation/profile_page.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
import 'package:mocktail/mocktail.dart';

class _MockAuthRepository extends Mock implements AuthRepository;

class _MockOnboardingRepository extends Mock implements OnboardingRepository;

class _MockProfileRepository extends Mock implements ProfileRepository;

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  late AuthRepository auth;
  late OnboardingRepository onboarding;
  late ProfileRepository profiles;

  setUp(() {
    auth = _MockAuthRepository();
    onboarding = _MockOnboardingRepository();
    profiles = _MockProfileRepository();
    when(() => auth.user).thenAnswer((_) => Stream.value(null));
    when(() => auth.passwordRecovery).thenAnswer((_) => const Stream.empty());
    when(() => auth.linkErrors).thenAnswer((_) => const Stream.empty());
  });

  Future<void> pumpApp(WidgetTester tester) async {
    await tester.pumpWidget(
      KeystoneApp(
        authRepository: auth,
        onboardingRepository: onboarding,
        profileRepository: profiles,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('first launch shows onboarding', (tester) async {
    when(() => onboarding.isCompleted).thenReturn(false);
    await pumpApp(tester);
    expect(find.byType(OnboardingPage), findsOneWidget);
  });

  testWidgets('signed-out, onboarded user lands on login', (tester) async {
    when(() => onboarding.isCompleted).thenReturn(true);
    await pumpApp(tester);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('login → register navigation works', (tester) async {
    when(() => onboarding.isCompleted).thenReturn(true);
    await pumpApp(tester);

    final signUp = find.text(l10n.loginNoAccount);
    await tester.ensureVisible(signUp);
    await tester.tap(signUp);
    await tester.pumpAndSettle();

    expect(find.byType(RegisterPage), findsOneWidget);
  });

  testWidgets('signed-in user lands on home', (tester) async {
    when(() => onboarding.isCompleted).thenReturn(true);
    when(
      () => auth.user,
    ).thenAnswer((_) => Stream.value(const AppUser(id: '1', email: 'a@b.co')));
    await pumpApp(tester);
    expect(find.byType(HomePage), findsOneWidget);
  });

  testWidgets('opening a reset link lands on reset password', (tester) async {
    const user = AppUser(id: '1', email: 'a@b.co');
    when(() => onboarding.isCompleted).thenReturn(true);
    when(() => auth.user).thenAnswer((_) => Stream.value(user));
    when(() => auth.passwordRecovery).thenAnswer((_) => Stream.value(user));
    await pumpApp(tester);
    expect(find.byType(ResetPasswordPage), findsOneWidget);
  });

  testWidgets('tells the user when an auth link is invalid', (tester) async {
    when(() => onboarding.isCompleted).thenReturn(true);
    when(() => auth.linkErrors)
        .thenAnswer((_) => Stream.value(const AuthFailure.invalidLink()));
    await pumpApp(tester);

    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.text(l10n.authErrorInvalidLink), findsOneWidget);

    // Let the snackbar time out so no timers are left pending.
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('signed-in user also sees the link error', (tester) async {
    when(() => onboarding.isCompleted).thenReturn(true);
    when(
      () => auth.user,
    ).thenAnswer((_) => Stream.value(const AppUser(id: '1', email: 'a@b.co')));
    when(() => auth.linkErrors)
        .thenAnswer((_) => Stream.value(const AuthFailure.invalidLink()));
    await pumpApp(tester);

    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text(l10n.authErrorInvalidLink), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
  });

  testWidgets('login → magic link navigation works', (tester) async {
    when(() => onboarding.isCompleted).thenReturn(true);
    await pumpApp(tester);

    final magicLink = find.text(l10n.loginWithMagicLink);
    await tester.ensureVisible(magicLink);
    await tester.tap(magicLink);
    await tester.pumpAndSettle();

    expect(find.byType(MagicLinkPage), findsOneWidget);
  });

  testWidgets('home → profile shows the saved display name', (tester) async {
    when(() => onboarding.isCompleted).thenReturn(true);
    when(
      () => auth.user,
    ).thenAnswer((_) => Stream.value(const AppUser(id: '1', email: 'a@b.co')));
    when(() => profiles.fetchProfile('1'))
        .thenAnswer((_) async => const Profile(id: '1', displayName: 'Pranav'));
    await pumpApp(tester);

    await tester.tap(find.byTooltip(l10n.homeProfile));
    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Pranav'), findsOneWidget);
  });
}
