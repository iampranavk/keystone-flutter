import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:keystone_flutter/features/auth/auth_bloc/auth_bloc.dart';
import 'package:keystone_flutter/features/auth/data/auth_repository.dart';
import 'package:material_ui/material_ui.dart';

class KeystoneApp extends StatelessWidget {
  const new({required this.authRepository, super.key});

  final AuthRepository authRepository;

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider.value(
      value: authRepository,
      child: BlocProvider(
        create: (_) =>
            AuthBloc(authRepository: authRepository)
              ..add(const AuthSubscriptionRequested()),
        child: MaterialApp(
          title: 'Keystone',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
          // Temporary: replaced by go_router in the next step.
          home: const _AuthStatusPage(),
        ),
      ),
    );
  }
}

class _AuthStatusPage extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final status = context.select<AuthBloc, AuthStatus>(
      (bloc) => bloc.state.status,
    );
    return Scaffold(body: Center(child: Text(status.name)));
  }
}
