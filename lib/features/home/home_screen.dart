// lib/features/home/home_screen.dart

import 'package:app_cliente/core/services/firestore_service.dart';
import 'package:app_cliente/core/services/user_service.dart';
import 'package:app_cliente/core/widgets/app_drawer.dart';
import 'package:app_cliente/core/widgets/empty_state_widget.dart';
import 'package:app_cliente/core/widgets/restaurant_card_skeleton.dart';
import 'package:app_cliente/features/cart/cart_screen.dart';
import 'package:app_cliente/providers/cart_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:app_cliente/features/restaurant/restaurant_screen.dart';
import 'package:provider/provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedCuisine;

  final List<String> _cuisineFilters = [
    'Pizza',
    'Hambúrguer',
    'Japonesa',
    'Italiana',
  ];

  final _userService = UserService();
  final _firestoreService = FirestoreService();

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const AppDrawer(),
      appBar: AppBar(
        title: const Text('Restaurantes Abertos'), // Título atualizado
        actions: [
          Consumer<CartProvider>(
            builder: (context, cart, child) => Badge(
              label: Text(cart.itemCount.toString()),
              isLabelVisible: cart.itemCount > 0,
              child: child,
            ),
            child: IconButton(
              icon: const Icon(Icons.shopping_cart),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const CartScreen()),
                );
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    labelText: 'Buscar por nome...',
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: _cuisineFilters.map((cuisine) {
                      final isSelected = _selectedCuisine == cuisine;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: ChoiceChip(
                          label: Text(cuisine),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCuisine = selected ? cuisine : null;
                            });
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<DocumentSnapshot>(
              stream: _userService.userStream,
              builder: (context, userSnapshot) {
                final favoriteIds =
                    userSnapshot.hasData && userSnapshot.data!.exists
                    ? List<String>.from(
                        (userSnapshot.data!.data()
                                as Map<
                                  String,
                                  dynamic
                                >)['favoriteRestaurants'] ??
                            [],
                      )
                    : <String>[];

                return StreamBuilder<QuerySnapshot>(
                  // ALTERAÇÃO PRINCIPAL: Usando o novo método para buscar apenas restaurantes abertos.
                  stream: _firestoreService.getOpenRestaurantsStream(),
                  builder: (context, restaurantSnapshot) {
                    if (restaurantSnapshot.connectionState ==
                        ConnectionState.waiting) {
                      return ListView.builder(
                        itemCount: 5,
                        itemBuilder: (context, index) =>
                            const RestaurantCardSkeleton(),
                      );
                    }
                    if (restaurantSnapshot.hasError) {
                      return const EmptyStateWidget(
                        icon: Icons.error_outline,
                        title: 'Oops!',
                        message:
                            'Ocorreu um erro ao buscar os restaurantes. Tente novamente mais tarde.',
                      );
                    }
                    if (!restaurantSnapshot.hasData ||
                        restaurantSnapshot.data!.docs.isEmpty) {
                      return const EmptyStateWidget(
                        icon: Icons.storefront_outlined,
                        title:
                            'Nenhum Restaurante Aberto', // Mensagem atualizada
                        message:
                            'Parece que não há restaurantes abertos no momento.',
                      );
                    }

                    // A lógica de filtro por nome e cozinha continua a mesma
                    final restaurants = restaurantSnapshot.data!.docs.where((
                      doc,
                    ) {
                      final data = doc.data() as Map<String, dynamic>;
                      final nameMatches = data['name']
                          .toString()
                          .toLowerCase()
                          .contains(_searchQuery.toLowerCase());
                      final cuisineMatches =
                          _selectedCuisine == null ||
                          data['cuisine'] == _selectedCuisine;
                      return nameMatches && cuisineMatches;
                    }).toList();

                    if (restaurants.isEmpty) {
                      return const EmptyStateWidget(
                        icon: Icons.search_off,
                        title: 'Nenhum Resultado',
                        message:
                            'Não encontramos nenhum restaurante aberto para sua busca ou filtro.',
                      );
                    }

                    return ListView.builder(
                      itemCount: restaurants.length,
                      itemBuilder: (context, index) {
                        final restaurant = restaurants[index];
                        final restaurantData =
                            restaurant.data() as Map<String, dynamic>;
                        final isFavorite = favoriteIds.contains(restaurant.id);

                        return InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => RestaurantScreen(
                                  restaurantId: restaurant.id,
                                ),
                              ),
                            );
                          },
                          child: Card(
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            elevation: 2,
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Image.network(
                                  restaurantData['imageUrl'] ?? '',
                                  height: 180,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      height: 180,
                                      color: Colors.grey[200],
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.storefront,
                                            color: Colors.grey[400],
                                            size: 60,
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'Imagem indisponível',
                                            style: TextStyle(
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    12,
                                    12,
                                    4,
                                    12,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              restaurantData['name'] ??
                                                  'Nome Indisponível',
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              restaurantData['cuisine'] ??
                                                  'Cozinha Indisponível',
                                              style: const TextStyle(
                                                color: Colors.grey,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.amber,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.star,
                                                  color: Colors.white,
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  (restaurantData['rating'] ??
                                                          0.0)
                                                      .toStringAsFixed(1),
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              isFavorite
                                                  ? Icons.favorite
                                                  : Icons.favorite_border,
                                              color: isFavorite
                                                  ? Colors.red
                                                  : Colors.grey,
                                            ),
                                            onPressed: () {
                                              _userService.toggleFavorite(
                                                restaurant.id,
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
