import 'package:flutter/services.dart';

/// Tipos de bipe mapeados a cada evento do fluxo de picking.
enum BeepType {
  /// Peça válida, item ainda não completo — bipe curto simples
  ok,

  /// Última peça do item — item completo — dois bipes rápidos
  okCompleto,

  /// SKU não pertence à caixa — bipe longo grave
  erro,

  /// Peça já totalmente coletada — bipe duplo
  duplicado,

  /// Todas as peças coletadas — sequência ascendente 3× bipes
  finalizado,

  /// Caixa com item em falta — bipe grave + bipe curto
  parcial,

  /// Caixa salva como Multi-andar — bipe médio único
  multi,
}

class BeepService {
  static const _channel = MethodChannel('com.kyly.picking/beep');

  /// Toca o bipe correspondente ao evento.
  /// Nunca lança exceção — audio não pode quebrar o fluxo de coleta.
  static Future<void> play(BeepType type) async {
    try {
      await _channel.invokeMethod('beep', {'type': type.name});
    } catch (_) {
      // Silencia erros de áudio
    }
  }
}
