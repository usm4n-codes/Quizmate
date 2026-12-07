import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_mate/core/config/supabase_config.dart';

void main() {
  test('startup rejects missing Supabase configuration', () {
    expect(SupabaseConfig.validate, throwsStateError);
  });
}
