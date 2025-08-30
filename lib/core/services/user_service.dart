// lib/core/services/user_service.dart

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Retorna um Stream com os dados do usuário em tempo real (incluindo favoritos)
  Stream<DocumentSnapshot> get userStream {
    final user = _auth.currentUser;
    if (user == null) {
      // Retorna um stream vazio se não houver usuário
      return const Stream.empty();
    }
    return _firestore.collection('users').doc(user.uid).snapshots();
  }

  // Alterna o status de favorito de um restaurante
  Future<void> toggleFavorite(String restaurantId) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final userRef = _firestore.collection('users').doc(user.uid);
    final userDoc = await userRef.get();

    if (userDoc.exists) {
      // Se o documento do usuário já existe
      final data = userDoc.data() as Map<String, dynamic>;
      List<String> favorites = List<String>.from(
        data['favoriteRestaurants'] ?? [],
      );

      if (favorites.contains(restaurantId)) {
        // Se já é favorito, remove da lista
        userRef.update({
          'favoriteRestaurants': FieldValue.arrayRemove([restaurantId]),
        });
      } else {
        // Se não é favorito, adiciona na lista
        userRef.update({
          'favoriteRestaurants': FieldValue.arrayUnion([restaurantId]),
        });
      }
    } else {
      // Se o documento do usuário não existe, cria o documento e adiciona o primeiro favorito
      userRef.set({
        'favoriteRestaurants': [restaurantId],
      });
    }
  }
}
