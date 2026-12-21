import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/features/auth/bloc/auth_bloc.dart';
import 'package:keystone_flutter/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final email = context.select<AuthBloc, String?>(
      (bloc) => bloc.state.user?.email,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          IconButton(
            tooltip: l10n.homeSignOut,
            icon: const Icon(Icons.logout),
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthSignOutRequested()),
          ),
        ],
      ),
      body: Center(child: Text(l10n.homeSignedInAs(email ?? '-'))),
    );
  }
}
