import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/core/extensions/build_context_x.dart';
import 'package:keystone_flutter/core/forms/form_status.dart';
import 'package:keystone_flutter/core/widgets/loading_button.dart';
import 'package:keystone_flutter/features/auth/bloc/auth_bloc.dart';
import 'package:keystone_flutter/features/profile/cubit/profile_cubit.dart';
import 'package:keystone_flutter/features/profile/data/models/profile.dart';
import 'package:keystone_flutter/features/profile/data/profile_repository.dart';
import 'package:keystone_flutter/features/profile/presentation/extensions/profile_failure_x.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class ProfilePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final cubit = ProfileCubit(
          profileRepository: context.read<ProfileRepository>(),
          // The router only shows this page to signed-in users.
          userId: context.read<AuthBloc>().state.user!.id,
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: const _ProfileView(),
    );
  }
}

class _ProfileView extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final status = context.select<ProfileCubit, ProfileStatus>(
      (cubit) => cubit.state.status,
    );

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.profileTitle)),
      body: SafeArea(
        child: switch (status) {
          ProfileStatus.loading => const Center(
            child: CircularProgressIndicator(),
          ),
          ProfileStatus.loadFailure => const _LoadError(),
          ProfileStatus.ready => const _ProfileForm(),
        },
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final failure = context.select<ProfileCubit, String?>(
      (cubit) => cubit.state.failure?.localizedMessage(l10n),
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.profileLoadFailed, textAlign: TextAlign.center),
            if (failure != null) ...[
              const SizedBox(height: 8),
              Text(
                failure,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.read<ProfileCubit>().load(),
              child: Text(l10n.commonRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileForm extends StatefulWidget {
  const new();

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: context.read<ProfileCubit>().state.profile?.displayName,
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await context.read<ProfileCubit>().save(_nameController.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final email = context.select<AuthBloc, String?>(
      (bloc) => bloc.state.user?.email,
    );
    final isSaving = context.select<ProfileCubit, bool>(
      (cubit) => cubit.state.saveStatus.isSubmitting,
    );

    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) =>
          previous.saveStatus != current.saveStatus,
      listener: (context, state) {
        if (state.saveStatus == FormStatus.success) {
          context.showSnackBar(l10n.profileSaved);
        } else if (state.saveStatus == FormStatus.failure) {
          context.showSnackBar(
            state.failure?.localizedMessage(l10n) ?? l10n.profileSaveFailed,
          );
        }
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextFormField(
                    initialValue: email ?? '',
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: l10n.commonEmailLabel,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    maxLength: Profile.maxDisplayNameLength,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.name],
                    onFieldSubmitted: (_) => _save(),
                    decoration: InputDecoration(
                      labelText: l10n.profileDisplayNameLabel,
                    ),
                  ),
                  const SizedBox(height: 16),
                  LoadingButton(
                    label: l10n.profileSave,
                    isLoading: isSaving,
                    onPressed: _save,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
