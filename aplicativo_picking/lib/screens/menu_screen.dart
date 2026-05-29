import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/picking_provider.dart';
import '../providers/sync_provider.dart';
import '../database/database_helper.dart';
import '../theme/app_theme.dart';


class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  int _pecasHoje = 0;
  int _caixasHoje = 0;
  int _caixasPendentes = 0;

  @override
  void initState() {
    super.initState();
    _carregarTudo();
    final sync = context.read<SyncProvider>();
    // Liga o PickingProvider para disparar sync a cada bipagem/divergência.
    context.read<PickingProvider>().linkSyncProvider(sync);
    // Liga o AuthProvider para limpar o estado de sync no logout.
    context.read<AuthProvider>().linkSyncProvider(sync);
  }

  Future<void> _carregarTudo() async {
    final db = DatabaseHelper();
    final auth = context.read<AuthProvider>();

    // Stats do operador
    if (auth.operador?.id != null) {
      final stats = await db.getEstatisticasOperador(auth.operador!.id!);
      if (mounted) {
        setState(() {
          _pecasHoje = stats['pecas'] ?? 0;
          _caixasHoje = stats['caixas'] ?? 0;
        });
      }
    }

    // Contagem de caixas pendentes (emColeta ou multiSalva)
    final pendentes = await db.getCaixasPendentes();
    if (mounted) {
      setState(() {
        _caixasPendentes = pendentes.length;
      });
    }
  }

  Future<void> _abrirPendentes() async {
    await Navigator.of(context).pushNamed('/caixas-pendentes');
    // Recarrega contagem ao voltar (usuário pode ter retomado uma caixa)
    _carregarTudo();
  }

  /// Gatilho oculto (long-press no título) que reseta o estado das caixas,
  /// itens, coletas e divergências para o estado seed inicial. Útil entre
  /// ensaios da apresentação. Pede confirmação antes de executar.
  Future<void> _confirmarResetDemo(BuildContext context) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resetar estado da demo?'),
        content: const Text(
          'Todas as caixas voltarão para "aguardando", coletas e divergências '
          'serão apagadas e endereços redirecionados serão restaurados.\n\n'
          'Operadores, produtos e estoque são preservados.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.warning),
            child: const Text('Resetar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;

    await DatabaseHelper().resetarEstadoDemo();
    // Limpa estado de sync e do picking para começar do zero
    if (mounted) {
      context.read<SyncProvider>().limparSessao();
      _carregarTudo();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Estado da demo resetado.'),
          backgroundColor: AppColors.success,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final sync = context.watch<SyncProvider>();
    final nome = auth.operador?.nome.split(' ').first ?? '';
    final turno = auth.turno?.descricao ?? '';

    return Scaffold(
      appBar: AppBar(
        title: GestureDetector(
          onLongPress: () => _confirmarResetDemo(context),
          child: Text('Olá, $nome'),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                turno.toUpperCase(),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft, letterSpacing: 0.1),
              ),
            ),
          ),
        ],
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Stats
              Row(
                children: [
                  Expanded(child: _StatCard(value: '$_pecasHoje', label: 'Peças hoje')),
                  const SizedBox(width: 10),
                  Expanded(child: _StatCard(value: '$_caixasHoje', label: 'Caixas')),
                ],
              ),
              const SizedBox(height: 10),

              // Banner de sincronização — visível apenas quando relevante
              _SyncBanner(sync: sync),

              const SizedBox(height: 14),
              const Text(
                'MÓDULOS',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.inkSoft, letterSpacing: 0.15),
              ),
              const SizedBox(height: 10),
              _MenuItem(
                number: '1',
                label: 'Montar Pedido',
                active: true,
                onTap: () => Navigator.of(context).pushNamed('/abrir-caixa'),
              ),
              const SizedBox(height: 6),
              _MenuItem(
                number: '2',
                label: 'Retomar Pedido',
                active: true,
                badge: _caixasPendentes > 0 ? _caixasPendentes : null,
                onTap: _abrirPendentes,
              ),
              const SizedBox(height: 6),
              const _MenuItem(number: '3', label: 'Conferência', active: false),
              const SizedBox(height: 6),
              const _MenuItem(number: '4', label: 'Tag Especial', active: false),
              const SizedBox(height: 6),
              const _MenuItem(number: '5', label: 'Endereço Emb.', active: false),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final confirmar = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Encerrar sessão?'),
                        content: const Text('Sua sessão de trabalho será encerrada.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
                          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sair')),
                        ],
                      ),
                    );
                    if (confirmar == true && context.mounted) {
                      await context.read<AuthProvider>().encerrarSessao();
                      if (context.mounted) Navigator.of(context).pushReplacementNamed('/login-supervisor');
                    }
                  },
                  style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 10)),
                  child: const Text('Sair', style: TextStyle(fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Sync Banner ──────────────────────────────────────────────────────────────

class _SyncBanner extends StatelessWidget {
  final SyncProvider sync;
  const _SyncBanner({required this.sync});

  @override
  Widget build(BuildContext context) {
    // Sincronizando → spinner discreto
    if (sync.sincronizando) {
      return _banner(
        color: const Color(0xFFEFF6FF),
        border: const Color(0xFF93C5FD),
        icon: const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF2563EB)),
        ),
        label: 'Sincronizando com o servidor…',
        labelColor: const Color(0xFF1D4ED8),
      );
    }

    // Offline com pendentes → alerta laranja
    if (!sync.isOnline && sync.temPendentes) {
      return _banner(
        color: const Color(0xFFFFF7ED),
        border: const Color(0xFFFDBA74),
        icon: const Icon(Icons.cloud_off_rounded, size: 15, color: Color(0xFFEA580C)),
        label: 'Sem conexão · ${sync.pendentes} ${sync.pendentes == 1 ? 'registro pendente' : 'registros pendentes'}',
        labelColor: const Color(0xFFC2410C),
      );
    }

    // Online com pendentes → toque para sincronizar
    if (sync.isOnline && sync.temPendentes) {
      return GestureDetector(
        onTap: sync.sincronizarAgora,
        child: _banner(
          color: const Color(0xFFF0FDF4),
          border: const Color(0xFF86EFAC),
          icon: const Icon(Icons.cloud_upload_outlined, size: 15, color: Color(0xFF16A34A)),
          label: '${sync.pendentes} ${sync.pendentes == 1 ? 'registro pendente' : 'registros pendentes'} · Toque para sincronizar',
          labelColor: const Color(0xFF15803D),
          trailing: const Icon(Icons.chevron_right, size: 16, color: Color(0xFF16A34A)),
        ),
      );
    }

    // Última mensagem de sync (sucesso ou erro recente)
    if (sync.ultimaMensagem.isNotEmpty && sync.isOnline) {
      return _banner(
        color: const Color(0xFFF0FDF4),
        border: const Color(0xFF86EFAC),
        icon: const Icon(Icons.check_circle_outline, size: 15, color: Color(0xFF16A34A)),
        label: sync.ultimaMensagem,
        labelColor: const Color(0xFF15803D),
      );
    }

    // Nada para mostrar
    return const SizedBox.shrink();
  }

  Widget _banner({
    required Color color,
    required Color border,
    required Widget icon,
    required String label,
    required Color labelColor,
    Widget? trailing,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          icon,
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: labelColor),
            ),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }
}

// ── Stat Card ─────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  const _StatCard({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink, letterSpacing: -0.5)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 13, color: AppColors.inkSoft, letterSpacing: 0.08, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  final String number;
  final String label;
  final bool active;
  final int? badge;
  final VoidCallback? onTap;
  const _MenuItem({
    required this.number,
    required this.label,
    required this.active,
    this.badge,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: active ? onTap : null,
      child: AnimatedOpacity(
        opacity: active ? 1.0 : 0.4,
        duration: const Duration(milliseconds: 200),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: active ? AppColors.ink : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: active ? AppColors.ink : AppColors.line),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: active ? AppColors.kylyYellow : AppColors.line,
                  borderRadius: BorderRadius.circular(7),
                ),
                child: Center(
                  child: Text(
                    number,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: active ? AppColors.ink : AppColors.inkSoft,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : AppColors.ink,
                  ),
                ),
              ),
              // Badge de contagem (ex: caixas pendentes)
              if (badge != null && badge! > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.multiPurple,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '$badge',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Icon(
                Icons.chevron_right,
                color: active ? Colors.white.withAlpha(180) : AppColors.inkSoft,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
