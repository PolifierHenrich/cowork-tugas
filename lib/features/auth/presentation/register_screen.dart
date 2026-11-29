import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/ui.dart';
import '../data/auth_error.dart';
import '../data/auth_repository.dart';

/// Layar "A2 · Daftar" di Figma.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _agreed = false;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreed) {
      showMessage(context, 'Setujui Syarat & Kebijakan Privasi dulu');
      return;
    }
    setState(() => _loading = true);
    try {
      final loggedIn = await ref.read(authRepositoryProvider).signUp(
            name: _name.text.trim(),
            email: _email.text.trim(),
            password: _password.text,
          );
      if (!mounted) return;
      if (!loggedIn) {
        // Supabase meminta konfirmasi email terlebih dahulu.
        await showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Cek email kamu'),
            content: Text(
              'Kami mengirim link konfirmasi ke ${_email.text.trim()}. '
              'Buka link itu, lalu masuk dengan email dan password kamu.',
            ),
            actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Oke'))],
          ),
        );
        if (mounted) context.go('/login');
      }
      // Jika langsung login, router otomatis membuka layar verifikasi nomor HP.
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppTopBar(title: 'Buat akun', onBack: () => context.go('/login')),
                const SizedBox(height: 20),
                Text('Mulai kerja bareng teman kelompokmu', style: AppText.h1.copyWith(color: c.textPrimary)),
                const SizedBox(height: 6),
                Text(
                  'Isi data di bawah. Nomor HP diverifikasi setelah ini.',
                  style: AppText.body.copyWith(color: c.textSecondary),
                ),
                const SizedBox(height: 20),
                AppTextField(
                  label: 'Nama lengkap',
                  controller: _name,
                  hint: 'Nama sesuai di kampus',
                  icon: Icons.person_outline_rounded,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: (v) => (v == null || v.trim().length < 2) ? 'Masukkan nama kamu' : null,
                ),
                const SizedBox(height: 14),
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
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Password',
                  controller: _password,
                  hint: 'Minimal 8 karakter',
                  icon: Icons.lock_outline_rounded,
                  obscureText: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (v) => (v == null || v.length < 8) ? 'Password minimal 8 karakter' : null,
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Ulangi password',
                  controller: _confirm,
                  hint: 'Ketik ulang password',
                  icon: Icons.lock_outline_rounded,
                  obscureText: true,
                  onSubmitted: (_) => _submit(),
                  validator: (v) => v != _password.text ? 'Password tidak sama' : null,
                ),
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => setState(() => _agreed = !_agreed),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Row(
                    children: [
                      Checkbox(value: _agreed, onChanged: (v) => setState(() => _agreed = v ?? false)),
                      Expanded(
                        child: Text(
                          'Saya setuju dengan Syarat & Kebijakan Privasi',
                          style: AppText.caption.copyWith(color: c.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PrimaryButton(label: 'Daftar', loading: _loading, onPressed: _submit),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Sudah punya akun?', style: AppText.body.copyWith(color: c.textSecondary)),
                    TextButton(onPressed: _loading ? null : () => context.go('/login'), child: const Text('Masuk')),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
