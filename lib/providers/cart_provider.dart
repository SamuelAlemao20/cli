// lib/providers/cart_provider.dart
import 'package:app_cliente/core/models/cart_item.dart';
import 'package:flutter/foundation.dart';

class CartProvider with ChangeNotifier {
  Map<String, CartItem> _items = {};
  String? _restaurantId; // 1. Armazena o ID do restaurante do pedido atual

  Map<String, CartItem> get items => {..._items};
  String? get restaurantId => _restaurantId;

  int get itemCount => _items.length;

  double get totalAmount {
    var total = 0.0;
    _items.forEach((key, cartItem) {
      total += cartItem.price * cartItem.quantity;
    });
    return total;
  }

  // 2. Método addItem agora verifica o restaurante
  // Retorna uma String de erro se a regra for violada, ou null se for sucesso.
  String? addItem({
    required String productId,
    required String name,
    required double price,
    required String currentRestaurantId,
  }) {
    // Se o carrinho está vazio, define o restaurante do pedido
    if (_restaurantId == null) {
      _restaurantId = currentRestaurantId;
    }
    // Se o item é de um restaurante diferente, retorna um erro
    else if (_restaurantId != currentRestaurantId) {
      return 'Você só pode adicionar itens de um restaurante por vez. Limpe o carrinho para começar um novo pedido.';
    }

    if (_items.containsKey(productId)) {
      _items.update(
        productId,
        (existingItem) => CartItem(
          id: existingItem.id,
          name: existingItem.name,
          price: existingItem.price,
          quantity: existingItem.quantity + 1,
        ),
      );
    } else {
      _items.putIfAbsent(
        productId,
        () => CartItem(id: productId, name: name, price: price),
      );
    }
    notifyListeners();
    return null; // Sucesso
  }

  void removeItem(String productId) {
    _items.remove(productId);
    // Se o carrinho ficar vazio, reseta o ID do restaurante
    if (_items.isEmpty) {
      _restaurantId = null;
    }
    notifyListeners();
  }

  void clear() {
    _items = {};
    _restaurantId = null; // Reseta o ID do restaurante
    notifyListeners();
  }
}
