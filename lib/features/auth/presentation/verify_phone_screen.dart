import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/phone.dart';
import '../../../core/widgets/ui.dart';
import '../data/auth_error.dart';
import '../data/auth_repository.dart';

/// Layar "A3 · Verifikasi nomor HP" di Figma.
/// Dua langkah: (1) masukkan nomor HP → kirim kode, (2) masukkan 6 digit kode OTP.
class VerifyPhoneScreen extends ConsumerStatefulWidget {
  const VerifyPhoneScreen({super.key});

  @override
  ConsumerState<VerifyPhoneScreen> createState() => _VerifyPhoneScreenState();
}

class _VerifyPhoneScreenState extends ConsumerState<VerifyPhoneScreen> {
  final _phone = TextEditingController();
  final _code = TextEditingController();
  String? _sentTo; // nomor (format +62...) yang sudah dikirimi kode
  bool _loading = false;

  @override
  void dispose() {
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final phone = normalizePhone(_phone.text);
    if (phone == null) {
      showMessage(context, 'Nomor HP tidak valid. Contoh: 0812 3456 7890');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).sendPhoneOtp(phone);
      if (mounted) setState(() => _sentTo = phone);
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.length != 6) {
      showMessage(context, 'Kode terdiri dari 6 angka');
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).verifyPhoneOtp(phone: _sentTo!, code: code);
      // Router otomatis membuka halaman utama setelah nomor terverifikasi.
    } catch (e) {
      if (mounted) showMessage(context, authErrorMessage(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final codeSent = _sentTo != null;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTopBar(
                title: 'Verifikasi',
                actions: [
                  TextButton(
                    onPressed: _loading ? null : () => ref.read(authRepositoryProvider).signOut(),
                    child: const Text('Keluar'),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconTile(icon: Icons.phone_iphone_rounded, size: 72, radius: 24),
                      const SizedBox(height: 16),
                      Text(
                        codeSent ? 'Masukkan kode verifikasi' : 'Verifikasi nomor HP',
                        style: AppText.h1.copyWith(color: c.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        codeSent
                            ? 'Kode 6 digit sudah dikirim lewat SMS ke $_sentTo'
                            : 'Nomor HP dipakai agar teman bisa menemukan dan mengundangmu dari kontak mereka.',
                        style: AppText.body.copyWith(color: c.textSecondary),
                      ),
                      const SizedBox(height: 24),
                      if (!codeSent)
                        AppTextField(
                          label: 'Nomor HP',
                          controller: _phone,
                          hint: '0812 3456 7890',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                          autofillHints: const [AutofillHints.telephoneNumber],
                          onSubmitted: (_) => _sendCode(),
                        )
                      else ...[
                        CodeInput(controller: _code, length: 6, onCompleted: (_) => _verify()),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            TextButton(
                              onPressed: _loading ? null : _sendCode,
                              child: Text('Kirim ulang kode', style: AppText.caption.copyWith(color: c.primary)),
                            ),
                            const Spacer(),
                            TextButton(
                              onPressed: _loading
                                  ? null
                                  : () => setState(() {
                                        _sentTo = null;
                                        _code.clear();
                                      }),
                              child: Text('Ganti nomor', style: AppText.caption.copyWith(color: c.primary)),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: c.primarySoft, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Row(
                  children: [
                    Icon(Icons.lock_outline_rounded, size: 18, color: c.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Nomor HP-mu hanya dipakai agar teman bisa menemukanmu dari kontak.',
                        style: AppText.caption.copyWith(color: c.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              PrimaryButton(
                label: codeSent ? 'Verifikasi' : 'Kirim kode',
                loading: _loading,
                onPressed: codeSent ? _verify : _sendCode,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
