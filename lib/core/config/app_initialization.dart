import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';

Future<void> initializeQuizMate() async {
  SupabaseConfig.validate();
  try {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
      // OAuth callback URLs and credentials must not appear in debug logs.
      debug: false,
    );
  } catch (_) {
    // Initialization can fail after the singleton has been allocated.
    // Dispose it so the visible Retry action starts from a clean state.
    try {
      await Supabase.instance.dispose();
    } catch (_) {}
    rethrow;
  }
}
