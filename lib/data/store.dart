import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/campaign.dart';
import '../models/character.dart';
import '../models/dice_roll.dart';
import '../models/inventory_item.dart';
import '../models/oracle_message.dart';

class VellumStore {
  FirebaseFirestore get _db => FirebaseFirestore.instance;
  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  CollectionReference<Map<String, dynamic>> get _campaigns =>
      _db.collection('users').doc(_uid).collection('campaigns');

  CollectionReference<Map<String, dynamic>> _sub(
    String campaignId,
    String name,
  ) {
    return _campaigns.doc(campaignId).collection(name);
  }

  Stream<List<Campaign>> watchCampaigns() {
    return _campaigns
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Campaign.fromDoc).toList());
  }

  Stream<Campaign?> watchCampaign(String id) {
    return _campaigns
        .doc(id)
        .snapshots()
        .map((doc) => doc.exists ? Campaign.fromDoc(doc) : null);
  }

  Future<String> createCampaign({
    required String title,
    required Character character,
  }) async {
    final ref = _campaigns.doc();
    await ref.set(Campaign.createMap(title: title, character: character));
    return ref.id;
  }

  Future<void> editCampaign(
    String id, {
    required String title,
    required String characterName,
  }) {
    return _campaigns.doc(id).set({
      'title': title.trim(),
      'character': {'name': characterName.trim()},
    }, SetOptions(merge: true));
  }

  Future<void> saveCharacter(String id, Character character) {
    return _campaigns.doc(id).set({
      'character': character.toMap(),
    }, SetOptions(merge: true));
  }

  // Apaga a campanha e as subcoleções
  Future<void> deleteCampaign(String id) async {
    final doc = _campaigns.doc(id);
    await _deleteCollection(doc.collection('items'));
    await _deleteCollection(doc.collection('messages'));
    await doc.delete();
  }

  // Apaga a coleção em lotes
  Future<void> _deleteCollection(
    CollectionReference<Map<String, dynamic>> collection,
  ) async {
    while (true) {
      final snapshot = await collection.limit(200).get();
      if (snapshot.docs.isEmpty) return;

      final batch = _db.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();

      if (snapshot.docs.length < 200) return;
    }
  }

  Stream<List<InventoryItem>> watchItems(String campaignId) {
    return _sub(campaignId, 'items')
        .orderBy('createdAt')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(InventoryItem.fromDoc).toList());
  }

  // Soma a quantidade se o item já existe
  Future<void> addItem(String campaignId, InventoryItem item) async {
    final collection = _sub(campaignId, 'items');
    final existing =
        await collection.where('name', isEqualTo: item.name).limit(1).get();

    if (existing.docs.isNotEmpty) {
      await existing.docs.first.reference.set({
        'qty': FieldValue.increment(item.qty),
      }, SetOptions(merge: true));
      return;
    }

    await collection.add(item.toCreateMap());
  }

  Future<void> consumeItem(String campaignId, InventoryItem item) {
    if (item.qty <= 1) return deleteItem(campaignId, item.id);

    return _sub(campaignId, 'items').doc(item.id).set({
      'qty': item.qty - 1,
    }, SetOptions(merge: true));
  }

  Future<void> deleteItem(String campaignId, String itemId) {
    return _sub(campaignId, 'items').doc(itemId).delete();
  }

  Stream<List<OracleMessage>> watchMessages(String campaignId) {
    return _sub(campaignId, 'messages')
        .orderBy('createdAt')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(OracleMessage.fromDoc).toList());
  }

  Future<void> addMessage(String campaignId, OracleMessage message) {
    return _sub(campaignId, 'messages').add(message.toCreateMap());
  }

  // Guarda o resultado na mensagem
  Future<void> saveRoll(
    String campaignId,
    String messageId,
    RollRequest request,
  ) {
    return _sub(campaignId, 'messages').doc(messageId).update({
      'request': request.toMap(),
    });
  }

  Future<void> saveOffers(
    String campaignId,
    String messageId,
    List<ItemOffer> offers,
  ) {
    return _sub(campaignId, 'messages').doc(messageId).update({
      'offers': [for (final offer in offers) offer.toMap()],
    });
  }
}
