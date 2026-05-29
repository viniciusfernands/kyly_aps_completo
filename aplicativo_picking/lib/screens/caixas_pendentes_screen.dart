import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/picking_provider.dart';
import '../providers/sync_provider.dart';
import '../theme/app_theme.dart';

class CaixasPendentesScreen extends StatefulWidget {
  const CaixasPendentesScreen({super.key});

  @override
  State<CaixasPendentesScreen> createState() => _CaixasPendentesScreenState();
}

class _CaixasPendentesScreenState extends State<CaixasPendentesScreen> {
  late Future<List<CaixaResumo>> _futureResumos;

  @override
  void initState() {
    super.initState();
    _futureResumos = DatabaseHelper().getCaixasPendentes();
  }

  void _recarregar() {
    setState(() {
      _futureResumos = DatabaseHelper().getCaixasPendentes();
    });
  }

  Future<void> _retomar(CaixaResumo resumo) async {
    final picking = context.read<PickingProvider>();
    final sync = context.read<SyncProvider>();

    final ok = await picking.abrirCaixa(resumo.caixa.numeroPapeleta);
    if (!ok || !mounted) return;

    sync.setCaixaAtual(resumo.caixa.numeroPapeleta);
    Navigator.of(context).pushNamed('/retomada-caixa');
  }

  @override
  Widget build(BuildContext context) {
    final operadorNome =
        context.read<AuthProvider>().operador?.nome.split(' ').first ?? '';

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('Caixas Pendentes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
            onPressed: _recarregar,
            tooltip: 'Recarregar',
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                operadorNome.toUpperCase(),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<List<CaixaResumo>>(
          future: _futureResumos,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColors.ink,
                  strokeWidth: 2,
                ),
              );
            }

            if (snapshot.hasError) {
              return _ErroView(onRetry: _recarregar);
            }

            final resumos = snapshot.data ?? [];

            if (resumos.isEmpty) {
              return const _VazioView();
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header com contagem
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                  child: Row(
                    children: [
                      Text(
                        '${resumos.length} ${resumos.length == 1 ? 'caixa' : 'caixas'} em andamento',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.inkSoft,
                          letterSpacing: 0.1,
                        ),
                      ),
                    ],
                  ),
                ),

                // Lista
                Expanded(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    itemCount: resumos.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      return _CaixaCard(
                        resumo: resumos[index],
                        onTap: () => _retomar(resumos[index]),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ── Card de caixa ─────────────────────────────────────────────────────────────

class _CaixaCard extends StatelessWidget {
  final CaixaResumo resumo;
  final VoidCallback onTap;

  const _CaixaCard({required this.resumo, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isMulti = resumo.isMulti;
    final isParcial = resumo.isParcial;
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

    final progresso = resumo.progresso;
    final porcentagem = (progresso * 100).round();

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Linha 1: papeleta + badge + seta
            Row(
              children: [
                // Badge de status
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    badgeLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.1,
                      color: badgeColor,
                    ),
                  ),
                ),
                const Spacer(),
                Icon(Icons.chevron_right_rounded,
                    size: 20, color: AppColors.inkSoft),
              ],
            ),
            const SizedBox(height: 8),

            // Papeleta
            Text(
              resumo.caixa.numeroPapeleta,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 12),

            // Barra de progresso
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progresso,
                minHeight: 6,
                backgroundColor: AppColors.line,
                valueColor: AlwaysStoppedAnimation<Color>(
                  progresso >= 1.0
                      ? AppColors.success
                      : isMulti
                          ? AppColors.multiPurple
                          : AppColors.kylyYellow,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Linha de stats
            Row(
              children: [
                // Peças coletadas
                _Stat(
                  value: '${resumo.pecasColetadas}/${resumo.totalPecas}',
                  label: 'peças',
                  color: AppColors.ink,
                ),
                const SizedBox(width: 16),
                // Progresso %
                _Stat(
                  value: '$porcentagem%',
                  label: 'concluído',
                  color: AppColors.inkSoft,
                ),
                const Spacer(),
                // Pendentes
                if (resumo.itensPendentes > 0)
                  _StatChip(
                    label: '${resumo.itensPendentes} pendente${resumo.itensPendentes == 1 ? '' : 's'}',
                    color: AppColors.inkSoft,
                    bg: AppColors.line,
                  ),
                if (resumo.itensEmFalta > 0) ...[
                  const SizedBox(width: 6),
                  _StatChip(
                    label: '${resumo.itensEmFalta} em falta',
                    color: AppColors.warning,
                    bg: AppColors.warningBg,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  const _Stat({required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: color,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(width: 3),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.inkSoft,
          ),
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  final String label;
  final Color color;
  final Color bg;
  const _StatChip(
      {required this.label, required this.color, required this.bg});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

// ── Estado vazio ──────────────────────────────────────────────────────────────

class _VazioView extends StatelessWidget {
  const _VazioView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.successBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                size: 40,
                color: AppColors.success,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Nenhuma caixa pendente',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Todas as caixas foram finalizadas\nou nenhuma coleta foi iniciada ainda.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.inkSoft,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Voltar ao menu'),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Estado de erro ────────────────────────────────────────────────────────────

class _ErroView extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErroView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 48, color: AppColors.danger),
            const SizedBox(height: 16),
            const Text(
              'Erro ao carregar caixas',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onRetry,
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
