import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/utils/phone.dart';
import '../../../core/widgets/show_message.dart';
import '../data/auth_error.dart';
import '../data/auth_repository.dart';

/// Dua langkah: (1) masukkan nomor HP → kirim kode, (2) masukkan kode OTP.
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
    final codeSent = _sentTo != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verifikasi nomor HP'),
        actions: [
          TextButton(
            onPressed: _loading ? null : () => ref.read(authRepositoryProvider).signOut(),
            child: const Text('Keluar'),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                codeSent
                    ? 'Masukkan 6 angka kode yang dikirim ke $_sentTo'
                    : 'Nomor HP dipakai agar teman bisa menemukan dan mengundangmu '
                        'dari kontak mereka.',
              ),
              const SizedBox(height: 24),
              if (!codeSent) ...[
                TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  autofillHints: const [AutofillHints.telephoneNumber],
                  onSubmitted: (_) => _sendCode(),
                  decoration: const InputDecoration(
                    labelText: 'Nomor HP',
                    hintText: '0812 3456 7890',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _loading ? null : _sendCode,
                  child: const Text('Kirim kode'),
                ),
              ] else ...[
                TextField(
                  controller: _code,
                  keyboardType: TextInputType.number,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onSubmitted: (_) => _verify(),
                  decoration: const InputDecoration(
                    labelText: 'Kode verifikasi',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _loading ? null : _verify,
                  child: const Text('Verifikasi'),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => setState(() {
                                _sentTo = null;
                                _code.clear();
                              }),
                      child: const Text('Ganti nomor'),
                    ),
                    TextButton(
                      onPressed: _loading ? null : _sendCode,
                      child: const Text('Kirim ulang kode'),
                    ),
                  ],
                ),
              ],
              if (_loading) ...[
                const SizedBox(height: 24),
                const Center(child: CircularProgressIndicator()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
