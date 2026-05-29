import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../database/database_helper.dart';
import 'sync_provider.dart';

class AuthProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();

  // Referência ao SyncProvider — injetada pelo MenuScreen após o login.
  SyncProvider? _syncProvider;

  /// Liga este provider ao SyncProvider para limpar o estado de sync no logout.
  void linkSyncProvider(SyncProvider sync) {
    _syncProvider = sync;
  }

  Supervisor? _supervisor;
  Turno? _turno;
  Operador? _operador;
  Sessao? _sessao;
  int? _sessaoId;

  Supervisor? get supervisor => _supervisor;
  Turno? get turno => _turno;
  Operador? get operador => _operador;
  Sessao? get sessao => _sessao;
  int? get sessaoId => _sessaoId;

  bool get supervisorAutenticado => _supervisor != null;
  bool get operadorAutenticado => _operador != null && _sessaoId != null;

  String _erroSupervisor = '';
  String _erroOperador = '';
  String get erroSupervisor => _erroSupervisor;
  String get erroOperador => _erroOperador;

  Future<bool> autenticarSupervisor(String codigo) async {
    _erroSupervisor = '';
    final sup = await _db.getSupervisorByCodigo(codigo.trim().toUpperCase());
    if (sup == null) {
      _erroSupervisor = 'Código de supervisor inválido ou inativo.';
      notifyListeners();
      return false;
    }
    _supervisor = sup;
    _turno = await _db.getTurnoById(sup.idTurno);
    notifyListeners();
    return true;
  }

  Future<bool> autenticarOperador(String cracha) async {
    _erroOperador = '';
    if (_supervisor == null) {
      _erroOperador = 'Autentique o supervisor primeiro.';
      notifyListeners();
      return false;
    }
    final op = await _db.getOperadorByCracha(cracha.trim().toUpperCase());
    if (op == null) {
      _erroOperador = 'Crachá inválido ou operador inativo.';
      notifyListeners();
      return false;
    }
    _operador = op;
    final agora = DateTime.now().toIso8601String();
    final sessao = Sessao(
      idSupervisor: _supervisor!.id!,
      idOperador: op.id!,
      inicio: agora,
    );
    _sessaoId = await _db.criarSessao(sessao);
    _sessao = sessao;
    notifyListeners();
    return true;
  }

  Future<void> encerrarSessao() async {
    if (_sessaoId != null) {
      await _db.encerrarSessao(_sessaoId!, DateTime.now().toIso8601String());
    }
    // Limpa o estado de sincronização para que a próxima sessão comece do zero.
    _syncProvider?.limparSessao();
    _supervisor = null;
    _turno = null;
    _operador = null;
    _sessao = null;
    _sessaoId = null;
    _erroSupervisor = '';
    _erroOperador = '';
    notifyListeners();
  }

  void voltarParaSupervisor() {
    _operador = null;
    _sessao = null;
    _sessaoId = null;
    notifyListeners();
  }

  void resetarSupervisor() {
    _supervisor = null;
    _turno = null;
    _operador = null;
    _sessao = null;
    _sessaoId = null;
    notifyListeners();
  }
}
