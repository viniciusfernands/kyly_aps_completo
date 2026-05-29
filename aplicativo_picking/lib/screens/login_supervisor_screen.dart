import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class LoginSupervisorScreen extends StatelessWidget {
  const LoginSupervisorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        leading: const Padding(
          padding: EdgeInsets.only(left: 14),
          child: Center(child: KylyLogo(height: 26)),
        ),
        leadingWidth: 80,
        title: const Text('Identificação'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Etapa 1 de 2', style: TextStyle(fontSize: 14, color: AppColors.inkSoft, fontWeight: FontWeight.w600, letterSpacing: 0.1)),
              const SizedBox(height: 8),
              const Text('Bipe o código\ndo supervisor', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, letterSpacing: -0.5, height: 1.1, color: AppColors.ink)),
              const SizedBox(height: 24),
              ScanField(
                label: 'Código do Supervisor',
                hint: 'Aponte o leitor para o crachá\ndo supervisor do turno',
                buttonLabel: 'Digitar código',
                onScanned: (codigo) async {
                  final ok = await context.read<AuthProvider>().autenticarSupervisor(codigo);
                  if (ok && context.mounted) {
                    Navigator.of(context).pushReplacementNamed('/login-operador');
                  }
                },
              ),
              if (auth.erroSupervisor.isNotEmpty) ...[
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
                      Expanded(child: Text(auth.erroSupervisor, style: const TextStyle(color: AppColors.danger, fontSize: 15, fontWeight: FontWeight.w600))),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFFFE58A)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('💡', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Cada turno tem um código diferente — 1º, 2º ou 3º turno.',
                        style: TextStyle(fontSize: 14, color: Color(0xFF7C5C00), height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
