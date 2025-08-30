import 'package:app_cliente/core/services/firestore_service.dart';
import 'package:app_cliente/core/widgets/empty_state_widget.dart';
import 'package:app_cliente/providers/cart_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class RestaurantScreen extends StatelessWidget {
  final String restaurantId;

  const RestaurantScreen({super.key, required this.restaurantId});

  @override
  Widget build(BuildContext context) {
    // ADICIONADO: Imprime o ID que a tela recebeu para diagnóstico.
    print(
      "[RestaurantScreen] Tela aberta para o restaurantId: '$restaurantId'",
    );

    final firestoreService = FirestoreService();

    return Scaffold(
      body: FutureBuilder<DocumentSnapshot>(
        future: firestoreService.getRestaurantFuture(restaurantId),
        builder: (context, restaurantSnapshot) {
          if (restaurantSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!restaurantSnapshot.hasData || !restaurantSnapshot.data!.exists) {
            return const Center(child: Text('Restaurante não encontrado.'));
          }

          final restaurantData =
              restaurantSnapshot.data!.data() as Map<String, dynamic>;

          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 200.0,
                pinned: true,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(restaurantData['name'] ?? 'Restaurante'),
                  background: Image.network(
                    restaurantData['imageUrl'] ?? '',
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const Icon(Icons.storefront, size: 80),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        restaurantData['name'] ?? 'Nome Indisponível',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        restaurantData['cuisine'] ?? 'Cozinha Indisponível',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      Text(
                        'Cardápio',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              ),
              StreamBuilder<QuerySnapshot>(
                stream: firestoreService.getProductsStream(restaurantId),
                builder: (context, productSnapshot) {
                  if (productSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const SliverToBoxAdapter(
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (!productSnapshot.hasData ||
                      productSnapshot.data!.docs.isEmpty) {
                    return const SliverToBoxAdapter(
                      child: EmptyStateWidget(
                        icon: Icons.no_food,
                        title: 'Cardápio Vazio',
                        message:
                            'Este restaurante não possui itens disponíveis no momento.',
                      ),
                    );
                  }

                  final products = productSnapshot.data!.docs;

                  return SliverList(
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final product = products[index];
                      final productData =
                          product.data() as Map<String, dynamic>;

                      return ListTile(
                        title: Text(productData['name'] ?? 'Item'),
                        subtitle: Text(productData['description'] ?? ''),
                        trailing: Text(
                          'R\$ ${(productData['price'] as num).toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        onTap: () {
                          final cart = context.read<CartProvider>();
                          cart.addItem(
                            productId: product.id,
                            name: productData['name'],
                            price: productData['price'],
                            currentRestaurantId: restaurantId,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '${productData['name']} adicionado ao carrinho!',
                              ),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                      );
                    }, childCount: products.length),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
