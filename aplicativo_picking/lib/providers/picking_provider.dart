import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../models/models.dart';
import '../database/database_helper.dart';
import '../services/beep_service.dart';
import 'sync_provider.dart';

enum PickingState { idle, emColeta, feedbackOk, feedbackErro, feedbackDuplicado, finalizada, parcial, multiSalva, registrandoDivergencia }

class PickingProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();

  // Referência ao SyncProvider injetada após o login do operador
  SyncProvider? _syncProvider;

  /// Liga este provider ao SyncProvider para notificar novos pendentes
  /// automaticamente após cada bipagem ou divergência gravada.
  void linkSyncProvider(SyncProvider sync) {
    _syncProvider = sync;
  }

  Caixa? _caixa;
  List<ItemCaixa> _itens = [];
  int _itemAtualIndex = 0;
  PickingState _state = PickingState.idle;
  String _erro = '';
  String _mensagemFeedback = '';

  /// Indica que a caixa aberta já estava em andamento (multiSalva ou emColeta
  /// com peças já coletadas). Usado pela AbrirCaixaScreen para decidir se
  /// navega para RetomadaCaixaScreen ou diretamente para ColetaScreen.
  bool _isRetomada = false;

  /// Verdadeiro quando a caixa foi aberta a partir do status multiSalva
  /// (salva explicitamente para continuar em outro andar). Usado pela
  /// RetomadaCaixaScreen para exibir o badge correto.
  bool _wasMultiSalva = false;

  /// Verdadeiro quando a caixa foi aberta a partir do status parcial
  /// (finalizada anteriormente com itens em falta). Usado pela
  /// RetomadaCaixaScreen para exibir o badge correto.
  bool _wasParcial = false;

  /// Último código de barras lido pelo scanner (qualquer resultado).
  /// Usado para preencher `codigo_lido` ao registrar uma divergência,
  /// permitindo rastrear qual peça gerou a ocorrência.
  String? _ultimoCodigoLido;

  Caixa? get caixa => _caixa;
  List<ItemCaixa> get itens => _itens;
  ItemCaixa? get itemAtual =>
      _itens.isNotEmpty && _itemAtualIndex < _itens.length ? _itens[_itemAtualIndex] : null;
  PickingState get state => _state;
  String get erro => _erro;
  String get mensagemFeedback => _mensagemFeedback;
  bool get isRetomada => _isRetomada;
  bool get wasMultiSalva => _wasMultiSalva;
  bool get wasParcial => _wasParcial;

  int get totalItens => _itens.length;
  int get itensConcluidos => _itens.where((i) => i.status != StatusItem.pendente).length;
  int get totalPecasPlanejadas => _itens.fold(0, (s, i) => s + i.qtdPlanejada);
  int get totalPecasColetadas => _itens.fold(0, (s, i) => s + i.qtdColetada);
  double get progressoGeral => totalPecasPlanejadas > 0 ? totalPecasColetadas / totalPecasPlanejadas : 0;

  Future<bool> abrirCaixa(String papeleta) async {
    _erro = '';
    final cx = await _db.getCaixaByPapeleta(papeleta.trim().toUpperCase());
    if (cx == null) {
      _erro = 'Papeleta não encontrada: $papeleta';
      notifyListeners();
      return false;
    }
    if (cx.status == StatusCaixa.finalizada) {
      _erro = 'Esta caixa já foi finalizada.';
      notifyListeners();
      return false;
    }
    _caixa = cx;
    _itens = await _db.getItensDaCaixa(cx.id!);
    const _prioridade = {StatusItem.pendente: 0, StatusItem.emFalta: 1, StatusItem.completo: 2};
    _itens.sort((a, b) => (_prioridade[a.status] ?? 0).compareTo(_prioridade[b.status] ?? 0));
    _itemAtualIndex = _itens.indexWhere((i) => i.status == StatusItem.pendente);
    if (_itemAtualIndex < 0) _itemAtualIndex = _itens.indexWhere((i) => i.status == StatusItem.emFalta);
    if (_itemAtualIndex < 0) _itemAtualIndex = 0;

    // Detecta retomada: a caixa já foi tocada por alguma sessão anterior.
    // Status emColeta aqui significa que outra sessão já chamou abrirCaixa()
    // antes (este método é quem muda aguardando → emColeta), portanto qualquer
    // status diferente de aguardando indica retomada.
    _wasMultiSalva = cx.status == StatusCaixa.multiSalva;
    _wasParcial = cx.status == StatusCaixa.parcial;
    _isRetomada = _wasMultiSalva ||
        _wasParcial ||
        cx.status == StatusCaixa.emColeta;

    final agora = DateTime.now().toIso8601String();
    await _db.atualizarStatusCaixa(cx.id!, StatusCaixa.emColeta, dataInicio: cx.dataInicio ?? agora);
    _caixa!.status = StatusCaixa.emColeta;
    _caixa!.dataInicio = cx.dataInicio ?? agora;
    _state = PickingState.emColeta;
    notifyListeners();
    return true;
  }

  /// Fluxo de validação da bipagem conforme POP-EXP-009 item 3:
  /// "verificar se a peça atende aos requisitos (SKU, quantidade, peça única)".
  ///
  /// Etapas, na ordem:
  ///   1. Lookup do código único na tabela `peca` → identifica id_produto
  ///   2. Valida SKU: o id_produto da peça precisa ser o do item atual
  ///   3. Valida peça única: a peça não pode ter sido bipada em pedido nenhum
  ///   4. Valida quantidade: o item não pode já estar completo
  ///   5. Se passou em tudo → resultado `valida`
  Future<void> registrarBipagem(String codigoBarras, int idSessao) async {
    final item = itemAtual;
    if (item == null || _caixa == null) return;

    final produto = item.produto;
    if (produto == null) return;

    // Captura o último código lido para uso eventual em divergências
    _ultimoCodigoLido = codigoBarras;

    // 1) Lookup do código único → produto (SKU) ao qual a peça pertence
    final produtoDaPeca = await _db.getProdutoPorCodigoBarras(codigoBarras);

    // 2) Validação de SKU (item 3.3)
    //    Falha se: o código não existe na tabela `peca`,
    //    ou a peça pertence a SKU diferente do item atual.
    if (produtoDaPeca == null || produtoDaPeca.id != produto.id) {
      await _db.registrarColeta(Coleta(
        idItemCaixa: item.id!,
        idSessao: idSessao,
        idProduto: produto.id!,
        codigoBarrasPeca: codigoBarras,
        dataHora: DateTime.now().toIso8601String(),
        resultado: ResultadoColeta.skuInvalida,
      ));
      _syncProvider?.notificarNovoPendente();
      _mensagemFeedback = 'SKU não pertence à caixa.';
      _state = PickingState.feedbackErro;
      HapticFeedback.heavyImpact();
      BeepService.play(BeepType.erro);
      notifyListeners();
      return;
    }

    // 3) Validação de peça única (item 3.4) — checagem global, qualquer pedido
    final jaBipada = await _db.jaFoiBipada(codigoBarras);

    // 4) Validação de quantidade — item já completo (saldo do item esgotado)
    if (jaBipada || item.estaCompleto) {
      await _db.registrarColeta(Coleta(
        idItemCaixa: item.id!,
        idSessao: idSessao,
        idProduto: produto.id!,
        codigoBarrasPeca: codigoBarras,
        dataHora: DateTime.now().toIso8601String(),
        resultado: ResultadoColeta.duplicada,
      ));
      _syncProvider?.notificarNovoPendente();
      _mensagemFeedback = 'Peça sem saldo.';
      _state = PickingState.feedbackDuplicado;
      HapticFeedback.heavyImpact();
      BeepService.play(BeepType.duplicado);
      notifyListeners();
      return;
    }

    // 5) Coleta válida — registra e atualiza contadores
    item.qtdColetada++;
    if (item.estaCompleto) {
      item.status = StatusItem.completo;
    } else if (item.status == StatusItem.emFalta) {
      // Cenário de retomada de caixa parcial: o item havia sido marcado em
      // falta por desabastecimento, mas agora o operador conseguiu bipar.
      // Volta o item para pendente — sai do estado de falta.
      item.status = StatusItem.pendente;
    }

    await _db.registrarColeta(Coleta(
      idItemCaixa: item.id!,
      idSessao: idSessao,
      idProduto: produto.id!,
      codigoBarrasPeca: codigoBarras,
      dataHora: DateTime.now().toIso8601String(),
      resultado: ResultadoColeta.valida,
    ));
    await _db.atualizarItemCaixa(item.id!, item.qtdColetada, item.status);
    _syncProvider?.notificarNovoPendente();

    HapticFeedback.lightImpact();

    if (item.estaCompleto) {
      // 3.2 — SKU completa: 2 bipes + overlay verde de item completo
      BeepService.play(BeepType.okCompleto);
      _mensagemFeedback = 'Item completo · ${item.qtdColetada}/${item.qtdPlanejada} peças';
      _state = PickingState.feedbackOk;
      notifyListeners();
    } else {
      // 3.1 — Peça válida, qtd não atingida: 1 bipe + overlay verde de peça válida
      BeepService.play(BeepType.ok);
      _mensagemFeedback = '${item.qtdColetada} de ${item.qtdPlanejada} coletadas';
      _state = PickingState.feedbackOk;
      notifyListeners();
    }
  }

  void continuarAposItemCompleto() {
    final item = itemAtual;
    if (item != null && item.estaCompleto) {
      _avancarParaProximoItem();
    } else {
      _state = PickingState.emColeta;
      notifyListeners();
    }
  }

  void continuarAposFeedback() {
    final item = itemAtual;
    if (item != null && item.estaCompleto) {
      // Item acabou de ser concluído — avança para o próximo endereço
      _avancarParaProximoItem();
    } else {
      _state = PickingState.emColeta;
      notifyListeners();
    }
  }

  void iniciarRegistroDivergencia() {
    _state = PickingState.registrandoDivergencia;
    notifyListeners();
  }

  void cancelarRegistroDivergencia() {
    _state = PickingState.emColeta;
    notifyListeners();
  }

  Future<void> confirmarPecaComDefeito(MotivoDivergencia motivo, int idSessao) async {
    final item = itemAtual;
    await _db.registrarDivergencia(Divergencia(
      idSessao: idSessao,
      idProduto: item?.produto?.id,
      // Preenche com o último código lido, se disponível, para rastreabilidade.
      codigoLido: _ultimoCodigoLido,
      motivo: motivo,
      dtRegistro: DateTime.now().toIso8601String(),
    ));
    _syncProvider?.notificarNovoPendente();
    _state = PickingState.emColeta;
    notifyListeners();
  }

  Future<List<EstoqueAlternativo>> buscarEnderecosAlternativos() async {
    final item = itemAtual;
    if (item == null) return [];
    return _db.getEnderecosAlternativos(item.idProduto, item.idEndereco);
  }

  void redirecionarParaEndereco(EnderecoEstoque novoEndereco) {
    final item = itemAtual;
    if (item == null) return;
    item.endereco = novoEndereco;
    // Persiste o novo endereço no SQLite para que o redirecionamento
    // sobreviva a um possível reinício do app durante a coleta.
    if (item.id != null && novoEndereco.id != null) {
      _db.atualizarEnderecoItem(item.id!, novoEndereco.id!);
    }
    _state = PickingState.emColeta;
    notifyListeners();
  }

  void _avancarParaProximoItem() {
    var proximo = _itens.indexWhere((i) => i.status == StatusItem.pendente);
    // Cenário de retomada parcial: se não há mais itens pendentes mas existem
    // itens em falta, oferece o próximo em falta ao operador para nova
    // tentativa de coleta. Em coleta nova (não-retomada), pular esta etapa
    // para que a caixa finalize como parcial de forma previsível.
    if (proximo < 0 && _isRetomada) {
      proximo = _itens.indexWhere((i) => i.status == StatusItem.emFalta);
    }
    if (proximo < 0) {
      _verificarFinalizacao();
    } else {
      _itemAtualIndex = proximo;
      _state = PickingState.emColeta;
      notifyListeners();
    }
  }

  void _verificarFinalizacao() {
    final temFalta = _itens.any((i) => i.status == StatusItem.emFalta);
    if (temFalta) {
      _finalizarComoParcial();
    } else {
      _finalizarCompleta();
    }
  }

  Future<void> _finalizarCompleta() async {
    final agora = DateTime.now().toIso8601String();
    await _db.atualizarStatusCaixa(_caixa!.id!, StatusCaixa.finalizada, dataFim: agora);
    _caixa!.status = StatusCaixa.finalizada;
    _state = PickingState.finalizada;
    HapticFeedback.mediumImpact();
    BeepService.play(BeepType.finalizado);
    notifyListeners();
  }

  Future<void> _finalizarComoParcial() async {
    final agora = DateTime.now().toIso8601String();
    await _db.atualizarStatusCaixa(_caixa!.id!, StatusCaixa.parcial, dataFim: agora);
    _caixa!.status = StatusCaixa.parcial;
    _state = PickingState.parcial;
    HapticFeedback.mediumImpact();
    BeepService.play(BeepType.parcial);
    notifyListeners();
  }

  Future<void> marcarItemEmFalta() async {
    final item = itemAtual;
    if (item == null) return;
    item.status = StatusItem.emFalta;
    await _db.atualizarItemCaixa(item.id!, item.qtdColetada, StatusItem.emFalta);
    _avancarParaProximoItem();
  }

  Future<void> salvarComoMulti() async {
    await _db.atualizarStatusCaixa(_caixa!.id!, StatusCaixa.multiSalva);
    _caixa!.status = StatusCaixa.multiSalva;
    _state = PickingState.multiSalva;
    HapticFeedback.lightImpact();
    BeepService.play(BeepType.multi);
    notifyListeners();
  }

  void resetar() {
    _caixa = null;
    _itens = [];
    _itemAtualIndex = 0;
    _state = PickingState.idle;
    _erro = '';
    _mensagemFeedback = '';
    _ultimoCodigoLido = null;
    notifyListeners();
  }

}
