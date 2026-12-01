import 'dart:async';

import 'package:flutter/material.dart';

import '../data/srd.dart';
import '../data/store.dart';
import '../models/campaign.dart';
import '../models/character.dart';
import '../models/inventory_item.dart';
import '../models/oracle_message.dart';
import '../services/gemini_service.dart';
import '../services/oracle_reply.dart';
import '../services/prompt_builder.dart';
import '../services/helpers.dart';
import '../theme/paper.dart';
import '../theme/tokens.dart';

// Aba do oráculo
class OracleTab extends StatefulWidget {
  const OracleTab({super.key, required this.campaign});

  final Campaign campaign;

  @override
  State<OracleTab> createState() => OracleTabState();
}

class OracleTabState extends State<OracleTab> {
  final _store = VellumStore();
  final _gemini = GeminiService();

  final _input = TextEditingController();
  final _scroll = ScrollController();

  // Inventário e histórico
  StreamSubscription<List<InventoryItem>>? _itemSubscription;
  List<InventoryItem> _inventory = const [];
  List<OracleMessage> _history = const [];

  final Map<String, OfferStatus> _offerDecisions = {};
  final Set<String> _offerInFlight = {};

  final Set<String> _resolvedOfferNames = {};

  final Set<String> _rolling = {};

  bool _busy = false;
  String _partial = '';
  String? _error;

  String get _campaignId => widget.campaign.id;

  @override
  void initState() {
    super.initState();
    _itemSubscription = _store.watchItems(_campaignId).listen((items) {
      _inventory = items;
    });
  }

