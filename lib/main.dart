import 'package:flutter/widgets.dart';
import 'package:keystone_flutter/app/app.dart';
import 'package:keystone_flutter/app/di/injection.dart';
import 'package:keystone_flutter/core/config/env.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Env.validate();
  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );
  await configureDependencies();

  runApp(const KeystoneApp());
}
