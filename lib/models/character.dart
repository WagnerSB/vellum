import '../data/srd.dart';

// Resultado de ganhar XP
class XpGain {
  const XpGain(this.character, this.levelsGained);

  final Character character;
  final int levelsGained;

  bool get leveledUp => levelsGained > 0;
}

// A ficha do personagem
class Character {
  const Character({
    required this.name,
    required this.ancestryId,
    required this.ancestry,
    required this.classId,
    required this.className,
    required this.hitDie,
    required this.hp,
    required this.maxHp,
    required this.str,
    required this.dex,
    required this.con,
    required this.intelligence,
    required this.wis,
    required this.cha,
    this.level = 1,
    this.xp = 0,
    this.pendingAsi = 0,
    this.racialBonuses = const {},
  });

  final String name;
  final String ancestryId;
  final String ancestry;
  final String classId;
  final String className;
  final int level;

  final int xp;

  final int pendingAsi;

  final int hitDie;
  final int hp;
  final int maxHp;

  final int str;
  final int dex;
  final int con;
  final int intelligence;
  final int wis;
  final int cha;

  final Map<String, int> racialBonuses;

  // Teto de atributo
  static const abilityCap = 20;

  // Cria a ficha com os bônus da ascendência
  factory Character.create({
    required String name,
    required Ancestry ancestry,
    required DndClass dndClass,
    required Map<Ability, int> baseScores,
    Set<Ability> picks = const {},
  }) {
    final bonuses = ancestry.bonusesWith(picks);
    int finalScore(Ability ability) =>
        (baseScores[ability] ?? PointBuy.min) + (bonuses[ability] ?? 0);

    final con = finalScore(Ability.con);
    final hp = Srd.startingHp(hitDie: dndClass.hitDie, con: con);

    return Character(
      name: name.trim(),
      ancestryId: ancestry.id,
      ancestry: ancestry.name,
      classId: dndClass.id,
      className: dndClass.name,
      hitDie: dndClass.hitDie,
      hp: hp,
      maxHp: hp,
      str: finalScore(Ability.str),
      dex: finalScore(Ability.dex),
      con: con,
      intelligence: finalScore(Ability.intelligence),
      wis: finalScore(Ability.wis),
      cha: finalScore(Ability.cha),
      racialBonuses: {
        for (final entry in bonuses.entries) entry.key.id: entry.value,
      },
    );
  }

  // Lê a ficha do Firestore
  factory Character.fromMap(Map<String, dynamic> map) {
    int number(String key, int fallback) =>
        (map[key] as num?)?.toInt() ?? fallback;

    final bonuses = map['racialBonuses'];

    return Character(
      name: map['name'] as String? ?? 'Sem nome',
      ancestryId: map['ancestryId'] as String? ?? '',
      ancestry: map['ancestry'] as String? ?? '',
      classId: map['classId'] as String? ?? '',
      className: map['className'] as String? ?? '',
      level: number('level', 1),
      xp: number('xp', 0),
      pendingAsi: number('pendingAsi', 0),
      hitDie: number('hitDie', 8),
      hp: number('hp', 0),
      maxHp: number('maxHp', 0),
      str: number('str', 10),
      dex: number('dex', 10),
      con: number('con', 10),
      intelligence: number('intelligence', 10),
      wis: number('wis', 10),
      cha: number('cha', 10),
      racialBonuses: bonuses is Map
          ? {
              for (final entry in bonuses.entries)
                entry.key as String: (entry.value as num).toInt(),
            }
          : const {},
    );
  }

  Map<String, dynamic> toMap() => {
        'name': name,
        'ancestryId': ancestryId,
        'ancestry': ancestry,
        'classId': classId,
        'className': className,
        'level': level,
        'xp': xp,
        'pendingAsi': pendingAsi,
        'hitDie': hitDie,
        'hp': hp,
        'maxHp': maxHp,
        'str': str,
        'dex': dex,
        'con': con,
        'intelligence': intelligence,
        'wis': wis,
        'cha': cha,
        'racialBonuses': racialBonuses,
      };

