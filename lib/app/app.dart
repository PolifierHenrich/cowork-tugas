import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'router.dart';
import 'theme.dart';

class CoworkTugasApp extends ConsumerWidget {
  const CoworkTugasApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Cowork Tugas',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      themeMode: ThemeMode.light, // mode gelap menyusul setelah desainnya dibuat di Figma
      routerConfig: ref.watch(routerProvider),
    );
  }
}
