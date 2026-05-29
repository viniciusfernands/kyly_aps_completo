// ─── Enums ───────────────────────────────────────────────────────────────────

enum StatusCaixa { aguardando, emColeta, finalizada, parcial, multiSalva }

enum StatusItem { pendente, completo, emFalta }

enum ResultadoColeta { valida, skuInvalida, duplicada }

enum MotivoDivergencia { pecaSuja, pecaAmassada, pecaDescasada, pecaSemLeitura, tagErrada }

extension MotivoDivergenciaLabel on MotivoDivergencia {
  String get label {
    switch (this) {
      case MotivoDivergencia.pecaSuja: return 'Peça suja';
      case MotivoDivergencia.pecaAmassada: return 'Peça amassada';
      case MotivoDivergencia.pecaDescasada: return 'Peça descasada';
      case MotivoDivergencia.pecaSemLeitura: return 'Peça sem leitura';
      case MotivoDivergencia.tagErrada: return 'Tag errada';
    }
  }
}

// ─── Turno ───────────────────────────────────────────────────────────────────

class Turno {
  final int? id;
  final String descricao;
  final String horaInicio;
  final String horaFim;
  final bool ativo;

  const Turno({
    this.id,
    required this.descricao,
    required this.horaInicio,
    required this.horaFim,
    this.ativo = true,
  });

  Map<String, dynamic> toMap() => {
        'id_turno': id,
        'descricao': descricao,
        'hora_inicio': horaInicio,
        'hora_fim': horaFim,
        'ativo': ativo ? 1 : 0,
      };

  factory Turno.fromMap(Map<String, dynamic> m) => Turno(
        id: m['id_turno'] as int?,
        descricao: m['descricao'] as String,
        horaInicio: m['hora_inicio'] as String,
        horaFim: m['hora_fim'] as String,
        ativo: (m['ativo'] as int) == 1,
      );
}

// ─── Supervisor ──────────────────────────────────────────────────────────────

class Supervisor {
  final int? id;
  final int idTurno;
  final String codigoBarras;
  final String nome;
  final bool ativo;

  const Supervisor({
    this.id,
    required this.idTurno,
    required this.codigoBarras,
    required this.nome,
    this.ativo = true,
  });

  Map<String, dynamic> toMap() => {
        'id_supervisor': id,
        'id_turno': idTurno,
        'codigo_barras': codigoBarras,
        'nome': nome,
        'ativo': ativo ? 1 : 0,
      };

  factory Supervisor.fromMap(Map<String, dynamic> m) => Supervisor(
        id: m['id_supervisor'] as int?,
        idTurno: m['id_turno'] as int,
        codigoBarras: m['codigo_barras'] as String,
        nome: m['nome'] as String,
        ativo: (m['ativo'] as int) == 1,
      );
}

// ─── Operador ────────────────────────────────────────────────────────────────

class Operador {
  final int? id;
  final String cracha;
  final String nome;
  final bool ativo;

  const Operador({
    this.id,
    required this.cracha,
    required this.nome,
    this.ativo = true,
  });

  Map<String, dynamic> toMap() => {
        'id_operador': id,
        'cracha': cracha,
        'nome': nome,
        'ativo': ativo ? 1 : 0,
      };

  factory Operador.fromMap(Map<String, dynamic> m) => Operador(
        id: m['id_operador'] as int?,
        cracha: m['cracha'] as String,
        nome: m['nome'] as String,
        ativo: (m['ativo'] as int) == 1,
      );
}

// ─── Sessao ──────────────────────────────────────────────────────────────────

class Sessao {
  final int? id;
  final int idSupervisor;
  final int idOperador;
  final String inicio;
  String? fim;

  Sessao({
    this.id,
    required this.idSupervisor,
    required this.idOperador,
    required this.inicio,
    this.fim,
  });

  Map<String, dynamic> toMap() => {
        'id_sessao': id,
        'id_supervisor': idSupervisor,
        'id_operador': idOperador,
        'inicio': inicio,
        'fim': fim,
      };

  factory Sessao.fromMap(Map<String, dynamic> m) => Sessao(
        id: m['id_sessao'] as int?,
        idSupervisor: m['id_supervisor'] as int,
        idOperador: m['id_operador'] as int,
        inicio: m['inicio'] as String,
        fim: m['fim'] as String?,
      );
}

// ─── Produto ─────────────────────────────────────────────────────────────────

class Produto {
  final int? id;
  final String referencia;
  final String cor;
  final String tamanho;
  final String descricao;

  const Produto({
    this.id,
    required this.referencia,
    required this.cor,
    required this.tamanho,
    required this.descricao,
  });

  String get skuCompleto => '$referencia-$cor-$tamanho';

  Map<String, dynamic> toMap() => {
        'id_produto': id,
        'referencia': referencia,
        'cor': cor,
        'tamanho': tamanho,
        'descricao': descricao,
      };

