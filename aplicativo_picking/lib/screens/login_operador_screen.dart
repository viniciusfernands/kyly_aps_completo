import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/sync_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class LoginOperadorScreen extends StatelessWidget {
  const LoginOperadorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final turno = auth.turno;
    final supervisor = auth.supervisor;

    if (supervisor == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushReplacementNamed('/login-supervisor');
      });
      return const SizedBox.shrink();
    }

    final hoje = DateFormat('dd/MM/yyyy').format(DateTime.now());

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 18),
          onPressed: () {
            context.read<AuthProvider>().resetarSupervisor();
            Navigator.of(context).pushReplacementNamed('/login-supervisor');
          },
        ),
        title: const Text('Identificação'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShiftBadge('${turno?.descricao ?? 'TURNO'} · $hoje'),
              const SizedBox(height: 20),
              const Text('Etapa 2 de 2', style: TextStyle(fontSize: 14, color: AppColors.inkSoft, fontWeight: FontWeight.w600, letterSpacing: 0.1)),
              const SizedBox(height: 8),
              const Text('Bipe seu crachá', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5, color: AppColors.ink)),
              const SizedBox(height: 6),
              Text('Supervisor: ${supervisor.nome}', style: const TextStyle(fontSize: 15, color: AppColors.inkSoft)),
              const SizedBox(height: 24),
              ScanField(
                label: 'Crachá do Operador',
                hint: 'A leitura é automática\nao apontar o scanner',
                buttonLabel: 'Digitar crachá',
                onScanned: (cracha) async {
                  final auth = context.read<AuthProvider>();
                  final ok = await auth.autenticarOperador(cracha);
                  if (ok && context.mounted) {
                    // Configura contexto de sync com os dados da sessão recém-criada
                    context.read<SyncProvider>().setSessaoAtual(
                          idSessao: auth.sessaoId!,
                          supervisorCodigo: auth.supervisor!.codigoBarras,
                          operadorCracha: auth.operador!.cracha,
                          sessaoInicio: auth.sessao!.inicio,
                        );
                    Navigator.of(context).pushReplacementNamed('/menu');
                  }
                },
              ),
              if (auth.erroOperador.isNotEmpty) ...[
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
                      Expanded(child: Text(auth.erroOperador, style: const TextStyle(color: AppColors.danger, fontSize: 15, fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    context.read<AuthProvider>().resetarSupervisor();
                    Navigator.of(context).pushReplacementNamed('/login-supervisor');
                  },
                  child: const Text('Trocar Supervisor'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
