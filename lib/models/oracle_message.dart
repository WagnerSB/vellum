import 'package:cloud_firestore/cloud_firestore.dart';

import 'dice_roll.dart';

// Status da oferta
enum OfferStatus {
  pending('pending'),
  taken('taken'),
  used('used'),
  left('left');

  const OfferStatus(this.id);

  final String id;

  static OfferStatus fromId(String? id) {
    return values.firstWhere(
      (status) => status.id == id,
      orElse: () => OfferStatus.pending,
    );
  }
}

class ItemOffer {
  const ItemOffer({
    required this.name,
    this.qty = 1,
    this.weight = 0,
    this.description = '',
    this.status = OfferStatus.pending,
  });

  final String name;
  final int qty;
  final double weight;
  final String description;
  final OfferStatus status;

  bool get pending => status == OfferStatus.pending;

  ItemOffer withStatus(OfferStatus value) => ItemOffer(
        name: name,
        qty: qty,
        weight: weight,
        description: description,
        status: value,
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'qty': qty,
        'weight': weight,
        'description': description,
        'status': status.id,
      };

  factory ItemOffer.fromMap(Map<String, dynamic> map) {
    return ItemOffer(
      name: map['name'] as String? ?? 'Objeto',
      qty: (map['qty'] as num?)?.toInt() ?? 1,
      weight: (map['weight'] as num?)?.toDouble() ?? 0,
      description: map['description'] as String? ?? '',
      status: OfferStatus.fromId(map['status'] as String?),
    );
  }
}

// Efeitos de uma resposta
class MessageEffects {
  const MessageEffects({
    this.hpDelta,
    this.hpReason = '',
    this.hpBefore,
    this.hpAfter,
    this.xp,
    this.xpReason = '',
    this.levelFrom,
    this.levelTo,
  });

  final int? hpDelta;
  final String hpReason;
  final int? hpBefore;
  final int? hpAfter;
  final int? xp;
  final String xpReason;
  final int? levelFrom;
  final int? levelTo;

  bool get isEmpty => hpDelta == null && xp == null && levelTo == null;

  bool get leveledUp => levelFrom != null && levelTo != null;

  Map<String, dynamic> toMap() => {
        if (hpDelta != null) ...{
          'hpDelta': hpDelta,
          'hpReason': hpReason,
          'hpBefore': hpBefore,
          'hpAfter': hpAfter,
        },
        if (xp != null) ...{'xp': xp, 'xpReason': xpReason},
        if (leveledUp) ...{'levelFrom': levelFrom, 'levelTo': levelTo},
      };

  factory MessageEffects.fromMap(Map<String, dynamic> map) {
    int? number(String key) => (map[key] as num?)?.toInt();

    return MessageEffects(
      hpDelta: number('hpDelta'),
      hpReason: map['hpReason'] as String? ?? '',
      hpBefore: number('hpBefore'),
      hpAfter: number('hpAfter'),
      xp: number('xp'),
      xpReason: map['xpReason'] as String? ?? '',
      levelFrom: number('levelFrom'),
      levelTo: number('levelTo'),
    );
  }
}

// Uma fala da conversa
class OracleMessage {
  const OracleMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.model,
    required this.latencyMs,
    this.roll,
    this.request,
    this.offers = const [],
    this.effects,
  });

  final String id;

  final String role;
  final String text;

  final String model;
  final int latencyMs;

  final DiceRoll? roll;

  final RollRequest? request;

  final List<ItemOffer> offers;

  final MessageEffects? effects;

  bool get isUser => role == 'user';

  factory OracleMessage.user({required String text, DiceRoll? roll}) {
    return OracleMessage(
      id: '',
      role: 'user',
      text: text,
      model: '',
      latencyMs: 0,
      roll: roll,
    );
  }

  factory OracleMessage.model({
    required String text,
    required String model,
    required int latencyMs,
    RollRequest? request,
    List<ItemOffer> offers = const [],
    MessageEffects? effects,
  }) {
    return OracleMessage(
      id: '',
      role: 'model',
      text: text,
      model: model,
      latencyMs: latencyMs,
      request: request,
      offers: offers,
      effects: effects,
    );
  }

  // Lê a mensagem do Firestore
  factory OracleMessage.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final roll = data['roll'];
    final request = data['request'];
    final offers = data['offers'];
    final effects = data['effects'];

    return OracleMessage(
      id: doc.id,
      role: data['role'] as String? ?? 'model',
      text: data['text'] as String? ?? '',
      model: data['model'] as String? ?? '',
      latencyMs: (data['latencyMs'] as num?)?.toInt() ?? 0,
      roll: roll is Map
          ? DiceRoll.fromMap(Map<String, dynamic>.from(roll))
          : null,
      request: request is Map
          ? RollRequest.fromMap(Map<String, dynamic>.from(request))
          : null,
      offers: offers is List
          ? [
              for (final offer in offers)
                if (offer is Map)
                  ItemOffer.fromMap(Map<String, dynamic>.from(offer)),
            ]
          : const [],
      effects: effects is Map
          ? MessageEffects.fromMap(Map<String, dynamic>.from(effects))
          : null,
    );
  }

  Map<String, dynamic> toCreateMap() => {
        'role': role,
        'text': text,
        'model': model,
        'latencyMs': latencyMs,
        'createdAt': FieldValue.serverTimestamp(),
        if (roll != null) 'roll': roll!.toMap(),
        if (request != null) 'request': request!.toMap(),
        if (offers.isNotEmpty)
          'offers': [for (final offer in offers) offer.toMap()],
        if (effects != null && !effects!.isEmpty) 'effects': effects!.toMap(),
      };
}