  factory Produto.fromMap(Map<String, dynamic> m) => Produto(
        id: m['id_produto'] as int?,
        referencia: m['referencia'] as String,
        cor: m['cor'] as String,
        tamanho: m['tamanho'] as String,
        descricao: m['descricao'] as String,
      );
}

// ─── Peca ────────────────────────────────────────────────────────────────────

/// Representa uma peça física individual no armazém.
///
/// Diferente de [Produto] (que é o cadastro do SKU — ref+cor+tamanho),
/// cada [Peca] é uma instância física com seu próprio código de barras único.
/// Um mesmo produto pode ter N peças físicas — cada uma com codigo_barras
/// diferente. A validação no coletor faz lookup deste código para identificar
/// a qual SKU a peça pertence (ver UC03 e UC10).
class Peca {
  final int? id;
  final int idProduto;
  final String codigoBarras;

  const Peca({
    this.id,
    required this.idProduto,
    required this.codigoBarras,
  });

  Map<String, dynamic> toMap() => {
        'id_peca': id,
        'id_produto': idProduto,
        'codigo_barras': codigoBarras,
      };

  factory Peca.fromMap(Map<String, dynamic> m) => Peca(
        id: m['id_peca'] as int?,
        idProduto: m['id_produto'] as int,
        codigoBarras: m['codigo_barras'] as String,
      );
}

// ─── EnderecoEstoque ─────────────────────────────────────────────────────────

class EnderecoEstoque {
  final int? id;
  final String codigo;
  final String corredor;
  final String secao;
  final String posicaoNivel;

  const EnderecoEstoque({
    this.id,
    required this.codigo,
    required this.corredor,
    required this.secao,
    required this.posicaoNivel,
  });

  Map<String, dynamic> toMap() => {
        'id_endereco': id,
        'codigo': codigo,
        'corredor': corredor,
        'secao': secao,
        'posicao_nivel': posicaoNivel,
      };

  factory EnderecoEstoque.fromMap(Map<String, dynamic> m) => EnderecoEstoque(
        id: m['id_endereco'] as int?,
        codigo: m['codigo'] as String,
        corredor: m['corredor'] as String,
        secao: m['secao'] as String,
        posicaoNivel: m['posicao_nivel'] as String,
      );
}

// ─── Pedido ──────────────────────────────────────────────────────────────────

class Pedido {
  final int? id;
  final String numero;
  final String cliente;
  final String dataCriacao;
  final String status;

  const Pedido({
    this.id,
    required this.numero,
    required this.cliente,
    required this.dataCriacao,
    this.status = 'ABERTO',
  });

  Map<String, dynamic> toMap() => {
        'id_pedido': id,
        'numero': numero,
        'cliente': cliente,
        'data_criacao': dataCriacao,
        'status': status,
      };

  factory Pedido.fromMap(Map<String, dynamic> m) => Pedido(
        id: m['id_pedido'] as int?,
        numero: m['numero'] as String,
        cliente: m['cliente'] as String,
        dataCriacao: m['data_criacao'] as String,
        status: m['status'] as String,
      );
}

// ─── Caixa ───────────────────────────────────────────────────────────────────

class Caixa {
  final int? id;
  final int idPedido;
  final String numeroPapeleta;
  final String tipo;
  StatusCaixa status;
  String? dataInicio;
  String? dataFim;

  Caixa({
    this.id,
    required this.idPedido,
    required this.numeroPapeleta,
    this.tipo = 'NORMAL',
    this.status = StatusCaixa.aguardando,
    this.dataInicio,
    this.dataFim,
  });

  Map<String, dynamic> toMap() => {
        'id_caixa': id,
        'id_pedido': idPedido,
        'numero_papeleta': numeroPapeleta,
        'tipo': tipo,
        'status': status.name,
        'data_inicio': dataInicio,
        'data_fim': dataFim,
      };

  factory Caixa.fromMap(Map<String, dynamic> m) {
    final statusStr = m['status'] as String;
    final status = StatusCaixa.values.firstWhere(
      (e) => e.name == statusStr,
      orElse: () => StatusCaixa.aguardando,
    );
    return Caixa(
      id: m['id_caixa'] as int?,
      idPedido: m['id_pedido'] as int,
      numeroPapeleta: m['numero_papeleta'] as String,
      tipo: m['tipo'] as String? ?? 'NORMAL',
      status: status,
      dataInicio: m['data_inicio'] as String?,
      dataFim: m['data_fim'] as String?,
    );
  }
}

// ─── ItemCaixa ───────────────────────────────────────────────────────────────

class ItemCaixa {
  final int? id;
  final int idCaixa;
  final int idProduto;
  final int idEndereco;
  final int qtdPlanejada;
  int qtdColetada;
  StatusItem status;
  Produto? produto;
  EnderecoEstoque? endereco;

  ItemCaixa({
    this.id,
    required this.idCaixa,
    required this.idProduto,
    required this.idEndereco,
    required this.qtdPlanejada,
    this.qtdColetada = 0,
    this.status = StatusItem.pendente,
    this.produto,
    this.endereco,
  });

