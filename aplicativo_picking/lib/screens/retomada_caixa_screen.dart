import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/picking_provider.dart';
import '../theme/app_theme.dart';

class RetomadaCaixaScreen extends StatelessWidget {
  const RetomadaCaixaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final picking = context.watch<PickingProvider>();
    final operadorNome =
        context.read<AuthProvider>().operador?.nome.split(' ').first ?? '';

    final caixa = picking.caixa;
    final itens = picking.itens;

    if (caixa == null) {
      // Situação inesperada — volta para o menu
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed('/menu');
      });
      return const SizedBox.shrink();
    }

    final totalPlanejado = picking.totalPecasPlanejadas;
    final totalColetado = picking.totalPecasColetadas;
    final progresso = picking.progressoGeral;

    // wasMultiSalva e wasParcial são definidos pelo provider antes de alterar
    // o status da caixa, garantindo a distinção correta mesmo após o status
    // ser sobrescrito para emColeta.
    final isMulti = picking.wasMultiSalva;
    final isParcial = picking.wasParcial;

    final itensConcluidos =
        itens.where((i) => i.status == StatusItem.completo).length;
    final itensEmFalta =
        itens.where((i) => i.status == StatusItem.emFalta).length;
    final itensPendentes =
        itens.where((i) => i.status == StatusItem.pendente).length;

    // Identifica qual é o próximo item: primeiro pendente, ou primeiro emFalta
    // para caixas parciais onde não há mais pendentes.
    final proximoIndex = () {
      final p = itens.indexWhere((i) => i.status == StatusItem.pendente);
      return p >= 0 ? p : itens.indexWhere((i) => i.status == StatusItem.emFalta);
    }();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Retomar Coleta'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                operadorNome.toUpperCase(),
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.inkSoft,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // ── Cabeçalho da caixa ──────────────────────────────────────────
            _CaixaHeader(
              papeleta: caixa.numeroPapeleta,
              isMulti: isMulti,
              isParcial: isParcial,
              totalColetado: totalColetado,
              totalPlanejado: totalPlanejado,
              progresso: progresso,
              itensConcluidos: itensConcluidos,
              itensEmFalta: itensEmFalta,
              itensPendentes: itensPendentes,
            ),

            // ── Lista de itens ───────────────────────────────────────────────
            Expanded(
              child: ListView.separated(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                itemCount: itens.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (context, index) {
                  final item = itens[index];
                  final isProximo = index == proximoIndex;
                  return _ItemRow(
                    item: item,
                    isProximo: isProximo,
                  );
                },
              ),
            ),

            // ── Botões ───────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () => Navigator.of(context)
                          .pushReplacementNamed('/coleta'),
                      icon: const Icon(Icons.play_arrow_rounded, size: 20),
                      label: const Text('Continuar Coleta'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Bipar outra caixa'),
                    ),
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

// ── Cabeçalho ─────────────────────────────────────────────────────────────────

class _CaixaHeader extends StatelessWidget {
  final String papeleta;
  final bool isMulti;
  final bool isParcial;
  final int totalColetado;
  final int totalPlanejado;
  final double progresso;
  final int itensConcluidos;
  final int itensEmFalta;
  final int itensPendentes;

  const _CaixaHeader({
    required this.papeleta,
    required this.isMulti,
    required this.isParcial,
    required this.totalColetado,
    required this.totalPlanejado,
    required this.progresso,
    required this.itensConcluidos,
    required this.itensEmFalta,
    required this.itensPendentes,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = isMulti
        ? AppColors.multiPurple
        : isParcial
            ? AppColors.danger
            : AppColors.warning;
    final badgeBg = isMulti
        ? AppColors.multiBg
        : isParcial
            ? AppColors.dangerBg
            : AppColors.warningBg;
    final badgeLabel = isMulti
        ? 'MULTI SALVA'
        : isParcial
            ? 'PARCIAL'
            : 'EM ANDAMENTO';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Badge de status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              badgeLabel,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.12,
                color: badgeColor,
              ),
            ),
          ),
          const SizedBox(height: 10),

          // Papeleta
          Text(
            papeleta,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Sequência de Picking · retomada',
            style: TextStyle(fontSize: 13, color: AppColors.inkSoft),
          ),
          const SizedBox(height: 16),

          // Contador de peças + barra de progresso
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$totalColetado',
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                  color: AppColors.ink,
                  height: 1,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6, left: 4),
                child: Text(
                  '/$totalPlanejado peças',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Barra de progresso
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: progresso,
              minHeight: 8,
              backgroundColor: AppColors.line,
              valueColor: AlwaysStoppedAnimation<Color>(
                progresso >= 1.0 ? AppColors.success : AppColors.kylyYellow,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Stats de itens
          Row(
            children: [
              _StatChip(
                label: '$itensConcluidos concluídos',
                color: AppColors.success,
                bg: AppColors.successBg,
                icon: Icons.check_circle_outline_rounded,
              ),
              if (itensEmFalta > 0) ...[
                const SizedBox(width: 8),
                _StatChip(
                  label: '$itensEmFalta em falta',
                  color: AppColors.warning,
                  bg: AppColors.warningBg,
                  icon: Icons.remove_circle_outline_rounded,
                ),
              ],
              const SizedBox(width: 8),
              _StatChip(
                label: '$itensPendentes pendentes',
                color: AppColors.inkSoft,
                bg: AppColors.line,
                icon: Icons.radio_button_unchecked_rounded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;
  final IconData icon;

  const _StatChip({
    required this.label,
    required this.color,
    required this.bg,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ── Item Row ──────────────────────────────────────────────────────────────────

class _ItemRow extends StatelessWidget {
  final ItemCaixa item;
  final bool isProximo;

  const _ItemRow({required this.item, required this.isProximo});

  @override
  Widget build(BuildContext context) {
    final produto = item.produto;
    final endereco = item.endereco;

    final (Color borderColor, Color bgColor, Color iconColor, IconData iconData,
        String statusLabel) = switch (item.status) {
      StatusItem.completo => (
          AppColors.success,
          AppColors.successBg,
          AppColors.success,
          Icons.check_circle_rounded,
          'Completo',
        ),
      StatusItem.emFalta => (
          AppColors.warning,
          AppColors.warningBg,
          AppColors.warning,
          Icons.remove_circle_rounded,
          'Em falta',
        ),
      StatusItem.pendente when isProximo => (
          AppColors.kylyYellow,
          const Color(0xFFFFFBE6),
          AppColors.ink,
          Icons.play_circle_filled_rounded,
          'Próximo',
        ),
      StatusItem.pendente => (
          AppColors.line,
          Colors.white,
          AppColors.inkSoft,
          Icons.radio_button_unchecked_rounded,
          'Pendente',
        ),
    };

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor, width: isProximo ? 1.5 : 1),
      ),
      child: Row(
        children: [
          // Ícone de status
          Icon(iconData, size: 22, color: iconColor),
          const SizedBox(width: 12),

          // SKU e endereço
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  produto?.skuCompleto ?? 'SKU desconhecido',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: item.status == StatusItem.pendente && !isProximo
                        ? AppColors.inkSoft
                        : AppColors.ink,
                  ),
                ),
                if (produto != null)
                  Text(
                    produto.descricao,
                    style: const TextStyle(
                        fontSize: 12, color: AppColors.inkSoft),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                if (endereco != null)
                  Text(
                    endereco.codigo,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSoft,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          // Contador + label
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${item.qtdColetada}/${item.qtdPlanejada}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: iconColor,
                  letterSpacing: -0.3,
                ),
              ),
              Text(
                statusLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: iconColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
