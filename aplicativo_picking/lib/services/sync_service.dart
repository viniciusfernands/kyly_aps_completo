import 'dart:convert';
import 'package:http/http.dart' as http;
import '../database/database_helper.dart';
import '../models/models.dart';

/// URL base do backend Kyly. Substitua pelo URL real do Vercel após o deploy.
const String kApiBaseUrl = 'https://kyly-picking-backend.vercel.app';

class SyncResult {
  final bool sucesso;
  final String mensagem;
  final int pendentes;
  final List<String> errosServidor;

  const SyncResult({
    required this.sucesso,
    required this.mensagem,
    required this.pendentes,
    this.errosServidor = const [],
  });
}

class SyncService {
  final DatabaseHelper _db = DatabaseHelper();

  /// Sincroniza todos os registros locais pendentes de uma caixa com o backend.
  ///
  /// O app permanece como fonte de verdade offline;
  /// o backend recebe o lote, processa e confirma o recebimento.
  Future<SyncResult> sincronizar({
    required String papeleta,
    required int idSessao,
    required String supervisorCodigo,
    required String operadorCracha,
    required String sessaoInicio,
  }) async {
    try {
      // 1. Busca pendentes
      final coletas = await _db.getColetasNaoSincronizadasPorPapeleta(papeleta);
      final divergencias = await _db.getDivergenciasNaoSincronizadas(idSessao);
      final itensEmFalta = await _db.getItensEmFaltaPorPapeleta(papeleta);

      if (coletas.isEmpty && divergencias.isEmpty && itensEmFalta.isEmpty) {
        return const SyncResult(
          sucesso: true,
          mensagem: 'Nada a sincronizar.',
          pendentes: 0,
        );
      }

      // 2. Monta o payload
      final payload = {
        'papeleta': papeleta,
        'supervisor_codigo': supervisorCodigo,
        'operador_cracha': operadorCracha,
        'sessao_inicio': sessaoInicio,
        'coletas': coletas
            .map((c) => {
                  'codigo_barras': c.codigoBarrasPeca,
                  'data_hora': c.dataHora,
                  'resultado': c.resultado.name,
                })
            .toList(),
        'itens_em_falta': itensEmFalta
            .where((i) => i.produto != null)
            .map((i) => {
                  'referencia': i.produto!.referencia,
                  'cor': i.produto!.cor,
                  'tamanho': i.produto!.tamanho,
                })
            .toList(),
        'divergencias': divergencias
            .map((d) => {
                  'motivo': d.motivo.name,          // camelCase — backend mapeia
                  'codigo_lido': d.codigoLido,
                  'dt_registro': d.dtRegistro,
                })
            .toList(),
      };

      // 3. Envia
      final resp = await http
          .post(
            Uri.parse('$kApiBaseUrl/sync/batch'),
            headers: {'Content-Type': 'application/json; charset=utf-8'},
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 30));

      if (resp.statusCode == 200) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        final erros = (data['erros'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [];

        // 4. Marca como sincronizados
        final coletaIds = coletas.map((c) => c.id!).toList();
        final divIds = divergencias.map((d) => d.id!).toList();
        await _db.marcarColetasSincronizadas(coletaIds);
        await _db.marcarDivergenciasSincronizadas(divIds);

        return SyncResult(
          sucesso: true,
          mensagem:
              'Sincronizados: ${data['coletas_processadas']} bipagens, '
              '${data['faltas_processadas']} faltas, '
              '${data['divergencias_processadas']} divergências.',
          pendentes: 0,
          errosServidor: erros,
        );
      } else {
        String detalhe = '';
        try {
          final body = jsonDecode(resp.body);
          detalhe = body['detail']?.toString() ?? '';
        } catch (_) {}
        return SyncResult(
          sucesso: false,
          mensagem: 'Servidor retornou ${resp.statusCode}. $detalhe'.trim(),
          pendentes: coletas.length + divergencias.length,
        );
      }
    } on Exception catch (e) {
      return SyncResult(
        sucesso: false,
        mensagem: 'Falha de conexão: ${e.toString().replaceAll('Exception: ', '')}',
        pendentes: -1, // desconhecido
      );
    }
  }
}
