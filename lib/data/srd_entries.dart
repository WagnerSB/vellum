class SrdEntry {
  const SrdEntry({
    required this.tagline,
    required this.description,
    this.traits = const [],
  });

  final String tagline;

  final String description;

  final List<String> traits;
}

const _fallback = SrdEntry(
  tagline: 'Verbete ainda não escrito.',
  description: 'O catálogo conhece esta opção, mas o texto de apresentação ainda não foi escrito.',
);

const ancestryEntries = <String, SrdEntry>{
  'dragonborn': SrdEntry(
    tagline: 'Sangue de dragão, sopro e orgulho.',
    description: 'Descendentes de dragões, carregam escamas, um sopro '
        'elemental e a memória de um clã antigo. Costumam medir as palavras '
        'com o mesmo cuidado com que medem uma dívida.',
    traits: [
      'Sopro elemental',
      'Resistência ao tipo do dragão',
      'Visão no escuro',
    ],
  ),
  'dwarf': SrdEntry(
    tagline: 'Teimosia de pedra e mãos de ferreiro.',
    description: 'Povo das montanhas e das forjas, conhecido pela resistência '
        'e pela memória longa. Enxerga no escuro e não se abala fácil com '
        'veneno ou com promessas vazias.',
    traits: [
      'Visão no escuro',
      'Resistência a veneno',
      'Treinamento em ferramentas',
    ],
  ),
  'elf': SrdEntry(
    tagline: 'Graça antiga e sentidos aguçados.',
    description: 'Vivem séculos e olham o mundo com a paciência de quem já '
        'viu muita coisa. Ágeis, perceptivos e difíceis de encantar.',
    traits: [
      'Visão no escuro',
      'Percepção afiada',
      'Resistência a encantamento',
      'Transe em vez de sono',
    ],
  ),
  'gnome': SrdEntry(
    tagline: 'Curiosidade do tamanho de uma engrenagem.',
    description: 'Inventores e estudiosos pequenos, de mente rápida. Gostam '
        'de ilusões, engenhocas e perguntas que ninguém sabe responder.',
    traits: [
      'Visão no escuro',
      'Resistência a magia',
      'Mente inquieta',
    ],
  ),
  'half-elf': SrdEntry(
    tagline: 'Dois mundos, nenhum lar único.',
    description: 'Herdeiros de humanos e elfos, transitam entre os dois povos '
        'com facilidade. Versáteis e atentos, raramente passam despercebidos '
        'por muito tempo.',
    traits: [
      'Visão no escuro',
      'Resistência a encantamento',
      'Duas perícias à escolha',
    ],
  ),
  'half-orc': SrdEntry(
    tagline: 'Força bruta com teimosia de sobrevivente.',
    description: 'Crescem entre a desconfiança e a própria força. Quando o '
        'golpe deveria derrubá-los, ainda ficam de pé.',
    traits: [
      'Visão no escuro',
      'Ameaça brutal',
      'Resistência implacável',
    ],
  ),
  'halfling': SrdEntry(
    tagline: 'Pequenos, sortudos, difíceis de acertar.',
    description: 'Povo de aldeias tranquilas e pés ligeiros. Sobrevivem menos '
        'por força e mais por sorte, discrição e uma coragem que ninguém '
        'espera de alguém tão baixo.',
    traits: [
      'Sorte',
      'Coragem contra medo',
      'Passa por criaturas maiores',
    ],
  ),
  'human': SrdEntry(
    tagline: 'Versatilidade sem desculpas.',
    description: 'Sem dons excepcionais, os humanos compensam com adaptação. '
        'Aprenderam a ser bons em quase tudo e a mudar de plano quando o '
        'primeiro não funciona.',
    traits: [
      '+1 em todos os atributos',
      'Deslocamento 9 m',
    ],
  ),
  'tiefling': SrdEntry(
    tagline: 'Um pacto antigo escrito no sangue.',
    description: 'Descendentes de linhagens infernais, carregam chifres, '
        'cauda e uma marca difícil de esconder. O fogo os respeita mais do '
        'que deveria.',
    traits: [
      'Visão no escuro',
      'Resistência a fogo',
      'Magias inatas',
    ],
  ),
};

