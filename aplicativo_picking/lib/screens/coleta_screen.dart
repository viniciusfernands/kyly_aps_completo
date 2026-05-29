import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/picking_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class ColetaScreen extends StatelessWidget {
  const ColetaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final picking = context.watch<PickingProvider>();
    final auth = context.read<AuthProvider>();

    // Redirecionar para telas de resultado
    if (picking.state == PickingState.finalizada) {
      return _ResultScreen(
        color: AppColors.success,
        icon: Icons.check_circle_outline_rounded,
        title: 'Caixa finalizada!',
        subtitle: 'Todas as ${picking.totalPecasColetadas} peças\nforam coletadas.',
        detail: '${picking.caixa?.numeroPapeleta} · ${picking.totalPecasColetadas}/${picking.totalPecasPlanejadas}',
        nextStep: 'Feche a caixa, bipe a papeleta\ne leve para o local demarcado.',
        buttonLabel: 'Confirmar fechamento',
        onConfirm: () => _finalizarEVoltar(context, picking),
      );
    }

    if (picking.state == PickingState.parcial) {
      return _ResultScreen(
        color: AppColors.warning,
        icon: Icons.warning_amber_rounded,
        title: 'Caixa com\npicking parcial',
        subtitle: 'Faltaram peças por desabastecimento.',
        detail: '${picking.caixa?.numeroPapeleta} · ${picking.totalPecasColetadas}/${picking.totalPecasPlanejadas}',
        nextStep: 'Coloque a caixa nas prateleiras\nde Caixas Abertas.',
        buttonLabel: 'Confirmar e continuar',
        onConfirm: () => _finalizarEVoltar(context, picking),
      );
    }

    if (picking.state == PickingState.multiSalva) {
      return _ResultScreen(
        color: AppColors.multiPurple,
        icon: Icons.save_alt_rounded,
        title: 'Caixa salva\ncomo Multi',
        subtitle: 'A coleta continuará\nem outro andar.',
        detail: '${picking.caixa?.numeroPapeleta} · ${picking.totalPecasColetadas}/${picking.totalPecasPlanejadas}',
        nextStep: 'Destine a caixa para o local\nde Caixas Multi.',
        buttonLabel: 'Confirmar',
        onConfirm: () => _finalizarEVoltar(context, picking),
      );
    }

    // 3.1 / 3.2 — Peça válida (item em progresso ou item completo)
    if (picking.state == PickingState.feedbackOk) {
      final itemCompleto = picking.itemAtual?.estaCompleto ?? false;
      return FeedbackOverlay(
        isSuccess: true,
        title: itemCompleto ? 'Item completo!' : 'Peça válida!',
        subtitle: picking.mensagemFeedback,
        buttonLabel: 'Continuar',
        onContinue: picking.continuarAposFeedback,
      );
    }

    // 3.3 — SKU não pertence à caixa
    if (picking.state == PickingState.feedbackErro) {
      return FeedbackOverlay(
        isSuccess: false,
        title: 'SKU não pertence\nà caixa',
        subtitle: picking.mensagemFeedback,
        buttonLabel: 'Entendi · Continuar',
        onContinue: picking.continuarAposFeedback,
      );
    }

    // 3.4 — Peça sem saldo
    if (picking.state == PickingState.feedbackDuplicado) {
      return FeedbackOverlay(
        isSuccess: false,
        title: 'Peça sem saldo',
        subtitle: picking.mensagemFeedback,
        buttonLabel: 'Entendi · Continuar',
        onContinue: picking.continuarAposFeedback,
      );
    }

    // Peça com defeito — seleção de motivo
    if (picking.state == PickingState.registrandoDivergencia) {
      return _DefeitoScreen(
        onCancelar: picking.cancelarRegistroDivergencia,
        onConfirmar: (motivo) => picking.confirmarPecaComDefeito(
          motivo,
          auth.sessaoId ?? 0,
        ),
      );
    }

    final item = picking.itemAtual;
    final produto = item?.produto;
    final endereco = item?.endereco;

    if (item == null || produto == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final sessaoId = auth.sessaoId ?? 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => _confirmarSaida(context, picking),
        ),
        title: const Text('Coleta'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                '${picking.itensConcluidos + 1}/${picking.totalItens}',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.inkSoft),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Barra de progresso
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: ProgressStrip(value: picking.progressoGeral),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card de endereço / pick info
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.ink,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ENDEREÇO',
                            style: TextStyle(color: Color(0x80FFFFFF), fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.15),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            endereco?.codigo ?? '---',
                            style: const TextStyle(
                              color: AppColors.kylyYellow,
                              fontSize: 36,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.03,
                              fontFamily: 'monospace',
                            ),
                          ),
                          const SizedBox(height: 8),
                          InfoRow(label: 'Referência', value: produto.referencia),
                          InfoRow(label: 'Cor', value: produto.cor),
                          InfoRow(label: 'Tamanho', value: produto.tamanho),
                          InfoRow(label: 'Descrição', value: produto.descricao, isLast: true),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Quantidade
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.kylyYellow,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'COLETADAS',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.15, color: AppColors.ink),
                                ),
                                const SizedBox(height: 2),
                                RichText(
                                  text: TextSpan(
                                    style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w800, fontSize: 44, color: AppColors.ink),
                                    children: [
                                      TextSpan(text: '${item.qtdColetada}'),
                                      TextSpan(
                                        text: '/${item.qtdPlanejada}',
                                        style: const TextStyle(fontSize: 28, color: Color(0x66000000)),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (item.qtdPlanejada - item.qtdColetada > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppColors.ink,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                children: [
                                  const Text('FALTAM', style: TextStyle(color: AppColors.kylyYellow, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.1)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.qtdPlanejada - item.qtdColetada}',
                                    style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w800, fontFamily: 'monospace'),
                                  ),
                                  const Text('peças', style: TextStyle(color: Color(0x99FFFFFF), fontSize: 12)),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Campo de scan
                    ScanField(
                      label: item.qtdColetada == 0
                          ? 'Bipe a 1ª peça'
                          : 'Bipe a ${item.qtdColetada + 1}ª peça (faltam ${item.qtdPlanejada - item.qtdColetada})',
                      hint: 'SKU: ${produto.referencia}-${produto.cor}-${produto.tamanho}',
                      buttonLabel: 'Digitar código',
                      onScanned: (codigo) => picking.registrarBipagem(codigo, sessaoId),
                    ),
                    const SizedBox(height: 12),

                    // Botão peça com defeito → cestinho
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: picking.iniciarRegistroDivergencia,
                        icon: const Icon(Icons.report_problem_outlined, size: 20),
                        label: const Text('Peça com defeito → cestinho'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.danger,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Botão item em falta
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () => _verificarOutrosEnderecos(context, picking, produto.referencia, produto.cor, produto.tamanho, endereco?.codigo ?? '---'),
                        icon: const Icon(Icons.remove_circle_outline, size: 20),
                        label: const Text('Retirar item em falta'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.warning,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Botão salvar como multi
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _confirmarSalvarMulti(context, picking),
                        icon: const Icon(Icons.save_alt, size: 20),
                        label: const Text('Salvar como Multi (outro andar)'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.multiPurple,
                          side: const BorderSide(color: AppColors.multiPurple),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _verificarOutrosEnderecos(BuildContext context, PickingProvider picking,
      String ref, String cor, String tam, String endereco) async {
    final alternativos = await picking.buscarEnderecosAlternativos();
    if (!context.mounted) return;

    if (alternativos.isNotEmpty) {
      _mostrarOutrosEnderecos(context, picking, alternativos, ref, cor, tam, endereco);
    } else {
      _confirmarItemEmFalta(context, picking, ref, cor, tam, endereco);
    }
  }

  void _mostrarOutrosEnderecos(BuildContext context, PickingProvider picking,
      List<EstoqueAlternativo> alternativos, String ref, String cor, String tam, String enderecoAtual) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.85,
        builder: (_, scrollCtrl) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.line, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              const Text('Outros endereços disponíveis', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
              const SizedBox(height: 4),
              Text('$ref · $cor · $tam', style: const TextStyle(fontFamily: 'monospace', fontSize: 14, color: AppColors.inkSoft)),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  controller: scrollCtrl,
                  itemCount: alternativos.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final alt = alternativos[i];
                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: AppColors.line),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  alt.endereco.codigo,
                                  style: const TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${alt.quantidade} peças disponíveis',
                                  style: const TextStyle(fontSize: 15, color: AppColors.inkSoft),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              picking.redirecionarParaEndereco(alt.endereco);
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            ),
                            child: const Text('Ir'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    _confirmarItemEmFalta(context, picking, ref, cor, tam, enderecoAtual);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.warning,
                    side: const BorderSide(color: AppColors.warning),
                  ),
                  child: const Text('Marcar em falta mesmo assim'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmarItemEmFalta(BuildContext context, PickingProvider picking,
      String ref, String cor, String tam, String endereco) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Item em falta', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.warningBg, borderRadius: BorderRadius.circular(8)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Você está pulando a coleta de:', style: TextStyle(fontSize: 14, color: Color(0xFF78350F))),
                  const SizedBox(height: 6),
                  Text('$ref · $cor · $tam', style: const TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 2),
                  Text('@ $endereco', style: const TextStyle(fontFamily: 'monospace', fontSize: 14, color: AppColors.inkSoft)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text('A caixa será marcada como parcial se a peça não for coletada.', style: TextStyle(fontSize: 15, color: AppColors.inkSoft)),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      picking.marcarItemEmFalta();
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
                    child: const Text('Confirmar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmarSalvarMulti(BuildContext context, PickingProvider picking) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Salvar como Multi?'),
        content: const Text('A caixa ficará salva e você poderá retomar a coleta em outro andar.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              picking.salvarComoMulti();
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.multiPurple),
            child: const Text('Salvar como Multi'),
          ),
        ],
      ),
    );
  }

  void _confirmarSaida(BuildContext context, PickingProvider picking) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da coleta?'),
        content: const Text('O progresso atual será perdido se não salvar como Multi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Continuar coleta')),
          OutlinedButton(
            onPressed: () {
              picking.resetar();
              Navigator.pop(ctx);
              Navigator.of(context).pushReplacementNamed('/menu');
            },
            child: const Text('Sair mesmo assim'),
          ),
        ],
      ),
    );
  }

  void _finalizarEVoltar(BuildContext context, PickingProvider picking) {
    picking.resetar();
    Navigator.of(context).pushReplacementNamed('/menu');
  }
}

