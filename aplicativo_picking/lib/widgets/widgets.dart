import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';
import '../screens/barcode_scanner_screen.dart';

// ─── KylyLogo ────────────────────────────────────────────────────────────────

/// Logo vetorial oficial da Kyly.
///
/// O SVG original tem proporção 1156×872 (≈ 4:3).
/// O parâmetro [height] controla o tamanho — a largura é calculada
/// automaticamente para manter a proporção correta.
class KylyLogo extends StatelessWidget {
  /// Altura do logo em pixels lógicos. Padrão: 36.
  final double height;

  // Mantido para não quebrar chamadas existentes que usavam fontSize.
  // O valor é ignorado — height define o tamanho agora.
  // ignore: unused_element
  final double fontSize;

  const KylyLogo({super.key, this.height = 36, this.fontSize = 16});

  @override
  Widget build(BuildContext context) {
    // Proporção original do SVG: 1156 / 872 ≈ 1.326
    final double width = height * (1156 / 872);
    return Transform.rotate(
      angle: -0.035,
      child: SvgPicture.asset(
        'assets/kyly-logo.svg',
        width: width,
        height: height,
        fit: BoxFit.contain,
      ),
    );
  }
}

// ─── ScanField ───────────────────────────────────────────────────────────────

class ScanField extends StatefulWidget {
  final String label;
  final String hint;
  final String buttonLabel;
  final void Function(String) onScanned;

  const ScanField({
    super.key,
    required this.label,
    required this.hint,
    required this.onScanned,
    this.buttonLabel = 'Digitar código',
  });

  @override
  State<ScanField> createState() => _ScanFieldState();
}

class _ScanFieldState extends State<ScanField> {
  final _controller = TextEditingController();
  bool _typing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final val = _controller.text.trim();
    if (val.isNotEmpty) {
      widget.onScanned(val);
      _controller.clear();
      setState(() => _typing = false);
    }
  }

  Future<void> _abrirScanner() async {
    final result = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => BarcodeScannerScreen(
          title: widget.label,
          hint: widget.hint,
        ),
        fullscreenDialog: true,
      ),
    );
    if (result != null && result.isNotEmpty) {
      widget.onScanned(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    // ── Modo digitação ──────────────────────────────────────────────────────
    if (_typing) {
      return Container(
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: AppColors.accent, width: 2),
          borderRadius: BorderRadius.circular(12),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                hintText: 'Digite o código',
                border: InputBorder.none,
                isDense: true,
              ),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
                color: AppColors.ink,
                fontFamily: 'monospace',
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _typing = false),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _submit,
                    child: const Text('Confirmar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // ── Modo idle — dois botões ─────────────────────────────────────────────
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Ícone + labels
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.ink,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.qr_code_scanner, color: AppColors.kylyYellow, size: 30),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.label,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.hint,
                      style: const TextStyle(fontSize: 13, color: AppColors.inkSoft),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Botões lado a lado
          Row(
            children: [
              // Câmera / Scanner
              Expanded(
                flex: 3,
                child: ElevatedButton.icon(
                  onPressed: _abrirScanner,
                  icon: const Icon(Icons.camera_alt_rounded, size: 20),
                  label: const Text('Escanear'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    foregroundColor: AppColors.kylyYellow,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Digitar manualmente
              Expanded(
                flex: 2,
                child: OutlinedButton.icon(
                  onPressed: () => setState(() => _typing = true),
                  icon: const Icon(Icons.keyboard, size: 18),
                  label: const Text('Digitar'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.ink,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─── ShiftBadge ──────────────────────────────────────────────────────────────

class ShiftBadge extends StatelessWidget {
  final String text;
  const ShiftBadge(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(color: AppColors.kylyYellow, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              color: AppColors.kylyYellow,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.08,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── ProgressStrip ───────────────────────────────────────────────────────────

class ProgressStrip extends StatelessWidget {
  final double value;
  final Color color;
  const ProgressStrip({super.key, required this.value, this.color = AppColors.success});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 8,
      decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(4)),
      child: FractionallySizedBox(
        widthFactor: value.clamp(0, 1),
        alignment: Alignment.centerLeft,
        child: Container(
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)),
        ),
      ),
    );
  }
}

// ─── InfoRow ─────────────────────────────────────────────────────────────────

class InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLast;
  const InfoRow({super.key, required this.label, required this.value, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        border: isLast ? null : const Border(bottom: BorderSide(color: Color(0x1AFFFFFF))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              color: Color(0x80FFFFFF),
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.12,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

// ─── FeedbackScreen ──────────────────────────────────────────────────────────

class FeedbackOverlay extends StatelessWidget {
  final bool isSuccess;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onContinue;

  const FeedbackOverlay({
    super.key,
    required this.isSuccess,
    required this.title,
    required this.subtitle,
    required this.onContinue,
    this.buttonLabel = 'Continuar',
  });

  @override
  Widget build(BuildContext context) {
    final bg = isSuccess ? AppColors.success : AppColors.danger;
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(50),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  isSuccess ? Icons.check_rounded : Icons.close_rounded,
                  color: Colors.white,
                  size: 68,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white.withAlpha(230), fontSize: 17),
              ),
              const SizedBox(height: 36),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: onContinue,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: BorderSide(color: Colors.white.withAlpha(100), width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 20),
                  ),
                  child: Text(buttonLabel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
