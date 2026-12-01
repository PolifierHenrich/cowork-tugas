import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/missing_config_app.dart';
import 'core/env.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!Env.isSupabaseConfigured) {
    runApp(const MissingConfigApp());
    return;
  }

  await Supabase.initialize(
    url: Env.supabaseUrl,
    publishableKey: Env.supabasePublishableKey,
  );

  runApp(ProviderScope(
    // Riverpod mencoba ulang query yang gagal. Dibatasi 1x supaya error
    // cepat tampil di layar, bukan loading tanpa akhir.
    retry: (retryCount, error) => retryCount >= 1 ? null : const Duration(milliseconds: 600),
    child: const CoworkTugasApp(),
  ));
}