const classEntries = <String, SrdEntry>{
  'barbarian': SrdEntry(
    tagline: 'Fúria antes de estratégia.',
    description: 'Um combatente de instinto, que troca armadura pesada por '
        'resistência e golpes violentos. Quanto mais ferido, mais perigoso.',
    traits: [
      'Dado de vida d12',
      'Fúria',
      'Defesa sem armadura',
      'Salvaguardas FOR e CON',
    ],
  ),
  'bard': SrdEntry(
    tagline: 'Magia, lábia e uma boa história.',
    description: 'Conjurador versátil que inspira aliados e desmonta inimigos '
        'com palavras. Sabe um pouco de tudo e transforma isso em vantagem.',
    traits: [
      'Dado de vida d8',
      'Inspiração barda',
      'Magias de CAR',
      'Salvaguardas DES e CAR',
    ],
  ),
  'cleric': SrdEntry(
    tagline: 'A vontade de um deus em armadura.',
    description: 'Canaliza poder divino para curar, proteger ou punir. Escolhe '
        'um domínio que define o tom da fé.',
    traits: [
      'Dado de vida d8',
      'Magias de SAB',
      'Armaduras médias e escudos',
      'Salvaguardas SAB e CAR',
    ],
  ),
  'druid': SrdEntry(
    tagline: 'A natureza responde quando você chama.',
    description: 'Guardião dos ciclos naturais, muda de forma e comanda o '
        'clima. Prefere manter metal morto longe do corpo.',
    traits: [
      'Dado de vida d8',
      'Magias de SAB',
      'Forma selvagem',
      'Salvaguardas INT e SAB',
    ],
  ),
  'fighter': SrdEntry(
    tagline: 'A guerra como ofício.',
    description: 'Domina todas as armas e armaduras e transforma disciplina em '
        'golpes extras. Cabe em qualquer formação.',
    traits: [
      'Dado de vida d10',
      'Todas as armaduras e armas',
      'Ação adicional',
      'Salvaguardas FOR e CON',
    ],
  ),
  'monk': SrdEntry(
    tagline: 'O corpo é a arma.',
    description: 'Treina disciplina e respiração para golpear com mãos, pés e '
        'ki. Dispensa armadura e corre mais rápido do que parece.',
    traits: [
      'Dado de vida d8',
      'Artes marciais',
      'Ki',
      'Defesa sem armadura',
      'Salvaguardas FOR e DES',
    ],
  ),
  'paladin': SrdEntry(
    tagline: 'Um juramento que pesa mais que a espada.',
    description: 'Guerreiro sagrado que combina armadura, cura e golpes '
        'divinos. A força vem do juramento, não do deus.',
    traits: [
      'Dado de vida d10',
      'Imposição de mãos',
      'Destruição divina',
      'Salvaguardas SAB e CAR',
    ],
  ),
  'ranger': SrdEntry(
    tagline: 'Caçador de fronteiras.',
    description: 'Sobrevive longe das cidades, rastreia presas e protege o '
        'grupo com arco e magia natural.',
    traits: [
      'Dado de vida d10',
      'Inimigo predileto',
      'Explorador nato',
      'Magias de SAB',
    ],
  ),
  'rogue': SrdEntry(
    tagline: 'O golpe que ninguém viu.',
    description: 'Especialista em precisão, furtividade e perícias. Não vence '
        'pela força, e sim por saber onde acertar.',
    traits: [
      'Dado de vida d8',
      'Ataque furtivo',
      'Especialização',
      'Salvaguardas DES e INT',
    ],
  ),
  'sorcerer': SrdEntry(
    tagline: 'A magia nasce com você.',
    description: 'Conjurador de poder inato, molda a própria magia com pontos '
        'de feitiçaria. Não estuda: sente.',
    traits: [
      'Dado de vida d6',
      'Magias de CAR',
      'Pontos de feitiçaria',
      'Salvaguardas CON e CAR',
    ],
  ),
  'warlock': SrdEntry(
    tagline: 'Um pacto cobra o preço.',
    description: 'Recebe poder de um patrono e o usa com invocações e magias '
        'recuperadas em descansos curtos. Cada favor tem um custo.',
    traits: [
      'Dado de vida d8',
      'Magias de CAR',
      'Invocações místicas',
      'Salvaguardas SAB e CAR',
    ],
  ),
  'wizard': SrdEntry(
    tagline: 'O mundo cabe num grimório.',
    description: 'Estudioso da magia, prepara o dia como quem afia '
        'ferramentas. Frágil de perto, devastador à distância.',
    traits: [
      'Dado de vida d6',
      'Magias de INT',
      'Grimório',
      'Salvaguardas INT e SAB',
    ],
  ),
};

// Busca o verbete de uma ascendência ou classe
abstract final class SrdEntries {
  static SrdEntry ancestry(String id) => ancestryEntries[id] ?? _fallback;

  static SrdEntry dndClass(String id) => classEntries[id] ?? _fallback;
}
