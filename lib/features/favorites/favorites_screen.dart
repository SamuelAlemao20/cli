// lib/features/favorites/favorites_screen.dart

import 'package:app_cliente/core/services/firestore_service.dart'; // IMPORTADO
import 'package:app_cliente/core/services/user_service.dart';
import 'package:app_cliente/features/restaurant/restaurant_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final userService = UserService();
    final firestoreService = FirestoreService(); // ADICIONADO

    return Scaffold(
      appBar: AppBar(title: const Text('Meus Favoritos')),
      body: StreamBuilder<DocumentSnapshot>(
        stream: userService.userStream,
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return const Center(
              child: Text('Você ainda não favoritou nenhum restaurante.'),
            );
          }

          final favoriteIds = List<String>.from(
            (userSnapshot.data!.data()
                    as Map<String, dynamic>)['favoriteRestaurants'] ??
                [],
          );

          return StreamBuilder<QuerySnapshot>(
            // CHAMADA AO SERVIÇO ATUALIZADA
            stream: firestoreService.getFavoriteRestaurantsStream(favoriteIds),
            builder: (context, restaurantSnapshot) {
              if (restaurantSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (!restaurantSnapshot.hasData ||
                  restaurantSnapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Text('Sua lista de favoritos está vazia.'),
                );
              }

              final restaurants = restaurantSnapshot.data!.docs;

              return ListView.builder(
                itemCount: restaurants.length,
                itemBuilder: (context, index) {
                  final restaurant = restaurants[index];
                  final restaurantData =
                      restaurant.data() as Map<String, dynamic>;

                  return InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              RestaurantScreen(restaurantId: restaurant.id),
                        ),
                      );
                    },
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: ListTile(
                        leading: Image.network(
                          restaurantData['imageUrl'] ?? '',
                          width: 80,
                          height: 80,
                          fit: BoxFit.cover,
                        ),
                        title: Text(restaurantData['name'] ?? ''),
                        subtitle: Text(restaurantData['cuisine'] ?? ''),
                        trailing: IconButton(
                          icon: const Icon(Icons.favorite, color: Colors.red),
                          onPressed: () {
                            userService.toggleFavorite(restaurant.id);
                          },
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
