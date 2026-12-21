import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/features/onboarding/cubit/onboarding_cubit.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class OnboardingPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FilledButton(
          onPressed: () => context.read<OnboardingCubit>().complete(),
          child: Text(context.l10n.onboardingGetStarted),
        ),
      ),
    );
  }
}
