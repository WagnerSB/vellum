import 'package:cloud_firestore/cloud_firestore.dart';

class InventoryItem {
  const InventoryItem({
    this.id = '',
    required this.name,
    this.qty = 1,
    this.weight = 0,
    this.description = '',
  });

  final String id;
  final String name;
  final int qty;
  final double weight;
  final String description;

  factory InventoryItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return InventoryItem(
      id: doc.id,
      name: data['name'] as String? ?? 'Item sem nome',
      qty: (data['qty'] as num?)?.toInt() ?? 0,
      weight: (data['weight'] as num?)?.toDouble() ?? 0,
      description: data['description'] as String? ?? '',
    );
  }

  Map<String, dynamic> toCreateMap() => {
        'name': name,
        'qty': qty,
        'weight': weight,
        'description': description,
        'createdAt': FieldValue.serverTimestamp(),
      };
}
