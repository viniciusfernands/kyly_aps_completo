import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../theme/app_theme.dart';

class BarcodeScannerScreen extends StatefulWidget {
  final String title;
  final String hint;

  const BarcodeScannerScreen({
    super.key,
    this.title = 'Aponte para o código',
    this.hint = 'Centralize o código na área de leitura',
  });

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  late final MobileScannerController _controller;
  bool _scanned = false;
  bool _torchOn = false;

  @override
  void initState() {
    super.initState();
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    final barcode = capture.barcodes.firstOrNull;
    if (barcode?.rawValue == null) return;

    final value = barcode!.rawValue!.trim();
    if (value.isEmpty) return;

    setState(() => _scanned = true);
    _controller.stop();

    // Retorna o valor lido para a tela anterior
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.title,
          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(null),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
              color: _torchOn ? AppColors.kylyYellow : Colors.white,
            ),
            onPressed: () {
              setState(() => _torchOn = !_torchOn);
              _controller.toggleTorch();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          // Câmera
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),

          // Overlay escuro com janela de leitura
          _ScanOverlay(),

          // Hint e instruções
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black87, Colors.transparent],
                ),
              ),
              child: Column(
                children: [
                  Text(
                    widget.hint,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  // Botão digitar manualmente
                  OutlinedButton.icon(
                    onPressed: () => _digitarManualmente(context),
                    icon: const Icon(Icons.keyboard, size: 16, color: Colors.white),
                    label: const Text('Digitar manualmente', style: TextStyle(color: Colors.white)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white54),
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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

  Future<void> _digitarManualmente(BuildContext context) async {
    await _controller.stop();
    if (!context.mounted) return;

    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _ManualInputSheet(),
    );

    if (result != null && result.isNotEmpty && context.mounted) {
      Navigator.of(context).pop(result);
    } else if (context.mounted) {
      _controller.start();
    }
  }
}

// ─── Overlay com janela de leitura ───────────────────────────────────────────

class _ScanOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    const windowSize = 260.0;
    final top = (size.height - windowSize) / 2 - 60;
    final left = (size.width - windowSize) / 2;

    return CustomPaint(
      size: size,
      painter: _OverlayPainter(
        scanWindow: Rect.fromLTWH(left, top, windowSize, windowSize),
      ),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final Rect scanWindow;
  _OverlayPainter({required this.scanWindow});

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = Colors.black.withAlpha(160);
    final clear = Paint()..blendMode = BlendMode.clear;
    final border = Paint()
      ..color = AppColors.kylyYellow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    // Fundo escuro
    canvas.saveLayer(Rect.fromLTWH(0, 0, size.width, size.height), Paint());
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), background);
    canvas.drawRRect(
      RRect.fromRectAndRadius(scanWindow, const Radius.circular(12)),
      clear,
    );
    canvas.restore();

    // Borda amarela
    canvas.drawRRect(
      RRect.fromRectAndRadius(scanWindow, const Radius.circular(12)),
      border,
    );

    // Cantos destacados
    const cornerLen = 28.0;
    const strokeW = 4.0;
    final c = Paint()
      ..color = AppColors.kylyYellow
      ..strokeWidth = strokeW
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Superior esquerdo
    canvas.drawLine(scanWindow.topLeft, scanWindow.topLeft + const Offset(cornerLen, 0), c);
    canvas.drawLine(scanWindow.topLeft, scanWindow.topLeft + const Offset(0, cornerLen), c);
    // Superior direito
    canvas.drawLine(scanWindow.topRight, scanWindow.topRight + const Offset(-cornerLen, 0), c);
    canvas.drawLine(scanWindow.topRight, scanWindow.topRight + const Offset(0, cornerLen), c);
    // Inferior esquerdo
    canvas.drawLine(scanWindow.bottomLeft, scanWindow.bottomLeft + const Offset(cornerLen, 0), c);
    canvas.drawLine(scanWindow.bottomLeft, scanWindow.bottomLeft + const Offset(0, -cornerLen), c);
    // Inferior direito
    canvas.drawLine(scanWindow.bottomRight, scanWindow.bottomRight + const Offset(-cornerLen, 0), c);
    canvas.drawLine(scanWindow.bottomRight, scanWindow.bottomRight + const Offset(0, -cornerLen), c);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ─── Sheet de input manual ────────────────────────────────────────────────────

class _ManualInputSheet extends StatefulWidget {
  @override
  State<_ManualInputSheet> createState() => _ManualInputSheetState();
}

class _ManualInputSheetState extends State<_ManualInputSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Digitar código',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.ink),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: 'Ex: 2000183-8532-4',
              filled: true,
              fillColor: AppColors.screenBg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.line),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: AppColors.accent, width: 2),
              ),
            ),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
              color: AppColors.ink,
              fontFamily: 'monospace',
            ),
            onSubmitted: (v) {
              if (v.trim().isNotEmpty) Navigator.of(context).pop(v.trim());
            },
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(null),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final v = _controller.text.trim();
                    if (v.isNotEmpty) Navigator.of(context).pop(v);
                  },
                  child: const Text('Confirmar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
