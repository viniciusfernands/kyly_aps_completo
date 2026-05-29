import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/sync_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/widgets.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800));
    _progress = CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut);
    _ctrl.forward();
    _ctrl.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        Navigator.of(context).pushReplacementNamed('/login-supervisor');
      }
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.ink,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Spacer(),
              const KylyLogo(height: 72),
              const SizedBox(height: 32),
              const Text(
                'Picking',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'EXPEDIÇÃO · COLETOR',
                style: TextStyle(
                  color: Colors.white.withAlpha(130),
                  fontSize: 11,
                  letterSpacing: 0.2,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _progress,
                builder: (_, __) {
                  final sync = context.watch<SyncProvider>();
                  final Color dotColor;
                  final String label;
                  switch (sync.conexao) {
                    case ConexaoStatus.online:
                      dotColor = AppColors.success;
                      label = 'CONECTADO · WMS';
                    case ConexaoStatus.offline:
                      dotColor = AppColors.warning;
                      label = 'SEM CONEXÃO · MODO OFFLINE';
                    case ConexaoStatus.verificando:
                      dotColor = AppColors.inkSoft;
                      label = 'VERIFICANDO CONEXÃO…';
                  }
                  return Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: _progress.value,
                          backgroundColor: Colors.white.withAlpha(25),
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.kylyYellow),
                          minHeight: 3,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: TextStyle(
                              color: dotColor.withAlpha(220),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.1,
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              Text(
                'v2.0.0 · build 260521',
                style: TextStyle(color: Colors.white.withAlpha(60), fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
