import 'package:cloud_firestore/cloud_firestore.dart';

import 'character.dart';

class Campaign {
  const Campaign({
    required this.id,
    required this.title,
    required this.character,
  });

  final String id;
  final String title;
  final Character character;

  static String defaultTitle(String characterName) =>
      'A jornada de ${characterName.trim()}';

  factory Campaign.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    final character = data['character'];

    return Campaign(
      id: doc.id,
      title: data['title'] as String? ?? 'Campanha sem nome',
      character: Character.fromMap(
        character is Map ? Map<String, dynamic>.from(character) : const {},
      ),
    );
  }

  static Map<String, dynamic> createMap({
    required String title,
    required Character character,
  }) {
    final trimmed = title.trim();
    return {
      'title': trimmed.isEmpty ? defaultTitle(character.name) : trimmed,
      'character': character.toMap(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
