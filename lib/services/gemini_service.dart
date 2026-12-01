import 'package:google_generative_ai/google_generative_ai.dart';

import '../config.dart';
import '../models/character.dart';
import '../models/inventory_item.dart';
import '../models/oracle_message.dart';
import 'prompt_builder.dart';

// Erro do oráculo
class OracleException implements Exception {
  const OracleException(this.message);

  final String message;

  @override
  String toString() => message;
}

class GeminiService {
  final String _apiKey = AppConfig.geminiApiKey;
  final String _model = AppConfig.geminiModel;

  bool get isConfigured => _apiKey.isNotEmpty;
  String get modelName => _model;

  // Mensagens no contexto
  static const _historyWindow = 12;

  // Histórico no formato do Gemini
  static List<Content> buildContents({
    required List<OracleMessage> history,
    required String prompt,
    String Function(OracleMessage message)? playerText,
  }) {
    final recent = history.length > _historyWindow
        ? history.sublist(history.length - _historyWindow)
        : history;

    final turns = <(String, String)>[
      for (final message in recent)
        if (message.text.trim().isNotEmpty)
          (
            message.isUser ? 'user' : 'model',
            message.isUser && playerText != null
                ? playerText(message)
                : message.text,
          ),
      ('user', prompt),
    ];

    // O Gemini espera alternância
    final merged = <(String, String)>[];
    for (final turn in turns) {
      if (merged.isNotEmpty && merged.last.$1 == turn.$1) {
        merged[merged.length - 1] = (turn.$1, '${merged.last.$2}\n\n${turn.$2}');
      } else {
        merged.add(turn);
      }
    }

    // O primeiro turno é do jogador
    if (merged.first.$1 == 'model') {
      merged.insert(0, ('user', 'Comece a campanha.'));
    }

    return [
      for (final turn in merged)
        if (turn.$1 == 'user')
          Content.text(turn.$2)
        else
          Content('model', [TextPart(turn.$2)]),
    ];
  }

  // Ação do jogador em streaming
  Stream<String> ask({
    required Character character,
    required List<InventoryItem> items,
    required String prompt,
    String campaignTitle = '',
    int? nextLevelXp,
    List<OracleMessage> history = const [],
  }) async* {
    if (!isConfigured) {
      throw const OracleException(
        'Falta a chave do Gemini. Coloque GEMINI_API_KEY no .env.local e rode com tool/run.ps1.',
      );
    }

    // Ficha e regras no prompt de sistema
    final model = GenerativeModel(
      model: _model,
      apiKey: _apiKey,
      systemInstruction: Content.system(
        PromptBuilder.system(
          character: character,
          items: items,
          campaignTitle: campaignTitle,
          nextLevelXp: nextLevelXp,
        ),
      ),
      // Temperatura e limite de tokens
      generationConfig: GenerationConfig(
        temperature: 0.9,
        maxOutputTokens: 1200,
      ),
    );

    final contents = buildContents(
      history: history,
      prompt: prompt,
      playerText: (message) => message.roll != null
          ? PromptBuilder.rollTurn(message.roll!)
          : message.text,
    );

    try {
      FinishReason? finish;
      await for (final chunk in model.generateContentStream(contents)) {
        for (final candidate in chunk.candidates) {
          finish = candidate.finishReason ?? finish;
        }
        final text = chunk.text;
        if (text != null && text.isNotEmpty) yield text;
      }

      if (finish == FinishReason.maxTokens) {
        throw const OracleException(
          'A resposta do oráculo passou do limite. Tente de novo com uma ação mais curta.',
        );
      }
    } on GenerativeAIException catch (error) {
      throw OracleException(_friendly(error.message));
    } catch (error) {
      if (error is OracleException) rethrow;
      throw OracleException(_friendly(error.toString()));
    }
  }

  // Traduz erros da API
  String _friendly(String raw) {
    final text = raw.toLowerCase();
    if (text.contains('api key') ||
        text.contains('api_key_invalid') ||
        text.contains('permission_denied')) {
      return 'A chave do oráculo não foi aceita. Confira o .env.local.';
    }
    if (text.contains('quota') ||
        text.contains('resource_exhausted') ||
        text.contains('429')) {
      return 'O oráculo está em silêncio por hoje. Tente de novo em alguns minutos.';
    }
    if (text.contains('no longer available')) {
      return 'Este modelo do Gemini não está mais disponível. '
          'Troque GEMINI_MODEL no .env.local.';
    }
    if (text.contains('safety') || text.contains('blocked')) {
      return 'O oráculo recusou responder isso. Tente reformular a ação.';
    }
    return 'O oráculo não respondeu. Confira a conexão e a chave da API.';
  }
}