class _DefeitoScreen extends StatefulWidget {
  final VoidCallback onCancelar;
  final Future<void> Function(MotivoDivergencia) onConfirmar;

  const _DefeitoScreen({required this.onCancelar, required this.onConfirmar});

  @override
  State<_DefeitoScreen> createState() => _DefeitoScreenState();
}

class _DefeitoScreenState extends State<_DefeitoScreen> {
  MotivoDivergencia? _selecionado;
  bool _salvando = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: widget.onCancelar,
        ),
        title: const Text('Peça com defeito'),
        backgroundColor: AppColors.dangerBg,
        foregroundColor: AppColors.danger,
      ),
      backgroundColor: AppColors.dangerBg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.danger.withAlpha(80)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 28),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Selecione o motivo e envie\na peça ao cestinho indicado.',
                        style: TextStyle(fontSize: 15, color: AppColors.ink, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'MOTIVO DO DEFEITO',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 0.15, color: AppColors.inkSoft),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: GridView.count(
                  crossAxisCount: 2,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.4,
                  children: [
                    for (final motivo in MotivoDivergencia.values)
                      _DefeitoBotao(
                        label: motivo.label,
                        selected: _selecionado == motivo,
                        onTap: () => setState(() => _selecionado = motivo),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: (_selecionado == null || _salvando)
                      ? null
                      : () async {
                          setState(() => _salvando = true);
                          await widget.onConfirmar(_selecionado!);
                        },
                  icon: _salvando
                      ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.check_rounded, size: 20),
                  label: const Text('Confirmar · Enviar ao cestinho'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.danger,
                    disabledBackgroundColor: AppColors.line,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DefeitoBotao extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DefeitoBotao({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: BoxDecoration(
          color: selected ? AppColors.danger : Colors.white,
          border: Border.all(
            color: selected ? AppColors.danger : AppColors.line,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: selected ? Colors.white : AppColors.ink,
          ),
        ),
      ),
    );
  }
}

class _ResultScreen extends StatelessWidget {
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final String detail;
  final String nextStep;
  final String buttonLabel;
  final VoidCallback onConfirm;

  const _ResultScreen({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.detail,
    required this.nextStep,
    required this.buttonLabel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        color: color,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(50),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: Colors.white, size: 54),
                ),
                const SizedBox(height: 24),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: -0.5),
                ),
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withAlpha(230), fontSize: 17),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(40),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    detail,
                    style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  nextStep,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white.withAlpha(220), fontSize: 16, height: 1.4),
                ),
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: onConfirm,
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
      ),
    );
  }
}
