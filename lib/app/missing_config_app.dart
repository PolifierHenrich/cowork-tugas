import 'package:material_ui/material_ui.dart';

/// Ditampilkan jika aplikasi dijalankan tanpa `--dart-define-from-file=env.json`.
class MissingConfigApp extends StatelessWidget {
  const MissingConfigApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Kredensial Supabase belum diisi.\n\n'
                'Salin env.example.json menjadi env.json, isi nilainya, lalu jalankan:\n'
                'flutter run --dart-define-from-file=env.json',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
