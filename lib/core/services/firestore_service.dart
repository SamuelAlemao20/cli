import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- RESTAURANTS ---
  Stream<QuerySnapshot> getOpenRestaurantsStream() {
    return _db
        .collection('restaurants')
        .where('isOpen', isEqualTo: true)
        .snapshots();
  }

  Future<DocumentSnapshot> getRestaurantFuture(String restaurantId) {
    return _db.collection('restaurants').doc(restaurantId).get();
  }

  Stream<QuerySnapshot> getFavoriteRestaurantsStream(List<String> favoriteIds) {
    if (favoriteIds.isEmpty) {
      return const Stream.empty();
    }
    return _db
        .collection('restaurants')
        .where(FieldPath.documentId, whereIn: favoriteIds)
        .snapshots();
  }

  // --- PRODUCTS / MENU ITEMS ---
  Stream<QuerySnapshot> getProductsStream(String restaurantId) {
    // A consulta original e correta foi restaurada.
    return _db
        .collection('menuItems')
        .where('restaurantId', isEqualTo: restaurantId)
        .where('isAvailable', isEqualTo: true) // Filtro reativado
        .snapshots();
  }

  // --- ORDERS ---
  Stream<QuerySnapshot> getOrdersStream(String userId) {
    return _db
        .collection('orders')
        .where('userId', isEqualTo: userId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }
}
