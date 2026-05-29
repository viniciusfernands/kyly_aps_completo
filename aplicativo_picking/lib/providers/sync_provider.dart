import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../database/database_helper.dart';
import '../services/sync_service.dart';

enum ConexaoStatus { verificando, online, offline }

class SyncProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  final SyncService _service = SyncService();

  // ── Estado ──────────────────────────────────────────────────────────────
  ConexaoStatus _conexao = ConexaoStatus.verificando;
  bool _sincronizando = false;
  int _pendentes = 0;
  String _ultimaMensagem = '';
  List<String> _errosServidor = [];

  ConexaoStatus get conexao => _conexao;
  bool get sincronizando => _sincronizando;
  int get pendentes => _pendentes;
  String get ultimaMensagem => _ultimaMensagem;
  List<String> get errosServidor => _errosServidor;
  bool get isOnline => _conexao == ConexaoStatus.online;
  bool get temPendentes => _pendentes > 0;

  // ── Contexto da sessão atual ─────────────────────────────────────────────
  int? _idSessao;
  String? _supervisorCodigo;
  String? _operadorCracha;
  String? _sessaoInicio;
  String? _papeleta;

  StreamSubscription<List<ConnectivityResult>>? _conectividadeSub;

  SyncProvider() {
    _iniciarMonitoramento();
  }

  // ── Configuração de sessão ───────────────────────────────────────────────

  /// Chamado após login do operador bem-sucedido.
  void setSessaoAtual({
    required int idSessao,
    required String supervisorCodigo,
    required String operadorCracha,
    required String sessaoInicio,
  }) {
    _idSessao = idSessao;
    _supervisorCodigo = supervisorCodigo;
    _operadorCracha = operadorCracha;
    _sessaoInicio = sessaoInicio;
    _atualizarContadorPendentes();
  }

  /// Chamado quando o operador abre uma caixa.
  void setCaixaAtual(String papeleta) {
    _papeleta = papeleta;
    _atualizarContadorPendentes();
  }

  /// Chamado no logout.
  void limparSessao() {
    _idSessao = null;
    _supervisorCodigo = null;
    _operadorCracha = null;
    _sessaoInicio = null;
    _papeleta = null;
    _pendentes = 0;
    _ultimaMensagem = '';
    _errosServidor = [];
    notifyListeners();
  }

  // ── Monitoramento de conectividade ───────────────────────────────────────

  void _iniciarMonitoramento() {
    // Verifica estado inicial
    Connectivity()
        .checkConnectivity()
        .then(_onMudancaConectividade)
        .catchError((_) {
      _conexao = ConexaoStatus.offline;
      notifyListeners();
    });

    // Assina mudanças contínuas
    _conectividadeSub =
        Connectivity().onConnectivityChanged.listen(_onMudancaConectividade);
  }

  void _onMudancaConectividade(List<ConnectivityResult> results) {
    final conectado = results.any((r) => r != ConnectivityResult.none);
    final novoStatus =
        conectado ? ConexaoStatus.online : ConexaoStatus.offline;

    final mudou = _conexao != novoStatus;
    _conexao = novoStatus;

    if (mudou) {
      notifyListeners();
      // Reconectou e há pendentes → sincroniza automaticamente
      if (conectado && _temContextoCompleto()) {
        _sincronizarAutomaticamente();
      }
    }

    _atualizarContadorPendentes();
  }

  bool _temContextoCompleto() =>
      _idSessao != null &&
      _supervisorCodigo != null &&
      _operadorCracha != null &&
      _sessaoInicio != null &&
      _papeleta != null;

  // ── Contador de pendentes ────────────────────────────────────────────────

  Future<void> _atualizarContadorPendentes() async {
    if (_idSessao == null || _papeleta == null) return;
    final count = await _db.contarPendentesSincronizacao(_idSessao!, _papeleta!);
    if (_pendentes != count) {
      _pendentes = count;
      notifyListeners();
    }
  }

  /// Chamado pelo PickingProvider sempre que uma bipagem ou divergência é gravada.
  Future<void> notificarNovoPendente() async {
    await _atualizarContadorPendentes();
    // Se está online, tenta sincronizar imediatamente
    if (_conexao == ConexaoStatus.online && _temContextoCompleto()) {
      _sincronizarAutomaticamente();
    }
  }

  // ── Sincronização ────────────────────────────────────────────────────────

  /// Sincronização manual (botão na UI).
  Future<void> sincronizarAgora() async {
    if (!_temContextoCompleto()) {
      _ultimaMensagem = 'Sessão não iniciada.';
      notifyListeners();
      return;
    }
    if (_conexao != ConexaoStatus.online) {
      _ultimaMensagem = 'Sem conexão com a rede.';
      notifyListeners();
      return;
    }
    await _executarSync();
  }

  Future<void> _sincronizarAutomaticamente() async {
    if (_sincronizando || !_temContextoCompleto()) return;
    // Aguarda 1 segundo antes de tentar, para a rede estabilizar
    await Future.delayed(const Duration(seconds: 1));
    if (_conexao == ConexaoStatus.online) {
      await _executarSync();
    }
  }

  Future<void> _executarSync() async {
    if (_sincronizando) return;
    _sincronizando = true;
    notifyListeners();

    final result = await _service.sincronizar(
      papeleta: _papeleta!,
      idSessao: _idSessao!,
      supervisorCodigo: _supervisorCodigo!,
      operadorCracha: _operadorCracha!,
      sessaoInicio: _sessaoInicio!,
    );

    _ultimaMensagem = result.mensagem;
    _errosServidor = result.errosServidor;
    _sincronizando = false;

    await _atualizarContadorPendentes();
    notifyListeners();
  }

  @override
  void dispose() {
    _conectividadeSub?.cancel();
    super.dispose();
  }
}