  Character copyWith({
    int? level,
    int? xp,
    int? pendingAsi,
    int? hp,
    int? maxHp,
    int? str,
    int? dex,
    int? con,
    int? intelligence,
    int? wis,
    int? cha,
  }) {
    return Character(
      name: name,
      ancestryId: ancestryId,
      ancestry: ancestry,
      classId: classId,
      className: className,
      hitDie: hitDie,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      pendingAsi: pendingAsi ?? this.pendingAsi,
      hp: hp ?? this.hp,
      maxHp: maxHp ?? this.maxHp,
      str: str ?? this.str,
      dex: dex ?? this.dex,
      con: con ?? this.con,
      intelligence: intelligence ?? this.intelligence,
      wis: wis ?? this.wis,
      cha: cha ?? this.cha,
      racialBonuses: racialBonuses,
    );
  }

  int score(Ability ability) => switch (ability) {
        Ability.str => str,
        Ability.dex => dex,
        Ability.con => con,
        Ability.intelligence => intelligence,
        Ability.wis => wis,
        Ability.cha => cha,
      };

  Character _withScore(Ability ability, int value) => switch (ability) {
        Ability.str => copyWith(str: value),
        Ability.dex => copyWith(dex: value),
        Ability.con => copyWith(con: value),
        Ability.intelligence => copyWith(intelligence: value),
        Ability.wis => copyWith(wis: value),
        Ability.cha => copyWith(cha: value),
      };

  static int modifier(int score) => Srd.modifier(score);

  int modifierOf(Ability ability) => modifier(score(ability));

  String get subtitle => '$ancestry · $className · nível $level';

  bool get isDown => hp <= 0;

  // Dano ou cura entre 0 e o máximo
  Character applyHp(int delta) {
    return copyWith(hp: (hp + delta).clamp(0, maxHp));
  }

  // Soma XP e sobe de nível
  XpGain gainXp(int amount, Progression progression) {
    var current = level;
    var newMaxHp = maxHp;
    var newHp = hp;
    var pending = pendingAsi;
    final newXp = xp + amount;

    while (current < Progression.maxLevel &&
        newXp >= progression.xpFor(current + 1)) {
      current++;
      final gain = Srd.levelUpHp(hitDie: hitDie, con: con);
      newMaxHp += gain;
      if (newHp > 0) newHp += gain;
      if (progression.grantsAsi(current)) pending += Progression.asiPoints;
    }

    return XpGain(
      copyWith(
        level: current,
        xp: newXp,
        maxHp: newMaxHp,
        hp: newHp,
        pendingAsi: pending,
      ),
      current - level,
    );
  }

  // Gasta os pontos de melhoria
  Character withAbilityIncreases(Map<Ability, int> increases) {
    final total = increases.values.fold(0, (sum, value) => sum + value);
    assert(total <= pendingAsi, 'mais pontos do que o disponível');

    var next = this;
    var spent = 0;
    for (final entry in increases.entries) {
      if (entry.value <= 0) continue;
      final capped = (score(entry.key) + entry.value).clamp(0, abilityCap);
      spent += capped - score(entry.key);
      next = next._withScore(entry.key, capped);
    }

    // Aumento de CON vale para todos os níveis
    final conDelta = next.modifierOf(Ability.con) - modifierOf(Ability.con);
    final bonusHp = conDelta * level;

    return next.copyWith(
      pendingAsi: (pendingAsi - spent).clamp(0, pendingAsi),
      maxHp: maxHp + bonusHp,
      hp: hp > 0 ? hp + bonusHp : hp,
    );
  }

  // Ficha em texto para o prompt
  String toPromptContext({int? nextLevelXp}) {
    final attributes = Ability.values
        .map((ability) => '${ability.code} ${score(ability)}')
        .join(', ');

    final progress = nextLevelXp != null
        ? 'XP: $xp (próximo nível em $nextLevelXp).'
        : level >= Progression.maxLevel
            ? 'XP: $xp (nível máximo).'
            : 'XP: $xp.';

    return 'Personagem: $name, $ancestry, $className, nível $level.\n'
        'PV: $hp/$maxHp${isDown ? ' (inconsciente)' : ''}.\n'
        '$progress\n'
        'Atributos: $attributes.\n';
  }
}
