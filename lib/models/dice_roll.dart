
import 'dart:math';

import '../data/srd.dart';

class DiceRoll {
  const DiceRoll({
    required this.result,
    this.die = 20,
    this.dc,
    this.modifier = 0,
    this.ability,
    this.reason,
  });

  final int die;

  final int result;
  final int modifier;
  final int? dc;
  final Ability? ability;
  final String? reason;

  int get total => result + modifier;

  bool get hasDc => dc != null;

  bool get success => dc == null || total >= dc!;

  bool get isNatural20 => die == 20 && result == 20;
  bool get isNatural1 => die == 20 && result == 1;

  String get verdict => hasDc ? (success ? 'sucesso' : 'falha') : '';

  String get breakdown {
    if (modifier == 0) return '$result';
    final sign = modifier > 0 ? '+' : '−';
    return '$result $sign${modifier.abs()} = $total';
  }

  // Frase da rolagem
  String get line {
    final buffer = StringBuffer('Rolei d$die');
    if (reason != null && reason!.isNotEmpty) buffer.write(' para $reason');
    buffer.write(': $breakdown');
    if (modifier != 0 && ability != null) buffer.write(' (${ability!.code})');
    if (hasDc) buffer.write(' contra CD $dc · $verdict');
    buffer.write('.');
    return buffer.toString();
  }

  // Frase enviada ao oráculo
  String get sentence {
    final buffer = StringBuffer('Rolagem já decidida: d$die = $result');
    if (modifier != 0) {
      final sign = modifier > 0 ? '+' : '-';
      buffer.write(' $sign ${modifier.abs()}');
      if (ability != null) buffer.write(' (${ability!.code})');
      buffer.write(' = $total');
    }
    if (hasDc) buffer.write(' contra CD $dc → $verdict');
    if (isNatural20) buffer.write(' (20 natural)');
    if (isNatural1) buffer.write(' (1 natural)');
    buffer.write('.');
    return buffer.toString();
  }

  static DiceRoll roll({
    int die = 20,
    int? dc,
    int modifier = 0,
    Ability? ability,
    String? reason,
  }) {
    return DiceRoll(
      die: die,
      result: Random().nextInt(die) + 1,
      dc: dc,
      modifier: modifier,
      ability: ability,
      reason: reason,
    );
  }

  Map<String, dynamic> toMap() => {
        'die': die,
        'result': result,
        if (modifier != 0) 'modifier': modifier,
        if (dc != null) 'dc': dc,
        if (ability != null) 'ability': ability!.code,
        if (reason != null && reason!.isNotEmpty) 'reason': reason,
      };

  factory DiceRoll.fromMap(Map<String, dynamic> map) {
    return DiceRoll(
      die: (map['die'] as num?)?.toInt() ?? 20,
      result: (map['result'] as num?)?.toInt() ?? 0,
      modifier: (map['modifier'] as num?)?.toInt() ?? 0,
      dc: (map['dc'] as num?)?.toInt(),
      ability: Ability.fromCode(map['ability'] as String?),
      reason: map['reason'] as String?,
    );
  }
}

// Pedido de rolagem do oráculo
class RollRequest {
  const RollRequest({
    this.die = 20,
    this.dc,
    this.ability,
    this.reason = '',
    this.rolled,
  });

  final int die;
  final int? dc;
  final Ability? ability;
  final String reason;

  final DiceRoll? rolled;

  bool get pending => rolled == null;

  RollRequest withResult(DiceRoll roll) => RollRequest(
        die: die,
        dc: dc,
        ability: ability,
        reason: reason,
        rolled: roll,
      );

  // Rola com o modificador do atributo
  DiceRoll roll({required int modifier}) {
    return DiceRoll.roll(
      die: die,
      dc: dc,
      modifier: ability == null ? 0 : modifier,
      ability: ability,
      reason: reason.isEmpty ? null : reason,
    );
  }

  Map<String, dynamic> toMap() => {
        'die': die,
        if (dc != null) 'dc': dc,
        if (ability != null) 'ability': ability!.code,
        'reason': reason,
        if (rolled != null) 'rolled': rolled!.toMap(),
      };

  factory RollRequest.fromMap(Map<String, dynamic> map) {
    final rolled = map['rolled'];
    return RollRequest(
      die: (map['die'] as num?)?.toInt() ?? 20,
      dc: (map['dc'] as num?)?.toInt(),
      ability: Ability.fromCode(map['ability'] as String?),
      reason: map['reason'] as String? ?? '',
      rolled: rolled is Map
          ? DiceRoll.fromMap(Map<String, dynamic>.from(rolled))
          : null,
    );
  }
}
