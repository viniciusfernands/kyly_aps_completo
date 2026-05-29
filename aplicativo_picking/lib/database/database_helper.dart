import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final path = join(await getDatabasesPath(), 'kyly_picking.db');
    return openDatabase(
      path,
      version: 6,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS divergencia (
          id_divergencia INTEGER PRIMARY KEY AUTOINCREMENT,
          id_sessao INTEGER NOT NULL,
          id_produto INTEGER,
          codigo_lido TEXT,
          motivo TEXT NOT NULL,
          dt_registro TEXT NOT NULL,
          FOREIGN KEY (id_sessao) REFERENCES sessao(id_sessao),
          FOREIGN KEY (id_produto) REFERENCES produto(id_produto)
        )
      ''');
    }
    if (oldVersion < 3) {
      // Adiciona coluna de controle de sincronização
      await db.execute(
          'ALTER TABLE coleta ADD COLUMN sincronizado INTEGER NOT NULL DEFAULT 0');
      await db.execute(
          'ALTER TABLE divergencia ADD COLUMN sincronizado INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 4) {
      // Tabela peca — cada instância física com código de barras único
      await db.execute('''
        CREATE TABLE IF NOT EXISTS peca (
          id_peca INTEGER PRIMARY KEY AUTOINCREMENT,
          id_produto INTEGER NOT NULL,
          codigo_barras TEXT NOT NULL UNIQUE,
          FOREIGN KEY (id_produto) REFERENCES produto(id_produto)
        )
      ''');
      // Repopula seed de peças se a tabela está vazia
      final count = Sqflite.firstIntValue(
          await db.rawQuery('SELECT COUNT(*) FROM peca')) ?? 0;
      if (count == 0) {
        await _seedPecas(db);
      }
    }
    if (oldVersion < 5) {
      // Popula estoques alternativos (mesma SKU em mais de um endereço) para
      // permitir testar o recurso "olhar localizações de estoque" da APS 4.2.
      // Estoques são inseridos apenas se ainda não existirem (idempotente).
      await _seedEstoquesAlternativos(db);
    }
    if (oldVersion < 6) {
      // Pre-popula CX06772499 como `parcial` e CX06772500 como `multiSalva`
      // para que as duas já apareçam em "Retomar Pedido" sem precisar de
      // setup manual. Aplica apenas se as caixas estiverem intactas no estado
      // seed original (aguardando) — não sobrescreve coletas em curso.
      await _migrarParaSeedComEstadosIniciais(db);
    }
  }

  /// Migration v6 idempotente: aplica os estados seed pré-populados de
  /// CX06772499 (parcial) e CX06772500 (multiSalva) apenas se elas ainda
  /// estiverem como `aguardando` (estado original do seed v1).
  Future<void> _migrarParaSeedComEstadosIniciais(Database db) async {
    final atualizacoes = <List<dynamic>>[
      // (papeleta, status_alvo, data_inicio, data_fim, itens_alvo_json)
      [
        'CX06772499',
        'parcial',
        '2026-05-20T09:00:00.000',
        '2026-05-20T09:35:00.000',
        [
          {'id_produto': 8,  'qtd_coletada': 3, 'status': 'completo'},
          {'id_produto': 10, 'qtd_coletada': 2, 'status': 'emFalta'},
        ],
      ],
      [
        'CX06772500',
        'multiSalva',
        '2026-05-20T10:15:00.000',
        null,
        [
          {'id_produto': 1, 'qtd_coletada': 5, 'status': 'completo'},
          {'id_produto': 6, 'qtd_coletada': 0, 'status': 'pendente'},
        ],
      ],
    ];

    for (final ent in atualizacoes) {
      final papeleta = ent[0] as String;
      final statusAlvo = ent[1] as String;
      final dataInicio = ent[2] as String?;
      final dataFim = ent[3] as String?;
      final itensAlvo = ent[4] as List<Map<String, dynamic>>;

      final rows = await db.query(
        'caixa',
        where: 'numero_papeleta = ? AND status = ?',
        whereArgs: [papeleta, 'aguardando'],
      );
      if (rows.isEmpty) continue; // caixa já foi tocada, não sobrescreve

      final idCaixa = rows.first['id_caixa'];
      await db.update(
        'caixa',
        {'status': statusAlvo, 'data_inicio': dataInicio, 'data_fim': dataFim},
        where: 'id_caixa = ?',
        whereArgs: [idCaixa],
      );
      for (final item in itensAlvo) {
        await db.update(
          'item_caixa',
          {'qtd_coletada': item['qtd_coletada'], 'status': item['status']},
          where: 'id_caixa = ? AND id_produto = ?',
          whereArgs: [idCaixa, item['id_produto']],
        );
      }
    }
  }

  /// Garante que cada produto chave tenha estoque em mais de um endereço,
  /// habilitando o fluxo "Ver outros endereços" ao marcar item em falta.
  /// Idempotente: só insere quando a combinação (produto, endereço) está ausente.
  Future<void> _seedEstoquesAlternativos(Database db) async {
    final alternativos = [
      // (id_produto, id_endereco, quantidade)
      {'id_produto': 1, 'id_endereco': 1, 'quantidade': 8},
      {'id_produto': 4, 'id_endereco': 5, 'quantidade': 6},
      {'id_produto': 3, 'id_endereco': 3, 'quantidade': 5},
      {'id_produto': 6, 'id_endereco': 7, 'quantidade': 4},
    ];
    for (final alt in alternativos) {
      final existente = await db.query(
        'estoque',
        where: 'id_produto = ? AND id_endereco = ?',
        whereArgs: [alt['id_produto'], alt['id_endereco']],
      );
      if (existente.isEmpty) {
        await db.insert('estoque', alt);
      }
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE turno (
        id_turno INTEGER PRIMARY KEY AUTOINCREMENT,
        descricao TEXT NOT NULL,
        hora_inicio TEXT NOT NULL,
        hora_fim TEXT NOT NULL,
        ativo INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE supervisor (
        id_supervisor INTEGER PRIMARY KEY AUTOINCREMENT,
        id_turno INTEGER NOT NULL,
        codigo_barras TEXT NOT NULL UNIQUE,
        nome TEXT NOT NULL,
        ativo INTEGER NOT NULL DEFAULT 1,
        FOREIGN KEY (id_turno) REFERENCES turno(id_turno)
      )
    ''');

    await db.execute('''
      CREATE TABLE operador (
        id_operador INTEGER PRIMARY KEY AUTOINCREMENT,
        cracha TEXT NOT NULL UNIQUE,
        nome TEXT NOT NULL,
        ativo INTEGER NOT NULL DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE sessao (
        id_sessao INTEGER PRIMARY KEY AUTOINCREMENT,
        id_supervisor INTEGER NOT NULL,
        id_operador INTEGER NOT NULL,
        inicio TEXT NOT NULL,
        fim TEXT,
        FOREIGN KEY (id_supervisor) REFERENCES supervisor(id_supervisor),
        FOREIGN KEY (id_operador) REFERENCES operador(id_operador)
      )
    ''');

    await db.execute('''
      CREATE TABLE produto (
        id_produto INTEGER PRIMARY KEY AUTOINCREMENT,
        referencia TEXT NOT NULL,
        cor TEXT NOT NULL,
        tamanho TEXT NOT NULL,
        descricao TEXT NOT NULL
      )
    ''');

    // Cada peça física tem código de barras único (etiqueta da peça).
    // É este código que o coletor lê (código primário; código secundário inibido).
    // O mesmo id_produto (SKU) pode ter N peças físicas com codigo_barras diferentes.
    await db.execute('''
      CREATE TABLE peca (
        id_peca INTEGER PRIMARY KEY AUTOINCREMENT,
        id_produto INTEGER NOT NULL,
        codigo_barras TEXT NOT NULL UNIQUE,
        FOREIGN KEY (id_produto) REFERENCES produto(id_produto)
      )
    ''');

    await db.execute('''
      CREATE TABLE endereco_estoque (
        id_endereco INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo TEXT NOT NULL UNIQUE,
        corredor TEXT NOT NULL,
        secao TEXT NOT NULL,
        posicao_nivel TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE estoque (
        id_estoque INTEGER PRIMARY KEY AUTOINCREMENT,
        id_produto INTEGER NOT NULL,
        id_endereco INTEGER NOT NULL,
        quantidade INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (id_produto) REFERENCES produto(id_produto),
        FOREIGN KEY (id_endereco) REFERENCES endereco_estoque(id_endereco)
      )
    ''');

    await db.execute('''
      CREATE TABLE pedido (
        id_pedido INTEGER PRIMARY KEY AUTOINCREMENT,
        numero TEXT NOT NULL,
        cliente TEXT NOT NULL,
        data_criacao TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'ABERTO'
      )
    ''');

    await db.execute('''
      CREATE TABLE caixa (
        id_caixa INTEGER PRIMARY KEY AUTOINCREMENT,
        id_pedido INTEGER NOT NULL,
        numero_papeleta TEXT NOT NULL UNIQUE,
        tipo TEXT NOT NULL DEFAULT 'NORMAL',
        status TEXT NOT NULL DEFAULT 'aguardando',
        data_inicio TEXT,
        data_fim TEXT,
        FOREIGN KEY (id_pedido) REFERENCES pedido(id_pedido)
      )
    ''');

    await db.execute('''
      CREATE TABLE item_caixa (
        id_item_caixa INTEGER PRIMARY KEY AUTOINCREMENT,
        id_caixa INTEGER NOT NULL,
        id_produto INTEGER NOT NULL,
        id_endereco INTEGER NOT NULL,
        qtd_planejada INTEGER NOT NULL,
        qtd_coletada INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'pendente',
        FOREIGN KEY (id_caixa) REFERENCES caixa(id_caixa),
        FOREIGN KEY (id_produto) REFERENCES produto(id_produto),
        FOREIGN KEY (id_endereco) REFERENCES endereco_estoque(id_endereco)
      )
    ''');

    await db.execute('''
      CREATE TABLE coleta (
        id_coleta INTEGER PRIMARY KEY AUTOINCREMENT,
        id_item_caixa INTEGER NOT NULL,
        id_sessao INTEGER NOT NULL,
        id_produto INTEGER NOT NULL,
        codigo_barras_peca TEXT NOT NULL,
        data_hora TEXT NOT NULL,
        resultado TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (id_item_caixa) REFERENCES item_caixa(id_item_caixa),
        FOREIGN KEY (id_sessao) REFERENCES sessao(id_sessao),
        FOREIGN KEY (id_produto) REFERENCES produto(id_produto)
      )
    ''');

    await db.execute('''
      CREATE TABLE divergencia (
        id_divergencia INTEGER PRIMARY KEY AUTOINCREMENT,
        id_sessao INTEGER NOT NULL,
        id_produto INTEGER,
        codigo_lido TEXT,
        motivo TEXT NOT NULL,
        dt_registro TEXT NOT NULL,
        sincronizado INTEGER NOT NULL DEFAULT 0,
        FOREIGN KEY (id_sessao) REFERENCES sessao(id_sessao),
        FOREIGN KEY (id_produto) REFERENCES produto(id_produto)
      )
    ''');

    await _seedData(db);
  }

  Future<void> _seedData(Database db) async {
    // Turnos
    await db.insert('turno', {'descricao': '1º Turno', 'hora_inicio': '06:00', 'hora_fim': '14:00', 'ativo': 1});
    await db.insert('turno', {'descricao': '2º Turno', 'hora_inicio': '14:00', 'hora_fim': '22:00', 'ativo': 1});
    await db.insert('turno', {'descricao': '3º Turno', 'hora_inicio': '22:00', 'hora_fim': '06:00', 'ativo': 1});

    // Supervisores
    await db.insert('supervisor', {'id_turno': 1, 'codigo_barras': 'SUP001', 'nome': 'Carlos Supervisor', 'ativo': 1});
    await db.insert('supervisor', {'id_turno': 2, 'codigo_barras': 'SUP002', 'nome': 'Ana Supervisora', 'ativo': 1});
    await db.insert('supervisor', {'id_turno': 3, 'codigo_barras': 'SUP003', 'nome': 'Roberto Supervisor', 'ativo': 1});

    // Operadores
    await db.insert('operador', {'cracha': 'OP001', 'nome': 'Lucas Silva', 'ativo': 1});
    await db.insert('operador', {'cracha': 'OP002', 'nome': 'Maria Souza', 'ativo': 1});
    await db.insert('operador', {'cracha': 'OP003', 'nome': 'João Santos', 'ativo': 1});
    await db.insert('operador', {'cracha': 'OP004', 'nome': 'Ana Lima', 'ativo': 1});

    // Enderecos
    final enderecos = [
      {'codigo': 'A01.01.1A', 'corredor': 'A01', 'secao': '01', 'posicao_nivel': '1A'},
      {'codigo': 'A01.02.1B', 'corredor': 'A01', 'secao': '02', 'posicao_nivel': '1B'},
      {'codigo': 'B02.03.2A', 'corredor': 'B02', 'secao': '03', 'posicao_nivel': '2A'},
      {'codigo': 'B02.04.2B', 'corredor': 'B02', 'secao': '04', 'posicao_nivel': '2B'},
      {'codigo': 'C03.05.3A', 'corredor': 'C03', 'secao': '05', 'posicao_nivel': '3A'},
      {'codigo': 'C37.09.6B', 'corredor': 'C37', 'secao': '09', 'posicao_nivel': '6B'},
      {'codigo': 'D04.07.1A', 'corredor': 'D04', 'secao': '07', 'posicao_nivel': '1A'},
      {'codigo': 'D04.08.1B', 'corredor': 'D04', 'secao': '08', 'posicao_nivel': '1B'},
    ];
    for (final e in enderecos) {
      await db.insert('endereco_estoque', e);
    }

    // Produtos
    final produtos = [
      {'referencia': '2000183', 'cor': '8532', 'tamanho': '4', 'descricao': 'Vestido Floral Infantil'},
      {'referencia': '2000183', 'cor': '8532', 'tamanho': '6', 'descricao': 'Vestido Floral Infantil'},
      {'referencia': '2000183', 'cor': '8532', 'tamanho': '8', 'descricao': 'Vestido Floral Infantil'},
      {'referencia': '2000245', 'cor': '0012', 'tamanho': 'P', 'descricao': 'Camiseta Básica Feminina'},
      {'referencia': '2000245', 'cor': '0012', 'tamanho': 'M', 'descricao': 'Camiseta Básica Feminina'},
      {'referencia': '2000245', 'cor': '0034', 'tamanho': 'G', 'descricao': 'Camiseta Básica Feminina'},
      {'referencia': '2000310', 'cor': '1200', 'tamanho': '10', 'descricao': 'Calça Jeans Infantil'},
      {'referencia': '2000310', 'cor': '1200', 'tamanho': '12', 'descricao': 'Calça Jeans Infantil'},
      {'referencia': '2000412', 'cor': '5500', 'tamanho': '2', 'descricao': 'Body Bebê Manga Curta'},
      {'referencia': '2000412', 'cor': '5500', 'tamanho': '3', 'descricao': 'Body Bebê Manga Curta'},
    ];
    for (final p in produtos) {
      await db.insert('produto', p);
    }

    // Peças físicas (códigos únicos por peça)
    await _seedPecas(db);

    // Estoque — endereço primário (produto -> endereco, quantidade)
    await db.insert('estoque', {'id_produto': 1, 'id_endereco': 6, 'quantidade': 15});
    await db.insert('estoque', {'id_produto': 2, 'id_endereco': 6, 'quantidade': 10});
    await db.insert('estoque', {'id_produto': 3, 'id_endereco': 1, 'quantidade': 8});
    await db.insert('estoque', {'id_produto': 4, 'id_endereco': 2, 'quantidade': 20});
    await db.insert('estoque', {'id_produto': 5, 'id_endereco': 3, 'quantidade': 18});
    await db.insert('estoque', {'id_produto': 6, 'id_endereco': 4, 'quantidade': 12});
    await db.insert('estoque', {'id_produto': 7, 'id_endereco': 5, 'quantidade': 25});
    await db.insert('estoque', {'id_produto': 8, 'id_endereco': 7, 'quantidade': 14});
    await db.insert('estoque', {'id_produto': 9, 'id_endereco': 8, 'quantidade': 30});
    await db.insert('estoque', {'id_produto': 10, 'id_endereco': 1, 'quantidade': 22});

    // Estoque — endereços alternativos (permite testar a funcionalidade
    // "Ir para outro endereço" ao marcar item em falta nas caixas de teste)
    // Produto 1 (CX01 item 1 / CX04 item 1): reserva em A01.01.1A
    await db.insert('estoque', {'id_produto': 1, 'id_endereco': 1, 'quantidade': 8});
    // Produto 4 (CX01 item 3): reserva em C03.05.3A
    await db.insert('estoque', {'id_produto': 4, 'id_endereco': 5, 'quantidade': 6});
    // Produto 3 (CX02 item 1): reserva em B02.03.2A
    await db.insert('estoque', {'id_produto': 3, 'id_endereco': 3, 'quantidade': 5});
    // Produto 6 (CX02 item 2 / CX04 item 2): reserva em D04.07.1A
    await db.insert('estoque', {'id_produto': 6, 'id_endereco': 7, 'quantidade': 4});

    // Pedidos
    await db.insert('pedido', {'numero': 'PED-2026-001', 'cliente': 'Riachuelo SP', 'data_criacao': '2026-05-21', 'status': 'ABERTO'});
    await db.insert('pedido', {'numero': 'PED-2026-002', 'cliente': 'C&A Curitiba', 'data_criacao': '2026-05-21', 'status': 'ABERTO'});

    // Caixas
    //   CX06772401 e CX06772402: aguardando (fluxo de coleta nova)
    //   CX06772499: parcial      (já demonstra retomada de caixa parcial)
    //   CX06772500: multiSalva   (já demonstra retomada de caixa multi-andar)
    await db.insert('caixa', {'id_pedido': 1, 'numero_papeleta': 'CX06772401', 'tipo': 'NORMAL', 'status': 'aguardando'});
    await db.insert('caixa', {'id_pedido': 1, 'numero_papeleta': 'CX06772402', 'tipo': 'NORMAL', 'status': 'aguardando'});
    await db.insert('caixa', {
      'id_pedido': 2,
      'numero_papeleta': 'CX06772499',
      'tipo': 'NORMAL',
      'status': 'parcial',
      'data_inicio': '2026-05-20T09:00:00.000',
      'data_fim': '2026-05-20T09:35:00.000',
    });
    await db.insert('caixa', {
      'id_pedido': 2,
      'numero_papeleta': 'CX06772500',
      'tipo': 'MULTI',
      'status': 'multiSalva',
      'data_inicio': '2026-05-20T10:15:00.000',
    });

    // Itens da caixa 1 (todos pendentes — coleta nova)
    await db.insert('item_caixa', {'id_caixa': 1, 'id_produto': 1, 'id_endereco': 6, 'qtd_planejada': 2, 'qtd_coletada': 0, 'status': 'pendente'});
    await db.insert('item_caixa', {'id_caixa': 1, 'id_produto': 2, 'id_endereco': 6, 'qtd_planejada': 2, 'qtd_coletada': 0, 'status': 'pendente'});
    await db.insert('item_caixa', {'id_caixa': 1, 'id_produto': 4, 'id_endereco': 2, 'qtd_planejada': 3, 'qtd_coletada': 0, 'status': 'pendente'});
    await db.insert('item_caixa', {'id_caixa': 1, 'id_produto': 5, 'id_endereco': 3, 'qtd_planejada': 3, 'qtd_coletada': 0, 'status': 'pendente'});
    await db.insert('item_caixa', {'id_caixa': 1, 'id_produto': 7, 'id_endereco': 5, 'qtd_planejada': 2, 'qtd_coletada': 0, 'status': 'pendente'});

    // Itens da caixa 2 (todos pendentes — coleta nova)
    await db.insert('item_caixa', {'id_caixa': 2, 'id_produto': 3, 'id_endereco': 1, 'qtd_planejada': 4, 'qtd_coletada': 0, 'status': 'pendente'});
    await db.insert('item_caixa', {'id_caixa': 2, 'id_produto': 6, 'id_endereco': 4, 'qtd_planejada': 2, 'qtd_coletada': 0, 'status': 'pendente'});
    await db.insert('item_caixa', {'id_caixa': 2, 'id_produto': 9, 'id_endereco': 8, 'qtd_planejada': 3, 'qtd_coletada': 0, 'status': 'pendente'});

    // Itens da caixa 3 (parcial — produto 8 completo, produto 10 com falta)
    await db.insert('item_caixa', {'id_caixa': 3, 'id_produto': 8, 'id_endereco': 7, 'qtd_planejada': 3, 'qtd_coletada': 3, 'status': 'completo'});
    await db.insert('item_caixa', {'id_caixa': 3, 'id_produto': 10, 'id_endereco': 1, 'qtd_planejada': 4, 'qtd_coletada': 2, 'status': 'emFalta'});

    // Itens da caixa 4 (multi — produto 1 já coletado no andar A,
    //                            produto 6 pendente para o andar B)
    await db.insert('item_caixa', {'id_caixa': 4, 'id_produto': 1, 'id_endereco': 6, 'qtd_planejada': 5, 'qtd_coletada': 5, 'status': 'completo'});
    await db.insert('item_caixa', {'id_caixa': 4, 'id_produto': 6, 'id_endereco': 4, 'qtd_planejada': 3, 'qtd_coletada': 0, 'status': 'pendente'});
  }

  /// Popula a tabela `peca` com códigos únicos por peça física.
  ///
  /// Cada produto recebe um conjunto de peças físicas com código de barras
  /// único no formato `{referencia}{cor}{tamanho}-{serial}` (ex.: `2000183-8532-4-0001`).
  /// A quantidade gerada por produto cobre a soma de `qtd_planejada` de todas as
  /// caixas + uma margem para testes de cenários de duplicidade.
  Future<void> _seedPecas(Database db) async {
    // (id_produto, qtd_pecas_a_gerar) — quantidade calculada para cobrir todas
    // as caixas seed + folga para testes.
    final pecasPorProduto = <int, int>{
      1: 10,  // 2000183-8532-4 — caixa 1 (2) + caixa 4 (5) = 7 + folga
      2: 5,   // 2000183-8532-6 — caixa 1 (2)
      3: 6,   // 2000183-8532-8 — caixa 2 (4)
      4: 5,   // 2000245-0012-P — caixa 1 (3)
      5: 5,   // 2000245-0012-M — caixa 1 (3)
      6: 8,   // 2000245-0034-G — caixa 2 (2) + caixa 4 (3) = 5 + folga
      7: 4,   // 2000310-1200-10 — caixa 1 (2)
      8: 5,   // 2000310-1200-12 — caixa 3 (3)
      9: 5,   // 2000412-5500-2 — caixa 2 (3)
      10: 6,  // 2000412-5500-3 — caixa 3 (4)
    };

    // Lê os produtos seed para montar o prefixo do código de barras
    final produtos = await db.query('produto');
    for (final p in produtos) {
      final idProduto = p['id_produto'] as int;
      final ref = p['referencia'] as String;
      final cor = p['cor'] as String;
      final tam = p['tamanho'] as String;
      final qtd = pecasPorProduto[idProduto] ?? 0;

      for (var i = 1; i <= qtd; i++) {
        final serial = i.toString().padLeft(4, '0');
        final codigo = '$ref-$cor-$tam-$serial';
        await db.insert('peca', {
          'id_produto': idProduto,
          'codigo_barras': codigo,
        });
      }
    }
  }

  // ─── Supervisor ──────────────────────────────────────────────────────────

  Future<Supervisor?> getSupervisorByCodigo(String codigo) async {
    final db = await database;
    final maps = await db.query('supervisor', where: 'codigo_barras = ? AND ativo = 1', whereArgs: [codigo]);
    if (maps.isEmpty) return null;
    return Supervisor.fromMap(maps.first);
  }

  Future<Turno?> getTurnoById(int id) async {
    final db = await database;
    final maps = await db.query('turno', where: 'id_turno = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Turno.fromMap(maps.first);
  }

  // ─── Operador ────────────────────────────────────────────────────────────

  Future<Operador?> getOperadorByCracha(String cracha) async {
    final db = await database;
    final maps = await db.query('operador', where: 'cracha = ? AND ativo = 1', whereArgs: [cracha]);
    if (maps.isEmpty) return null;
    return Operador.fromMap(maps.first);
  }

  // ─── Sessao ──────────────────────────────────────────────────────────────

  Future<int> criarSessao(Sessao sessao) async {
    final db = await database;
    return db.insert('sessao', sessao.toMap());
  }

  Future<void> encerrarSessao(int idSessao, String fim) async {
    final db = await database;
    await db.update('sessao', {'fim': fim}, where: 'id_sessao = ?', whereArgs: [idSessao]);
  }

  // ─── Caixa ───────────────────────────────────────────────────────────────

  Future<Caixa?> getCaixaByPapeleta(String papeleta) async {
    final db = await database;
    final maps = await db.query('caixa', where: 'numero_papeleta = ?', whereArgs: [papeleta]);
    if (maps.isEmpty) return null;
    return Caixa.fromMap(maps.first);
  }

  /// Retorna todas as caixas que ainda precisam de tratamento — emColeta,
  /// multiSalva ou parcial (com itens em falta a serem reavaliados),
  /// ordenadas da mais recente para a mais antiga, com stats de progresso.
  Future<List<CaixaResumo>> getCaixasPendentes() async {
    final db = await database;
    final rows = await db.query(
      'caixa',
      where: "status = 'emColeta' OR status = 'multiSalva' OR status = 'parcial'",
      orderBy: 'data_inicio DESC',
    );
    final result = <CaixaResumo>[];
    for (final m in rows) {
      final caixa = Caixa.fromMap(m);
      final itens = await db.query(
        'item_caixa',
        where: 'id_caixa = ?',
        whereArgs: [caixa.id],
      );
      final totalPecas =
          itens.fold<int>(0, (s, i) => s + (i['qtd_planejada'] as int));
      final pecasColetadas =
          itens.fold<int>(0, (s, i) => s + (i['qtd_coletada'] as int));
      final itensPendentes =
          itens.where((i) => i['status'] == 'pendente').length;
      final itensEmFalta =
          itens.where((i) => i['status'] == 'emFalta').length;
      result.add(CaixaResumo(
        caixa: caixa,
        totalPecas: totalPecas,
        pecasColetadas: pecasColetadas,
        itensPendentes: itensPendentes,
        itensEmFalta: itensEmFalta,
      ));
    }
    return result;
  }

  Future<void> atualizarStatusCaixa(int idCaixa, StatusCaixa status, {String? dataInicio, String? dataFim}) async {
    final db = await database;
    final update = <String, dynamic>{'status': status.name};
    if (dataInicio != null) update['data_inicio'] = dataInicio;
    if (dataFim != null) update['data_fim'] = dataFim;
    await db.update('caixa', update, where: 'id_caixa = ?', whereArgs: [idCaixa]);
  }

  // ─── ItemCaixa ───────────────────────────────────────────────────────────

  Future<List<ItemCaixa>> getItensDaCaixa(int idCaixa) async {
    final db = await database;
    final itemMaps = await db.query('item_caixa', where: 'id_caixa = ?', whereArgs: [idCaixa]);
    final itens = <ItemCaixa>[];
    for (final m in itemMaps) {
      final item = ItemCaixa.fromMap(m);
      final prodMaps = await db.query('produto', where: 'id_produto = ?', whereArgs: [item.idProduto]);
      if (prodMaps.isNotEmpty) item.produto = Produto.fromMap(prodMaps.first);
      final endMaps = await db.query('endereco_estoque', where: 'id_endereco = ?', whereArgs: [item.idEndereco]);
      if (endMaps.isNotEmpty) item.endereco = EnderecoEstoque.fromMap(endMaps.first);
      itens.add(item);
    }
    return itens;
  }

  Future<void> atualizarItemCaixa(int idItem, int qtdColetada, StatusItem status) async {
    final db = await database;
    await db.update(
      'item_caixa',
      {'qtd_coletada': qtdColetada, 'status': status.name},
      where: 'id_item_caixa = ?',
      whereArgs: [idItem],
    );
  }

  /// Persiste o novo endereço de um item após redirecionamento por falta de
  /// estoque no endereço original. Garante que o redirecionamento sobreviva
  /// ao reinício do app.
  Future<void> atualizarEnderecoItem(int idItem, int idEndereco) async {
    final db = await database;
    await db.update(
      'item_caixa',
      {'id_endereco': idEndereco},
      where: 'id_item_caixa = ?',
      whereArgs: [idItem],
    );
  }

  // ─── Coleta ──────────────────────────────────────────────────────────────

  Future<int> registrarColeta(Coleta coleta) async {
    final db = await database;
    return db.insert('coleta', coleta.toMap());
  }

  /// Verifica se a peça (código único) já foi bipada com sucesso em qualquer
  /// pedido / caixa. Implementa o requisito do POP-EXP-009 item 3.4:
  /// *"Caso a peça já foi bipada para o pedido ou outro pedido"*.
  ///
  /// A checagem é GLOBAL — não filtra por id_item_caixa.
  Future<bool> jaFoiBipada(String codigoBarras) async {
    final db = await database;
    final maps = await db.query(
      'coleta',
      where: 'codigo_barras_peca = ? AND resultado = ?',
      whereArgs: [codigoBarras, 'valida'],
    );
    return maps.isNotEmpty;
  }

  /// Faz lookup do produto (SKU) a partir do código de barras de uma peça
  /// física. Retorna null se o barcode não existe na tabela `peca`.
  Future<Produto?> getProdutoPorCodigoBarras(String codigoBarras) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT p.*
      FROM produto p
      INNER JOIN peca pc ON pc.id_produto = p.id_produto
      WHERE pc.codigo_barras = ?
    ''', [codigoBarras]);
    if (maps.isEmpty) return null;
    return Produto.fromMap(maps.first);
  }

  // ─── Divergencia ─────────────────────────────────────────────────────────

  Future<int> registrarDivergencia(Divergencia div) async {
    final db = await database;
    return db.insert('divergencia', div.toMap());
  }

  Future<List<EstoqueAlternativo>> getEnderecosAlternativos(int idProduto, int idEnderecoAtual) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT ee.id_endereco, ee.codigo, ee.corredor, ee.secao, ee.posicao_nivel, e.quantidade
      FROM estoque e
      JOIN endereco_estoque ee ON ee.id_endereco = e.id_endereco
      WHERE e.id_produto = ? AND e.id_endereco != ? AND e.quantidade > 0
      ORDER BY e.quantidade DESC
    ''', [idProduto, idEnderecoAtual]);
    return maps.map((m) => EstoqueAlternativo(
          endereco: EnderecoEstoque.fromMap(m),
          quantidade: m['quantidade'] as int,
        )).toList();
  }

  // ─── Reset de demo ───────────────────────────────────────────────────────

  /// Reseta caixas, itens, coletas e divergências ao estado seed inicial.
  /// Usado para preparar o app entre ensaios da apresentação sem precisar
  /// reinstalar o APK.
  ///
  /// O que é resetado:
  ///   - Todas as caixas voltam para `aguardando`, sem data_inicio/data_fim.
  ///   - Todos os itens voltam para `pendente` com qtd_coletada = 0 e com
  ///     id_endereco restaurado para o endereço primário do seed (revertendo
  ///     qualquer redirecionamento feito via "Ver outros endereços").
  ///   - Todas as linhas das tabelas `coleta` e `divergencia` são apagadas.
  ///   - Sessões ainda abertas são encerradas.
  ///
  /// O que é preservado:
  ///   - Turnos, supervisores, operadores, produtos, peças, endereços e
  ///     estoque — esses não mudam durante o uso normal do app.
  Future<void> resetarEstadoDemo() async {
    final db = await database;
    await db.transaction((txn) async {
      // 1. Apaga histórico de coletas e divergências
      await txn.delete('coleta');
      await txn.delete('divergencia');

      // 2. Restaura itens de cada caixa para o estado seed.
      //    Tupla: (papeleta, id_produto, id_endereco, qtd_coletada, status)
      final itensSeed = <List<dynamic>>[
        // CX06772401 — 5 SKUs, todos pendentes (coleta nova)
        ['CX06772401', 1, 6, 0, 'pendente'],
        ['CX06772401', 2, 6, 0, 'pendente'],
        ['CX06772401', 4, 2, 0, 'pendente'],
        ['CX06772401', 5, 3, 0, 'pendente'],
        ['CX06772401', 7, 5, 0, 'pendente'],
        // CX06772402 — 3 SKUs, todos pendentes (coleta nova)
        ['CX06772402', 3, 1, 0, 'pendente'],
        ['CX06772402', 6, 4, 0, 'pendente'],
        ['CX06772402', 9, 8, 0, 'pendente'],
        // CX06772499 — parcial: produto 8 completo, produto 10 em falta
        ['CX06772499', 8, 7, 3, 'completo'],
        ['CX06772499', 10, 1, 2, 'emFalta'],
        // CX06772500 multi — produto 1 completo (andar A), produto 6 pendente (andar B)
        ['CX06772500', 1, 6, 5, 'completo'],
        ['CX06772500', 6, 4, 0, 'pendente'],
      ];
      for (final row in itensSeed) {
        await txn.rawUpdate('''
          UPDATE item_caixa
          SET qtd_coletada = ?,
              status = ?,
              id_endereco = ?
          WHERE id_produto = ?
            AND id_caixa = (
              SELECT id_caixa FROM caixa WHERE numero_papeleta = ?
            )
        ''', [row[3], row[4], row[2], row[1], row[0]]);
      }

      // 3. Restaura status e datas das caixas conforme o seed.
      //    Tupla: (papeleta, status, data_inicio, data_fim)
      final caixasSeed = <List<dynamic>>[
        ['CX06772401', 'aguardando', null, null],
        ['CX06772402', 'aguardando', null, null],
        ['CX06772499', 'parcial', '2026-05-20T09:00:00.000', '2026-05-20T09:35:00.000'],
        ['CX06772500', 'multiSalva', '2026-05-20T10:15:00.000', null],
      ];
      for (final row in caixasSeed) {
        await txn.update(
          'caixa',
          {
            'status': row[1],
            'data_inicio': row[2],
            'data_fim': row[3],
          },
          where: 'numero_papeleta = ?',
          whereArgs: [row[0]],
        );
      }

      // 4. Encerra sessões ainda abertas (para não vazar entre ensaios)
      await txn.update(
        'sessao',
        {'fim': DateTime.now().toIso8601String()},
        where: 'fim IS NULL',
      );
    });
  }

  // ─── Sync ────────────────────────────────────────────────────────────────

  /// Coletas não sincronizadas de uma papeleta específica (via join)
  Future<List<Coleta>> getColetasNaoSincronizadasPorPapeleta(String papeleta) async {
    final db = await database;
    final maps = await db.rawQuery('''
      SELECT c.*
      FROM coleta c
      JOIN item_caixa ic ON ic.id_item_caixa = c.id_item_caixa
      JOIN caixa cx ON cx.id_caixa = ic.id_caixa
      WHERE cx.numero_papeleta = ? AND c.sincronizado = 0
      ORDER BY c.data_hora ASC
    ''', [papeleta.toUpperCase()]);
    return maps.map(Coleta.fromMap).toList();
  }

  /// Divergências não sincronizadas de uma sessão
  Future<List<Divergencia>> getDivergenciasNaoSincronizadas(int idSessao) async {
    final db = await database;
    final maps = await db.query(
      'divergencia',
      where: 'id_sessao = ? AND sincronizado = 0',
      whereArgs: [idSessao],
      orderBy: 'dt_registro ASC',
    );
    return maps.map(Divergencia.fromMap).toList();
  }

  /// Itens com status emFalta de uma caixa
  Future<List<ItemCaixa>> getItensEmFaltaPorPapeleta(String papeleta) async {
    final caixa = await getCaixaByPapeleta(papeleta.toUpperCase());
    if (caixa?.id == null) return [];
    final itens = await getItensDaCaixa(caixa!.id!);
    return itens.where((i) => i.status == StatusItem.emFalta).toList();
  }

  /// Conta registros pendentes (coletas + divergências) de uma sessão/papeleta
  Future<int> contarPendentesSincronizacao(int idSessao, String papeleta) async {
    final db = await database;
    final colRes = await db.rawQuery('''
      SELECT COUNT(*) as c
      FROM coleta c
      JOIN item_caixa ic ON ic.id_item_caixa = c.id_item_caixa
      JOIN caixa cx ON cx.id_caixa = ic.id_caixa
      WHERE cx.numero_papeleta = ? AND c.sincronizado = 0
    ''', [papeleta.toUpperCase()]);
    final divRes = await db.rawQuery(
      'SELECT COUNT(*) as c FROM divergencia WHERE id_sessao = ? AND sincronizado = 0',
      [idSessao],
    );
    return ((colRes.first['c'] as int?) ?? 0) +
        ((divRes.first['c'] as int?) ?? 0);
  }

  /// Marca coletas como sincronizadas
  Future<void> marcarColetasSincronizadas(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    final ph = ids.map((_) => '?').join(',');
    await db.rawUpdate(
      'UPDATE coleta SET sincronizado = 1 WHERE id_coleta IN ($ph)',
      ids,
    );
  }

  /// Marca divergências como sincronizadas
  Future<void> marcarDivergenciasSincronizadas(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    final ph = ids.map((_) => '?').join(',');
    await db.rawUpdate(
      'UPDATE divergencia SET sincronizado = 1 WHERE id_divergencia IN ($ph)',
      ids,
    );
  }

  // ─── Stats ───────────────────────────────────────────────────────────────

  Future<Map<String, int>> getEstatisticasOperador(int idOperador) async {
    final db = await database;
    final sessoes = await db.query('sessao', where: 'id_operador = ?', whereArgs: [idOperador]);
    if (sessoes.isEmpty) return {'pecas': 0, 'caixas': 0};
    final ids = sessoes.map((s) => s['id_sessao']).join(',');
    final coletas = await db.rawQuery(
      'SELECT COUNT(*) as total FROM coleta WHERE id_sessao IN ($ids) AND resultado = "valida"',
    );
    final totalPecas = (coletas.first['total'] as int?) ?? 0;

    final caixas = await db.rawQuery(
      'SELECT COUNT(DISTINCT id_caixa) as total FROM item_caixa WHERE id_item_caixa IN '
      '(SELECT id_item_caixa FROM coleta WHERE id_sessao IN ($ids))',
    );
    final totalCaixas = (caixas.first['total'] as int?) ?? 0;
    return {'pecas': totalPecas, 'caixas': totalCaixas};
  }
}