  @override
  void dispose() {
    _itemSubscription?.cancel();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients && _scroll.offset > 0) {
        _scroll.jumpTo(0);
      }
    });
  }

  Future<void> startCampaign() {
    return _converse(prompt: PromptBuilder.opening);
  }

  Future<void> sendAction(String text) {
    return _converse(
      prompt: text,
      userMessage: OracleMessage.user(text: text),
    );
  }

  Future<void> _sendTyped() async {
    final text = _input.text.trim();
    if (text.isEmpty || _busy) return;
    _input.clear();
    await sendAction(text);
  }

  // Rola e manda o resultado ao oráculo
  Future<void> _rollRequested(OracleMessage message) async {
    final request = message.request;
    if (request == null || !request.pending || _busy) return;
    if (!_rolling.add(message.id)) return;

    final modifier =
        request.ability == null ? 0 : widget.campaign.character.modifierOf(request.ability!);
    final roll = request.roll(modifier: modifier);

    try {
      await _store.saveRoll(
        _campaignId,
        message.id,
        request.withResult(roll),
      );
    } catch (_) {
      _rolling.remove(message.id);
      if (!mounted) return;
      setState(() => _error = 'Não foi possível registrar a rolagem.');
      return;
    }

    await _converse(
      prompt: PromptBuilder.rollTurn(roll),
      userMessage: OracleMessage.user(text: roll.line, roll: roll),
    );
  }

  // Remove ofertas repetidas
  List<ItemOffer> _freshOffers(List<ItemOffer> offers) {
    final seen = <String>{
      ..._resolvedOfferNames,
      for (final item in _inventory) Srd.foldName(item.name),
      for (final message in _history)
        for (final offer in message.offers)
          if (offer.status == OfferStatus.taken ||
              offer.status == OfferStatus.used)
            Srd.foldName(offer.name),
    };

    final fresh = <ItemOffer>[];
    for (final offer in offers) {
      final key = Srd.foldName(offer.name);
      if (key.isEmpty || !seen.add(key)) continue;
      fresh.add(offer);
    }
    return fresh;
  }

  // Envia e grava a resposta
  Future<void> _converse({
    required String prompt,
    OracleMessage? userMessage,
  }) async {
    if (_busy) return;

    // Sem chave
    if (!_gemini.isConfigured) {
      setState(() => _error =
          'Falta a chave do Gemini. Coloque GEMINI_API_KEY no .env.local.');
      return;
    }

    final history = List<OracleMessage>.of(_history);

    setState(() {
      _busy = true;
      _error = null;
      _partial = '';
    });

    if (userMessage != null) {
      try {
        await _store.addMessage(_campaignId, userMessage);
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _busy = false;
          _error = 'Não foi possível guardar sua ação. Confira a conexão.';
        });
        return;
      }
    }

    final stopwatch = Stopwatch()..start();
    final buffer = StringBuffer();

    try {
      await for (final chunk in _gemini.ask(
        character: widget.campaign.character,
        items: _inventory,
        prompt: prompt,
        campaignTitle: widget.campaign.title,
        nextLevelXp:
            progression.xpForNext(widget.campaign.character.level),
        history: history,
      )) {
        buffer.write(chunk);
        if (!mounted) return;
        // Esconde os comandos enquanto chega
        setState(
          () => _partial = OracleReply.visibleWhileStreaming(buffer.toString()),
        );
        _scrollToLatest();
      }
      stopwatch.stop();

      final reply = OracleReply.parse(buffer.toString());
      if (reply.text.isEmpty) {
        throw const OracleException('O oráculo não disse nada. Tente de novo.');
      }

      final outcome = _applyEffects(reply);

      await _store.addMessage(
        _campaignId,
        OracleMessage.model(
          text: reply.text,
          model: _gemini.modelName,
          latencyMs: stopwatch.elapsedMilliseconds,
          request: reply.request,
          offers: _freshOffers(reply.offers),
          effects: outcome?.effects,
        ),
      );

      if (outcome != null) {
        await _store.saveCharacter(_campaignId, outcome.character);
      }

      if (!mounted) return;
      setState(() {
        _busy = false;
        _partial = '';
      });
      _scrollToLatest();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _partial = '';
        _error = error is OracleException
            ? error.message
            : 'O oráculo não respondeu. Confira a conexão e a chave da API.';
      });
    }
  }

  ({Character character, MessageEffects effects})? _applyEffects(
    OracleReply reply,
  ) {
    if (reply.hp == null && reply.xp == null) return null;

    final original = widget.campaign.character;
    var character = original;

    int? hpDelta;
    int? hpBefore;
    int? hpAfter;
    var hpReason = '';

    final change = reply.hp;
    if (change != null) {
      final next = character.applyHp(change.delta);
      if (next.hp != character.hp) {
        hpBefore = character.hp;
        hpAfter = next.hp;
        hpDelta = next.hp - character.hp;
        hpReason = change.reason;
        character = next;
      }
    }

    int? xp;
    var xpReason = '';
    int? levelFrom;
    int? levelTo;

    final award = reply.xp;
    if (award != null) {
      xp = award.amount;
      xpReason = award.reason;
      final gain = character.gainXp(award.amount, progression);
      if (gain.leveledUp) {
        levelFrom = character.level;
        levelTo = gain.character.level;
      }
      character = gain.character;
    }

    final effects = MessageEffects(
      hpDelta: hpDelta,
      hpReason: hpReason,
      hpBefore: hpBefore,
      hpAfter: hpAfter,
      xp: xp,
      xpReason: xpReason,
      levelFrom: levelFrom,
      levelTo: levelTo,
    );
    if (effects.isEmpty) return null;

    return (character: character, effects: effects);
  }

  String _offerKey(OracleMessage message, int index) =>
      '${message.id}#$index';

  // Decisão local vem primeiro
  OfferStatus _offerStatus(OracleMessage message, int index) =>
      _offerDecisions[_offerKey(message, index)] ??
      message.offers[index].status;

  Future<void> _decideOffer(
    OracleMessage message,
    int index,
    OfferStatus status,
  ) async {
    final key = _offerKey(message, index);
    final offer = message.offers[index];

    // Evita tocar duas vezes na mesma oferta
    if (_offerInFlight.contains(key) ||
        _offerDecisions.containsKey(key) ||
        !offer.pending) {
      return;
    }

    setState(() {
      _offerInFlight.add(key);
      _offerDecisions[key] = status;
    });

    // Não oferece de novo
    if (status == OfferStatus.taken || status == OfferStatus.used) {
      _resolvedOfferNames.add(Srd.foldName(offer.name));
    }

    // Usa a versão mais nova da mensagem
    final latest = _history.firstWhere(
      (m) => m.id == message.id,
      orElse: () => message,
    );
    final current = latest.offers[index];

    // Outra aba já decidiu
    if (!current.pending) {
      if (!mounted) return;
      setState(() {
        _offerInFlight.remove(key);
        _offerDecisions[key] = current.status;
      });
      return;
    }

    try {
      // Item entra antes de marcar a oferta
      if (status == OfferStatus.taken) {
        await _store.addItem(
          _campaignId,
          InventoryItem(
            name: current.name,
            qty: current.qty,
            weight: current.weight,
            description: current.description,
          ),
        );
      }

      final updated = List<ItemOffer>.of(latest.offers);
      for (var i = 0; i < updated.length; i++) {
        final decided = _offerDecisions[_offerKey(message, i)];
        if (decided != null) updated[i] = updated[i].withStatus(decided);
      }
      updated[index] = updated[index].withStatus(status);
      await _store.saveOffers(_campaignId, message.id, updated);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _offerInFlight.remove(key);
        _offerDecisions.remove(key);
        _error = 'Não foi possível registrar sua escolha.';
      });
      return;
    }

    if (!mounted) return;
    setState(() => _offerInFlight.remove(key));
  }

  // Cor do modo noturno
  TextStyle _night(TextStyle base, [double alpha = 1]) =>
      base.copyWith(color: VellumColors.nightText.withValues(alpha: alpha));

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: VellumColors.night,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          VellumSpace.lg,
          VellumSpace.md,
          VellumSpace.lg,
          VellumSpace.md,
        ),
        child: StreamBuilder<List<OracleMessage>>(
          stream: _store.watchMessages(_campaignId),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Não foi possível abrir o histórico.',
                  style: _night(VellumType.body, 0.7),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: VellumColors.nightText,
                ),
              );
            }

            final messages = snapshot.data!;
            _history = messages;

            final started = messages.isNotEmpty;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _body(messages)),
                if (_error != null) ...[
                  const SizedBox(height: VellumSpace.sm),
                  Text(
                    _error!,
                    style: VellumType.small.copyWith(
                      color: const Color(0xFFE08A76),
                    ),
                  ),
                ],
                if (started) ...[
                  const SizedBox(height: VellumSpace.md),
                  _composer(),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _body(List<OracleMessage> messages) {
    if (!_gemini.isConfigured) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.key_off,
                size: 40,
                color: VellumColors.nightText.withValues(alpha: 0.6),
              ),
              const SizedBox(height: VellumSpace.lg),
              Text(
                'O oráculo está sem chave. Coloque GEMINI_API_KEY no .env.local '
                'e rode com tool/run.ps1.',
                style: _night(VellumType.marginal, 0.7),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (messages.isEmpty && !_busy && _partial.isEmpty) {
      return _openingPanel();
    }

    final hasPending = _busy || _partial.isNotEmpty;
    final lastId = messages.isEmpty ? null : messages.last.id;

    // Mais nova embaixo
    return ListView.builder(
      controller: _scroll,
      reverse: true,
      padding: EdgeInsets.zero,
      itemCount: messages.length + (hasPending ? 1 : 0),
      itemBuilder: (context, index) {
        if (hasPending && index == 0) {
          return _partialBubble();
        }

        final messageIndex =
            messages.length - 1 - (hasPending ? index - 1 : index);
        final message = messages[messageIndex];
        final isLatest = messageIndex == messages.length - 1 && !hasPending;

        return Column(
          key: ValueKey(message.id),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _bubble(message, isLast: message.id == lastId && !hasPending),
            if (!isLatest)
              Container(
                height: 1,
                color: VellumColors.nightText.withValues(alpha: 0.1),
              ),
          ],
        );
      },
    );
  }

  // Painel de início
  Widget _openingPanel() {
    final character = widget.campaign.character;

    return Center(
      child: SingleChildScrollView(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'O oráculo já conhece ${character.name}: '
                '${character.ancestry.toLowerCase()} '
                '${character.className.toLowerCase()} de nível ${character.level}. '
                'Ao iniciar, ele conta o mundo, quem você é, onde está agora '
                'e qual é o seu objetivo.',
                style: _night(VellumType.marginal, 0.7),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: VellumSpace.xl),
              OutlinedButton(
                onPressed: startCampaign,
                style: OutlinedButton.styleFrom(
                  foregroundColor: VellumColors.nightText,
                  side: BorderSide(
                    color: VellumColors.nightText.withValues(alpha: 0.7),
                  ),
                ),
                child: const Text('Iniciar campanha'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bubble(OracleMessage message, {required bool isLast}) {
    if (message.isUser) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: VellumSpace.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('você', style: _night(VellumType.section, 0.4)),
            const SizedBox(height: VellumSpace.xs),
            Text(
              message.text,
              style: _night(
                message.roll != null ? VellumType.data : VellumType.body,
                0.92,
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VellumSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(message.text, style: _night(VellumType.body, 0.95)),
          if (message.effects != null && !message.effects!.isEmpty) ...[
            const SizedBox(height: VellumSpace.md),
            _effectChips(message.effects!),
          ],
          if (message.request != null) ...[
            const SizedBox(height: VellumSpace.lg),
            _rollSlip(message, canRoll: isLast),
          ],
          for (var i = 0; i < message.offers.length; i++) ...[
            const SizedBox(height: VellumSpace.md),
            _offerCard(message, i),
          ],
        ],
      ),
    );
  }

  Widget _partialBubble() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VellumSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 1.6,
                  color: VellumColors.nightText,
                ),
              ),
              const SizedBox(width: VellumSpace.sm),
              Text(
                _partial.isEmpty ? 'consultando o oráculo' : 'escrevendo',
                style: _night(VellumType.section, 0.5),
              ),
            ],
          ),
          if (_partial.isNotEmpty) ...[
            const SizedBox(height: VellumSpace.sm),
            Text(_partial, style: _night(VellumType.body, 0.8)),
          ],
        ],
      ),
    );
  }

  // Etiquetas de efeito
  Widget _effectChips(MessageEffects effects) {
    Widget chip(String text, Color color, {bool strong = false}) {
      return Container(
        padding: const EdgeInsets.symmetric(
          horizontal: VellumSpace.sm,
          vertical: 3,
        ),
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: strong ? 0.9 : 0.5)),
        ),
        child: Text(text, style: VellumType.data.copyWith(color: color)),
      );
    }

    final hp = effects.hpDelta;
    final xp = effects.xp;

    return Wrap(
      spacing: VellumSpace.sm,
      runSpacing: VellumSpace.sm,
      children: [
        if (hp != null)
          chip(
            [
              hp < 0 ? '−${hp.abs()} PV' : '+$hp PV',
              if (effects.hpReason.isNotEmpty) effects.hpReason,
              '${effects.hpBefore} → ${effects.hpAfter}',
              if (effects.hpAfter == 0) 'caído',
            ].join(' · '),
            hp < 0 ? const Color(0xFFE08A76) : const Color(0xFF9CC4B5),
          ),
        if (xp != null)
          chip(
            [
              '+$xp XP',
              if (effects.xpReason.isNotEmpty) effects.xpReason,
            ].join(' · '),
            VellumColors.nightText.withValues(alpha: 0.85),
          ),
        if (effects.leveledUp)
          chip(
            'Nível ${effects.levelFrom} → ${effects.levelTo}',
            VellumColors.nightText,
            strong: true,
          ),
      ],
    );
  }

  // Cartão de rolagem
  Widget _rollSlip(OracleMessage message, {required bool canRoll}) {
    final request = message.request!;
    final rolled = request.rolled;
    final character = widget.campaign.character;

    final details = [
      'd${request.die}',
      if (request.ability != null)
        '${request.ability!.code} '
            '${signed(character.modifierOf(request.ability!))}',
      if (request.dc != null) 'CD ${request.dc}',
    ].join(' · ');

    return ColoredBox(
      color: VellumColors.page,
      child: RuleFrame(
        padding: const EdgeInsets.fromLTRB(
          VellumSpace.lg,
          VellumSpace.md,
          VellumSpace.lg,
          VellumSpace.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(details, style: VellumType.data),
            if (request.reason.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(capitalizeFirst(request.reason), style: VellumType.marginal),
            ],
            const SizedBox(height: VellumSpace.md),
            if (rolled != null)
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text('${rolled.total}', style: VellumType.dice),
                  const SizedBox(width: VellumSpace.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(rolled.breakdown, style: VellumType.data),
                        if (rolled.hasDc)
                          Text(
                            capitalizeFirst(rolled.verdict),
                            style: VellumType.subtitle.copyWith(
                              fontStyle: FontStyle.italic,
                              color: rolled.success
                                  ? VellumColors.verdigris
                                  : VellumColors.vermillion,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              )
            else if (canRoll)
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: _busy ? null : () => _rollRequested(message),
                  child: Text('Rolar d${request.die}'),
                ),
              )
            else
              Text('Rolagem não feita.', style: VellumType.marginal),
          ],
        ),
      ),
    );
  }

  // Cartão de oferta
  Widget _offerCard(OracleMessage message, int index) {
    final offer = message.offers[index];
    final status = _offerStatus(message, index);
    final key = _offerKey(message, index);
    final locked = _busy || _offerInFlight.contains(key);

    final resolved = switch (status) {
      OfferStatus.taken => 'Guardado no inventário.',
      OfferStatus.used => 'Usado na hora.',
      OfferStatus.left => 'Deixado para trás.',
      OfferStatus.pending => null,
    };

    return Container(
      padding: const EdgeInsets.all(VellumSpace.md),
      decoration: BoxDecoration(
        color: VellumColors.nightShade,
        border: Border.all(
          color: VellumColors.nightText.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            offer.qty > 1 ? '${offer.qty}× ${offer.name}' : offer.name,
            style: _night(VellumType.bodyStrong),
          ),
          if (offer.description.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              capitalizeFirst(offer.description),
              style: _night(VellumType.marginal, 0.65),
            ),
          ],
          const SizedBox(height: VellumSpace.sm),
          if (resolved != null)
            Text(resolved, style: _night(VellumType.data, 0.5))
          else
            Wrap(
              spacing: VellumSpace.sm,
              children: [
                for (final (label, status) in const [
                  ('Pegar', OfferStatus.taken),
                  ('Deixar', OfferStatus.left),
                ])
                  TextButton(
                    onPressed:
                        locked ? null : () => _decideOffer(message, index, status),
                    style: TextButton.styleFrom(
                      foregroundColor: VellumColors.nightText,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: Text(label),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _composer() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _input,
            enabled: !_busy,
            minLines: 1,
            maxLines: 3,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _sendTyped(),
            style: _night(VellumType.body),
            cursorColor: VellumColors.nightText,
            decoration: InputDecoration(
              hintText: 'O que você faz?',
              hintStyle: _night(VellumType.body, 0.3),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(
                  color: VellumColors.nightText.withValues(alpha: 0.25),
                ),
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(
                  color: VellumColors.nightText.withValues(alpha: 0.7),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: VellumSpace.md),
        TextButton(
          onPressed: _busy ? null : _sendTyped,
          style: TextButton.styleFrom(
            foregroundColor: VellumColors.nightText,
            padding: const EdgeInsets.symmetric(horizontal: 8),
          ),
          child: Text(_busy ? '…' : 'Agir'),
        ),
      ],
    );
  }
}
