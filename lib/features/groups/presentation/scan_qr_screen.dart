import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/widgets/ui.dart';
import '../data/group_models.dart';

/// Layar "C3 · Scan QR" di Figma. Mengembalikan kode undangan (8 karakter) lewat `pop`.
class ScanQrScreen extends StatefulWidget {
  const ScanQrScreen({super.key});

  @override
  State<ScanQrScreen> createState() => _ScanQrScreenState();
}

class _ScanQrScreenState extends State<ScanQrScreen> {
  final _controller = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  bool _handled = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) return;
    for (final b in capture.barcodes) {
      final code = parseInviteCode(b.rawValue ?? '');
      if (code != null) {
        _handled = true;
        context.pop(code);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final white12 = Colors.white.withValues(alpha: 0.12);
    return Scaffold(
      backgroundColor: c.dark,
      body: Stack(
        children: [
          Positioned.fill(child: MobileScanner(controller: _controller, onDetect: _onDetect)),
          Positioned.fill(child: CustomPaint(painter: _ViewfinderPainter(color: c.primary))),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleIconButton(icon: Icons.arrow_back_rounded, tooltip: 'Kembali', background: white12, foreground: Colors.white, onPressed: () => context.pop()),
                      Expanded(child: Text('Scan kode QR', textAlign: TextAlign.center, style: AppText.title.copyWith(color: Colors.white))),
                      CircleIconButton(
                        icon: Icons.flashlight_on_outlined,
                        tooltip: 'Senter',
                        background: white12,
                        foreground: Colors.white,
                        onPressed: () => _controller.toggleTorch(),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const SizedBox(height: 300),
                  Text('Arahkan kamera ke kode QR grup', style: AppText.body.copyWith(color: Colors.white.withValues(alpha: 0.85))),
                  const Spacer(),
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('Tidak bisa scan?', style: AppText.title.copyWith(color: c.textPrimary)),
                        const SizedBox(height: 4),
                        Text('Masukkan kode undangan 8 karakter secara manual.', style: AppText.caption.copyWith(color: c.textSecondary)),
                        const SizedBox(height: 12),
                        SoftButton(label: 'Masukkan kode', onPressed: () => context.pop()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Menggelapkan sekeliling kotak scan dan menggambar sudut-sudut bingkai.
class _ViewfinderPainter extends CustomPainter {
  _ViewfinderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const box = 260.0;
    final rect = Rect.fromCenter(center: Offset(size.width / 2, size.height / 2 - 20), width: box, height: box);
    final shade = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(24)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(shade, Paint()..color = const Color(0x8812162A));
    final p = Paint()
      ..color = color
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const l = 48.0;
    for (final (dx, dy) in [(0.0, 0.0), (1.0, 0.0), (0.0, 1.0), (1.0, 1.0)]) {
      final x = rect.left + dx * box;
      final y = rect.top + dy * box;
      final sx = dx == 0 ? 1 : -1;
      final sy = dy == 0 ? 1 : -1;
      canvas.drawLine(Offset(x, y), Offset(x + sx * l, y), p);
      canvas.drawLine(Offset(x, y), Offset(x, y + sy * l), p);
    }
  }

  @override
  bool shouldRepaint(covariant _ViewfinderPainter old) => old.color != color;
}
