import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/picking_provider.dart';
import 'providers/sync_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/login_supervisor_screen.dart';
import 'screens/login_operador_screen.dart';
import 'screens/menu_screen.dart';
import 'screens/abrir_caixa_screen.dart';
import 'screens/coleta_screen.dart';
import 'screens/retomada_caixa_screen.dart';
import 'screens/caixas_pendentes_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const KylyPickingApp());
}

class KylyPickingApp extends StatelessWidget {
  const KylyPickingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => PickingProvider()),
        ChangeNotifierProvider(create: (_) => SyncProvider()),
      ],
      child: MaterialApp(
        title: 'Kyly Picking',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.theme,
        initialRoute: '/',
        routes: {
          '/': (_) => const SplashScreen(),
          '/login-supervisor': (_) => const LoginSupervisorScreen(),
          '/login-operador': (_) => const LoginOperadorScreen(),
          '/menu': (_) => const MenuScreen(),
          '/abrir-caixa': (_) => const AbrirCaixaScreen(),
          '/caixas-pendentes': (_) => const CaixasPendentesScreen(),
          '/retomada-caixa': (_) => const RetomadaCaixaScreen(),
          '/coleta': (_) => const ColetaScreen(),
        },
      ),
    );
  }
}
