import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  debugPrint('SUPABASE_URL="$supabaseUrl" (length ${supabaseUrl.length})');
  debugPrint('SUPABASE_ANON_KEY length: ${supabaseAnonKey.length}');
  assert(supabaseUrl.isNotEmpty,
      'SUPABASE_URL is empty — run with --dart-define=SUPABASE_URL=... '
      '(check your launch.json args if running via IDE Run/F5).');
  assert(supabaseAnonKey.isNotEmpty,
      'SUPABASE_ANON_KEY is empty — same fix as above.');

  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabaseAnonKey,
  );

  runApp(const ProviderScope(child: CoilMapApp()));
}

class CoilMapApp extends ConsumerWidget {
  const CoilMapApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'CoilMap',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      routerConfig: router,
    );
  }
}