  bool get estaCompleto => qtdColetada >= qtdPlanejada;
  double get progresso => qtdPlanejada > 0 ? qtdColetada / qtdPlanejada : 0;

  Map<String, dynamic> toMap() => {
        'id_item_caixa': id,
        'id_caixa': idCaixa,
        'id_produto': idProduto,
        'id_endereco': idEndereco,
        'qtd_planejada': qtdPlanejada,
        'qtd_coletada': qtdColetada,
        'status': status.name,
      };

  factory ItemCaixa.fromMap(Map<String, dynamic> m) {
    final statusStr = m['status'] as String? ?? 'pendente';
    final status = StatusItem.values.firstWhere(
      (e) => e.name == statusStr,
      orElse: () => StatusItem.pendente,
    );
    return ItemCaixa(
      id: m['id_item_caixa'] as int?,
      idCaixa: m['id_caixa'] as int,
      idProduto: m['id_produto'] as int,
      idEndereco: m['id_endereco'] as int,
      qtdPlanejada: m['qtd_planejada'] as int,
      qtdColetada: m['qtd_coletada'] as int? ?? 0,
      status: status,
    );
  }
}

// ─── EstoqueAlternativo ──────────────────────────────────────────────────────

class EstoqueAlternativo {
  final EnderecoEstoque endereco;
  final int quantidade;

  const EstoqueAlternativo({required this.endereco, required this.quantidade});
}

// ─── Divergencia ─────────────────────────────────────────────────────────────

class Divergencia {
  final int? id;
  final int idSessao;
  final int? idProduto;
  final String? codigoLido;
  final MotivoDivergencia motivo;
  final String dtRegistro;

  const Divergencia({
    this.id,
    required this.idSessao,
    this.idProduto,
    this.codigoLido,
    required this.motivo,
    required this.dtRegistro,
  });

  Map<String, dynamic> toMap() => {
        'id_divergencia': id,
        'id_sessao': idSessao,
        'id_produto': idProduto,
        'codigo_lido': codigoLido,
        'motivo': motivo.name,
        'dt_registro': dtRegistro,
        // 'sincronizado' é gerenciado pelo DB separadamente
      };

  factory Divergencia.fromMap(Map<String, dynamic> m) {
    final motivoStr = m['motivo'] as String;
    final motivo = MotivoDivergencia.values.firstWhere(
      (e) => e.name == motivoStr,
      orElse: () => MotivoDivergencia.pecaSuja,
    );
    return Divergencia(
      id: m['id_divergencia'] as int?,
      idSessao: m['id_sessao'] as int,
      idProduto: m['id_produto'] as int?,
      codigoLido: m['codigo_lido'] as String?,
      motivo: motivo,
      dtRegistro: m['dt_registro'] as String,
    );
  }
}

// ─── CaixaResumo ─────────────────────────────────────────────────────────────

/// Snapshot de uma caixa em andamento com stats de progresso pré-calculados.
/// Usado pela tela de caixas pendentes para exibir a lista sem carregar
/// todos os itens individualmente na UI.
class CaixaResumo {
  final Caixa caixa;
  final int totalPecas;
  final int pecasColetadas;
  final int itensPendentes;
  final int itensEmFalta;

  const CaixaResumo({
    required this.caixa,
    required this.totalPecas,
    required this.pecasColetadas,
    required this.itensPendentes,
    required this.itensEmFalta,
  });

  double get progresso => totalPecas > 0 ? pecasColetadas / totalPecas : 0;
  bool get isMulti => caixa.status == StatusCaixa.multiSalva;
  bool get isParcial => caixa.status == StatusCaixa.parcial;
}

// ─── Coleta ──────────────────────────────────────────────────────────────────

class Coleta {
  final int? id;
  final int idItemCaixa;
  final int idSessao;
  final int idProduto;
  final String codigoBarrasPeca;
  final String dataHora;
  final ResultadoColeta resultado;

  const Coleta({
    this.id,
    required this.idItemCaixa,
    required this.idSessao,
    required this.idProduto,
    required this.codigoBarrasPeca,
    required this.dataHora,
    required this.resultado,
  });

  Map<String, dynamic> toMap() => {
        'id_coleta': id,
        'id_item_caixa': idItemCaixa,
        'id_sessao': idSessao,
        'id_produto': idProduto,
        'codigo_barras_peca': codigoBarrasPeca,
        'data_hora': dataHora,
        'resultado': resultado.name,
      };

  factory Coleta.fromMap(Map<String, dynamic> m) {
    final resStr = m['resultado'] as String;
    final resultado = ResultadoColeta.values.firstWhere(
      (e) => e.name == resStr,
      orElse: () => ResultadoColeta.valida,
    );
    return Coleta(
      id: m['id_coleta'] as int?,
      idItemCaixa: m['id_item_caixa'] as int,
      idSessao: m['id_sessao'] as int,
      idProduto: m['id_produto'] as int,
      codigoBarrasPeca: m['codigo_barras_peca'] as String,
      dataHora: m['data_hora'] as String,
      resultado: resultado,
    );
  }
}
