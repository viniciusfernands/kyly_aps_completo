package com.kyly.picking

import android.content.Context
import android.media.AudioManager
import android.media.ToneGenerator
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val BEEP_CHANNEL = "com.kyly.picking/beep"
        // Stream dedicado ao feedback de picking. STREAM_ALARM é usado em vez de
        // STREAM_MUSIC porque tem volume independente do toque de mídia e
        // costuma ficar mais alto por padrão — necessário em ambiente de galpão.
        private const val BEEP_STREAM = AudioManager.STREAM_ALARM
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BEEP_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "beep") {
                    val tipo = call.argument<String>("type") ?: "ok"
                    Thread { tocar(tipo) }.start()
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    /**
     * Toca bipes usando o ToneGenerator nativo do Android.
     * Roda em Thread separada para não bloquear a UI.
     *
     * Padrões (conforme documentação do fluxo de picking):
     *  ok          → 1 BEEP simples               (3.1 peça válida, qtd não atingida)
     *  okCompleto  → 2 BEEPs simples com pausa    (3.2 peça válida, SKU completa)
     *  erro        → 3 bursts NACK graves ~1s      (3.3 SKU não pertence à caixa)
     *  duplicado   → 2 bursts NACK graves ~750ms   (3.4 peça sem saldo)
     *  finalizado  → 3 BEEPs ascendentes           (caixa fechada com sucesso)
     *  parcial     → NACK grave + BEEP curto       (caixa com falta)
     *  multi       → 1 ACK médio                  (salvo multi-andar)
     */
    private fun tocar(tipo: String) {
        // Garante que o stream de alarme esteja no máximo antes de tocar — em
        // ambiente industrial o feedback sonoro precisa ser audível mesmo com
        // ruído de galpão. A elevação respeita políticas de "Não Perturbe" do
        // dispositivo (alguns Datalogic exigem permissão DND para ajustar).
        val audioManager = getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        audioManager?.runCatching {
            setStreamVolume(BEEP_STREAM, getStreamMaxVolume(BEEP_STREAM), 0)
        }

        val tg = try {
            ToneGenerator(BEEP_STREAM, ToneGenerator.MAX_VOLUME)
        } catch (e: Exception) {
            return
        }

        try {
            when (tipo) {
                // 3.1 — peça válida, quantidade não atingida: 1 bipe simples
                "ok" -> {
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP, 150)
                    Thread.sleep(200)
                }
                // 3.2 — peça válida, SKU completa: 2 bipes simples
                "okCompleto" -> {
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP, 150)
                    Thread.sleep(200)
                    tg.stopTone()
                    Thread.sleep(100)
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP, 150)
                    Thread.sleep(200)
                }
                // 3.3 — SKU não pertence à caixa: 3 bursts NACK graves — inconfundível
                "erro" -> {
                    repeat(3) {
                        tg.startTone(ToneGenerator.TONE_PROP_NACK, 180)
                        Thread.sleep(220)
                        tg.stopTone()
                        Thread.sleep(110)
                    }
                }
                // 3.4 — peça sem saldo (já bipada): 2 bursts NACK graves
                "duplicado" -> {
                    tg.startTone(ToneGenerator.TONE_PROP_NACK, 250)
                    Thread.sleep(300)
                    tg.stopTone()
                    Thread.sleep(130)
                    tg.startTone(ToneGenerator.TONE_PROP_NACK, 250)
                    Thread.sleep(300)
                }
                // Caixa finalizada com sucesso: 3 bipes ascendentes
                "finalizado" -> {
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP, 100)
                    Thread.sleep(150)
                    tg.stopTone()
                    Thread.sleep(80)
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP, 100)
                    Thread.sleep(150)
                    tg.stopTone()
                    Thread.sleep(80)
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP, 300)
                    Thread.sleep(380)
                }
                // Caixa parcial (falta): bipe grave + bipe curto
                "parcial" -> {
                    tg.startTone(ToneGenerator.TONE_PROP_NACK, 300)
                    Thread.sleep(380)
                    tg.stopTone()
                    Thread.sleep(120)
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP, 150)
                    Thread.sleep(200)
                }
                // Multi-andar: 1 bipe médio
                "multi" -> {
                    tg.startTone(ToneGenerator.TONE_PROP_ACK, 250)
                    Thread.sleep(320)
                }
                else -> {
                    tg.startTone(ToneGenerator.TONE_PROP_BEEP, 150)
                    Thread.sleep(200)
                }
            }
        } finally {
            tg.release()
        }
    }
}
