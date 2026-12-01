import 'dart:convert';

import '../data/srd.dart';
import '../models/dice_roll.dart';
import '../models/oracle_message.dart';

// Mudança de PV
class HpChange {
  const HpChange(this.delta, this.reason);

  final int delta;
  final String reason;
}

// XP concedido
class XpAward {
  const XpAward(this.amount, this.reason);

  final int amount;
  final String reason;
}

// Resposta separada em prosa e comandos
class OracleReply {
  const OracleReply({
    required this.text,
    this.request,
    this.offers = const [],
    this.hp,
    this.xp,
  });

  final String text;
  final RollRequest? request;
  final List<ItemOffer> offers;
  final HpChange? hp;
  final XpAward? xp;

  // Comandos entre [[ ]]
  static final _directive = RegExp(
    r'\[\[\s*(ROLAR|ITEM|PV|XP)\s*(\{.*?\})\s*\]\]',
    dotAll: true,
    caseSensitive: false,
  );

  static const _dice = {4, 6, 8, 10, 12, 20, 100};

  static const _maxOffers = 2;

  // Limites dos comandos
  static const maxHpSwing = 100;
  static const maxXpAward = 3000;

  // Texto visível no streaming
  static String visibleWhileStreaming(String raw) {
    final start = raw.indexOf('[[');
    var visible = start >= 0 ? raw.substring(0, start) : raw;
    // Tira colchete solto no fim
    if (start < 0 && visible.endsWith('[')) {
      visible = visible.substring(0, visible.length - 1);
    }
    return visible.trimRight();
  }

  // Lê os comandos e limpa o texto
  factory OracleReply.parse(String raw) {
    RollRequest? request;
    HpChange? hp;
    XpAward? xp;
    final offers = <ItemOffer>[];

    for (final match in _directive.allMatches(raw)) {
      final kind = match.group(1)!.toUpperCase();
      final payload = _decode(match.group(2)!);
      if (payload == null) continue;

      switch (kind) {
        case 'ROLAR':
          request ??= _request(payload);
        case 'ITEM':
          if (offers.length < _maxOffers) {
            final offer = _offer(payload);
            if (offer != null) offers.add(offer);
          }
        case 'PV':
          hp ??= _hp(payload);
        case 'XP':
          xp ??= _xp(payload);
      }
    }

    var text = raw.replaceAll(_directive, '');
    final open = text.indexOf('[[');
    if (open >= 0) text = text.substring(0, open);

    return OracleReply(
      text: text.trim(),
      request: request,
      offers: offers,
      hp: hp,
      xp: xp,
    );
  }

  static Map<String, dynamic>? _decode(String source) {
    try {
      final value = jsonDecode(source);
      return value is Map ? Map<String, dynamic>.from(value) : null;
    } catch (_) {
      return null;
    }
  }

  static int? _int(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim());
    return null;
  }

  static String _short(Object? value, int max) {
    final text = (value as String? ?? '').trim();
    return text.length > max ? text.substring(0, max) : text;
  }

  static RollRequest? _request(Map<String, dynamic> payload) {
    final die = _int(payload['dado']) ?? 20;
    final dc = _int(payload['cd']);

    return RollRequest(
      die: _dice.contains(die) ? die : 20,
      dc: dc != null && dc >= 1 && dc <= 40 ? dc : null,
      ability: Ability.fromCode(payload['atributo'] as String?),
      reason: _short(payload['motivo'], 80),
    );
  }

  static ItemOffer? _offer(Map<String, dynamic> payload) {
    final name = _short(payload['nome'], 80);
    if (name.isEmpty) return null;

    final qty = _int(payload['qtd']) ?? 1;
    final weight = payload['peso'];

    return ItemOffer(
      name: name,
      qty: qty.clamp(1, 99),
      weight: weight is num && weight >= 0 ? weight.toDouble() : 0,
      description: _short(payload['descricao'], 200),
    );
  }

  static HpChange? _hp(Map<String, dynamic> payload) {
    final delta = _int(payload['delta']);
    if (delta == null || delta == 0) return null;

    return HpChange(
      delta.clamp(-maxHpSwing, maxHpSwing),
      _short(payload['motivo'], 80),
    );
  }

  static XpAward? _xp(Map<String, dynamic> payload) {
    final amount = _int(payload['valor']);
    if (amount == null || amount <= 0) return null;

    return XpAward(
      amount.clamp(1, maxXpAward),
      _short(payload['motivo'], 80),
    );
  }
}
