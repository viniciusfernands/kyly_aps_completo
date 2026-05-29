import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/picking_provider.dart';
import '../providers/sync_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class AbrirCaixaScreen extends StatelessWidget {
  const AbrirCaixaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final picking = context.watch<PickingProvider>();
    final operadorNome = context.read<AuthProvider>().operador?.nome.split(' ').first ?? '';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Montar Pedido'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                operadorNome.toUpperCase(),
                style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ETAPA 01 — ABRIR CAIXA',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft, letterSpacing: 0.12),
              ),
              const SizedBox(height: 8),
              const Text(
                'Bipe a papeleta\nda caixa',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.1, color: AppColors.ink),
              ),
              const SizedBox(height: 24),
              ScanField(
                label: 'Aguardando papeleta',
                hint: 'Sequência de Picking →\npegue a caixa e bipe o código',
                buttonLabel: 'Digitar papeleta',
                onScanned: (papeleta) async {
                  final pickingProv = context.read<PickingProvider>();
                  final ok = await pickingProv.abrirCaixa(papeleta);
                  if (ok && context.mounted) {
                    // Informa o SyncProvider sobre a caixa atual para controle de pendentes
                    context.read<SyncProvider>().setCaixaAtual(papeleta.trim().toUpperCase());
                    // Caixas em andamento (multi ou parcialmente coletadas) exibem
                    // a tela de retomada com resumo do progresso antes de continuar.
                    final destino = pickingProv.isRetomada ? '/retomada-caixa' : '/coleta';
                    Navigator.of(context).pushReplacementNamed(destino);
                  }
                },
              ),
              if (picking.erro.isNotEmpty) ...[
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.danger.withAlpha(80)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.danger, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(picking.erro, style: const TextStyle(color: AppColors.danger, fontSize: 15, fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Voltar ao menu'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
