import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../data/auth_error.dart';
import '../data/auth_repository.dart';

/// Layar "01 · Login" di Figma.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).signIn(email: _email.text.trim(), password: _password.text);
      // Router otomatis berpindah halaman setelah status login berubah.
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Form(
            key: _formKey,
            child: AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Hero(),
                  const SizedBox(height: 28),
                  Text('Masuk ke akunmu', style: AppText.h1.copyWith(color: c.textPrimary)),
                  const SizedBox(height: 4),
                  Text('Gunakan email yang kamu daftarkan.', style: AppText.body.copyWith(color: c.textSecondary)),
                  const SizedBox(height: 20),
                  AppTextField(
                    label: 'Email',
                    controller: _email,
                    hint: 'nama@kampus.ac.id',
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.email],
                    validator: (v) => (v == null || !v.contains('@')) ? 'Masukkan email yang valid' : null,
                  ),
                  const SizedBox(height: 16),
                  AppTextField(
                    label: 'Password',
                    controller: _password,
                    hint: 'Password kamu',
                    icon: Icons.lock_outline_rounded,
                    obscureText: _obscure,
                    autofillHints: const [AutofillHints.password],
                    onSubmitted: (_) => _submit(),
                    validator: (v) => (v == null || v.isEmpty) ? 'Masukkan password' : null,
                    suffix: IconButton(
                      tooltip: _obscure ? 'Tampilkan password' : 'Sembunyikan password',
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => showMessage(context, 'Reset password segera hadir'),
                      child: Text('Lupa password?', style: AppText.caption.copyWith(color: c.primary)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  PrimaryButton(label: 'Masuk', loading: _loading, onPressed: _submit),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Belum punya akun?', style: AppText.body.copyWith(color: c.textSecondary)),
                      TextButton(
                        onPressed: _loading ? null : () => context.go('/register'),
                        child: const Text('Daftar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget circle(double size, double opacity) => Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withValues(alpha: opacity)),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: Container(
        color: c.primary,
        child: Stack(
          children: [
            Positioned(right: -50, top: -70, child: circle(220, 0.08)),
            Positioned(right: 10, bottom: -40, child: circle(120, 0.08)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(color: c.bgCard, borderRadius: BorderRadius.circular(18)),
                    child: Icon(Icons.task_alt_rounded, color: c.primary, size: 30),
                  ),
                  const SizedBox(height: 40),
                  Text(
                    'Kerjakan tugas kelompok, tanpa ada yang terlupa.',
                    style: AppText.display.copyWith(color: c.onPrimary),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Bagi tugas, pantau progres, dan diskusi bareng dalam satu aplikasi.',
                    style: AppText.body.copyWith(color: c.onPrimary.withValues(alpha: 0.85)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
