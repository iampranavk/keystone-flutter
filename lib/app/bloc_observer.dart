import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';

/// Logs errors from every bloc/cubit (e.g. `addError` in AuthBloc),
/// which would otherwise be silently dropped.
class AppBlocObserver extends BlocObserver {
  const new();

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    log('${bloc.runtimeType}', error: error, stackTrace: stackTrace);
    super.onError(bloc, error, stackTrace);
  }
}
