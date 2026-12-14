import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/features/auth/auth_bloc/auth_bloc.dart';
import 'package:material_ui/material_ui.dart';

class HomePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final email = context.select<AuthBloc, String?>(
      (bloc) => bloc.state.user?.email,
    );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () =>
                context.read<AuthBloc>().add(const AuthSignOutRequested()),
          ),
        ],
      ),
      body: Center(child: Text('Signed in as ${email ?? '-'}')),
    );
  }
}
