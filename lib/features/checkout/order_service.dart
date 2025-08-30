// lib/features/checkout/order_service.dart

import 'package:app_cliente/providers/cart_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class OrderDetails {
  final String orderType;
  final String? street;
  final String? number;
  final String? neighborhood;
  final double deliveryFee;
  final String paymentMethod;
  final String? changeInfo;

  OrderDetails({
    required this.orderType,
    required this.deliveryFee,
    required this.paymentMethod,
    this.street,
    this.number,
    this.neighborhood,
    this.changeInfo,
  });
}

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<bool> placeOrder(CartProvider cart, OrderDetails details) async {
    final user = _auth.currentUser;
    // Verifica se o carrinho tem um restaurante associado
    if (user == null || cart.items.isEmpty || cart.restaurantId == null) {
      return false;
    }

    try {
      final orderItems = cart.items.values.map((item) {
        return {
          'productId': item.id,
          'name': item.name,
          'quantity': item.quantity,
          'price': item.price,
        };
      }).toList();

      final finalTotal = cart.totalAmount + details.deliveryFee;

      // Adiciona o campo 'restaurantId' ao documento do pedido
      await _firestore.collection('orders').add({
        'userId': user.uid,
        'restaurantId': cart.restaurantId, // INCLUÍDO AQUI
        'items': orderItems,
        'subtotal': cart.totalAmount,
        'deliveryFee': details.deliveryFee,
        'totalAmount': finalTotal,
        'orderType': details.orderType,
        'deliveryAddress': details.orderType == 'entrega'
            ? {
                'street': details.street,
                'number': details.number,
                'neighborhood': details.neighborhood,
              }
            : null,
        'payment': {
          'method': details.paymentMethod,
          'changeInfo': details.changeInfo,
        },
        'status': 'pendente',
        'timestamp': FieldValue.serverTimestamp(),
      });

      return true;
    } catch (e) {
      print('Erro ao finalizar o pedido: $e');
      return false;
    }
  }
}
