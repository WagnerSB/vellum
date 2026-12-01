// Os seis atributos
enum Ability {
  str('str', 'FOR', 'Força'),
  dex('dex', 'DES', 'Destreza'),
  con('con', 'CON', 'Constituição'),
  intelligence('intelligence', 'INT', 'Inteligência'),
  wis('wis', 'SAB', 'Sabedoria'),
  cha('cha', 'CAR', 'Carisma');

  const Ability(this.id, this.code, this.label);

  final String id;

  final String code;
  final String label;

  // Acha um atributo pelo código
  static Ability? fromCode(String? code) {
    if (code == null) return null;
    final upper = code.trim().toUpperCase();
    for (final ability in values) {
      if (ability.code == upper) return ability;
    }
    return null;
  }
}

// Bônus de ascendência à escolha
class BonusChoice {
  const BonusChoice({
    required this.choose,
    required this.bonus,
    required this.from,
  });

  final int choose;
  final int bonus;
  final List<Ability> from;
}

// Um povo jogável
class Ancestry {
  const Ancestry({
    required this.id,
    required this.name,
    required this.speed,
    required this.bonuses,
    this.choice,
  });

  final String id;
  final String name;

  final int speed;
  final Map<Ability, int> bonuses;
  final BonusChoice? choice;

  String get bonusSummary {
    final parts = [
      for (final entry in bonuses.entries) '+${entry.value} ${entry.key.code}',
      if (choice != null) '+${choice!.bonus} em ${choice!.choose} à escolha',
    ];
    return parts.join(', ');
  }

  // Junta os bônus fixos e os escolhidos
  Map<Ability, int> bonusesWith(Set<Ability> picked) {
    final result = Map<Ability, int>.of(bonuses);
    final extra = choice;
    if (extra != null) {
      for (final ability in picked.take(extra.choose)) {
        if (extra.from.contains(ability)) {
          result[ability] = (result[ability] ?? 0) + extra.bonus;
        }
      }
    }
    return result;
  }
}

class DndClass {
  const DndClass({required this.id, required this.name, required this.hitDie});

  final String id;
  final String name;
  final int hitDie;
}

// Tabela de XP
class Progression {
  const Progression({required this.xp, required this.asiLevels});

  static const maxLevel = 20;

  static const asiPoints = 2;

  final List<int> xp;
  final List<int> asiLevels;

  int xpFor(int level) => xp[(level - 1).clamp(0, xp.length - 1)];

  int? xpForNext(int level) => level >= maxLevel ? null : xp[level];

  bool grantsAsi(int level) => asiLevels.contains(level);
}

const srdClasses = <DndClass>[
  DndClass(id: 'barbarian', name: 'Bárbaro', hitDie: 12),
  DndClass(id: 'bard', name: 'Bardo', hitDie: 8),
  DndClass(id: 'warlock', name: 'Bruxo', hitDie: 8),
  DndClass(id: 'cleric', name: 'Clérigo', hitDie: 8),
  DndClass(id: 'druid', name: 'Druida', hitDie: 8),
  DndClass(id: 'sorcerer', name: 'Feiticeiro', hitDie: 6),
  DndClass(id: 'fighter', name: 'Guerreiro', hitDie: 10),
  DndClass(id: 'rogue', name: 'Ladino', hitDie: 8),
  DndClass(id: 'wizard', name: 'Mago', hitDie: 6),
  DndClass(id: 'monk', name: 'Monge', hitDie: 8),
  DndClass(id: 'paladin', name: 'Paladino', hitDie: 10),
  DndClass(id: 'ranger', name: 'Patrulheiro', hitDie: 10),
];

const srdAncestries = <Ancestry>[
  Ancestry(
    id: 'dwarf',
    name: 'Anão',
    speed: 25,
    bonuses: {Ability.con: 2},
  ),
  Ancestry(
    id: 'dragonborn',
    name: 'Draconato',
    speed: 30,
    bonuses: {Ability.str: 2, Ability.cha: 1},
  ),
  Ancestry(
    id: 'elf',
    name: 'Elfo',
    speed: 30,
    bonuses: {Ability.dex: 2},
  ),
  Ancestry(
    id: 'gnome',
    name: 'Gnomo',
    speed: 25,
    bonuses: {Ability.intelligence: 2},
  ),
  Ancestry(
    id: 'halfling',
    name: 'Halfling',
    speed: 25,
    bonuses: {Ability.dex: 2},
  ),
  Ancestry(
    id: 'human',
    name: 'Humano',
    speed: 30,
    bonuses: {
      Ability.str: 1,
      Ability.dex: 1,
      Ability.con: 1,
      Ability.intelligence: 1,
      Ability.wis: 1,
      Ability.cha: 1,
    },
  ),
  Ancestry(
    id: 'half-elf',
    name: 'Meio-elfo',
    speed: 30,
    bonuses: {Ability.cha: 2},
    choice: BonusChoice(
      choose: 2,
      bonus: 1,
      from: [
        Ability.str,
        Ability.dex,
        Ability.con,
        Ability.intelligence,
        Ability.wis,
      ],
    ),
  ),
  Ancestry(
    id: 'half-orc',
    name: 'Meio-orc',
    speed: 30,
    bonuses: {Ability.str: 2, Ability.con: 1},
  ),
  Ancestry(
    id: 'tiefling',
    name: 'Tiefling',
    speed: 30,
    bonuses: {Ability.cha: 2, Ability.intelligence: 1},
  ),
];

const progression = Progression(
  xp: [
    0, 300, 900, 2700, 6500, 14000, 23000, 34000, 48000, 64000,
    85000, 100000, 120000, 140000, 165000, 195000, 225000, 265000,
    305000, 355000,
  ],
  asiLevels: [4, 8, 12, 16, 19],
);

// Cálculos do sistema
abstract final class Srd {
  // Modificador de atributo
  static int modifier(int score) => ((score - 10) / 2).floor();

  // Tira acentos
  static const _plain = {
    'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
    'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
    'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
    'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
    'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
    'ç': 'c', 'ñ': 'n',
  };

  // Nome minúsculo e sem acento
  static String foldName(String value) {
    final buffer = StringBuffer();
    for (final rune in value.toLowerCase().runes) {
      final char = String.fromCharCode(rune);
      buffer.write(_plain[char] ?? char);
    }
    return buffer.toString().trim();
  }

  // PV inicial
  static int startingHp({required int hitDie, required int con}) {
    final hp = hitDie + modifier(con);
    return hp < 1 ? 1 : hp;
  }

  // PV por nível
  static int levelUpHp({required int hitDie, required int con}) {
    final hp = hitDie ~/ 2 + 1 + modifier(con);
    return hp < 1 ? 1 : hp;
  }
}

// Compra de pontos
abstract final class PointBuy {
  static const budget = 27;
  static const min = 8;
  static const max = 15;

  static const _costs = {
    8: 0,
    9: 1,
    10: 2,
    11: 3,
    12: 4,
    13: 5,
    14: 7,
    15: 9,
  };

  static int cost(int score) => _costs[score.clamp(min, max)]!;

  static int spent(Iterable<int> scores) =>
      scores.fold(0, (total, score) => total + cost(score));

  static int remaining(Iterable<int> scores) => budget - spent(scores);

  static int stepUpCost(int score) =>
      score >= max ? 0 : cost(score + 1) - cost(score);

  static bool canIncrease(int score, int remainingPoints) =>
      score < max && stepUpCost(score) <= remainingPoints;

  static bool canDecrease(int score) => score > min;
}
