// lib/features/orders/my_orders_screen.dart

import 'package:app_cliente/core/services/firestore_service.dart'; // 1. IMPORTAMOS O NOVO SERVIÇO
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  // Função para obter um widget (Chip) estilizado com base no status do pedido
  Widget _getStatusChip(String status) {
    Color color;
    IconData icon;
    switch (status.toLowerCase()) {
      case 'em preparo':
        color = Colors.orange;
        icon = Icons.kitchen;
        break;
      case 'a caminho':
        color = Colors.blue;
        icon = Icons.delivery_dining;
        break;
      case 'entregue':
        color = Colors.green;
        icon = Icons.check_circle;
        break;
      default: // pendente
        color = Colors.grey;
        icon = Icons.receipt_long;
    }
    return Chip(
      avatar: Icon(icon, color: Colors.white, size: 16),
      label: Text(
        status.toUpperCase(),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
      backgroundColor: color,
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    // 2. CRIAMOS UMA INSTÂNCIA DO SERVIÇO
    final firestoreService = FirestoreService();

    if (userId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Meus Pedidos')),
        body: const Center(
          child: Text('Usuário não encontrado. Faça login novamente.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Meus Pedidos')),
      body: StreamBuilder<QuerySnapshot>(
        // 3. USAMOS O MÉTODO DO SERVIÇO PARA OBTER OS DADOS
        // A lógica da consulta agora está centralizada no FirestoreService.
        stream: firestoreService.getOrdersStream(userId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(
              child: Text('Você ainda não fez nenhum pedido.'),
            );
          }
          if (snapshot.hasError) {
            print(snapshot.error); // Ajuda a depurar
            return const Center(child: Text('Erro ao carregar os pedidos.'));
          }

          final orders = snapshot.data!.docs;

          return ListView.builder(
            itemCount: orders.length,
            itemBuilder: (context, index) {
              final orderData = orders[index].data() as Map<String, dynamic>;
              final items = (orderData['items'] as List)
                  .cast<Map<String, dynamic>>();
              final timestamp = orderData['timestamp'] as Timestamp?;
              final date = timestamp?.toDate();
              final formattedDate = date != null
                  ? DateFormat('dd/MM/yyyy \'às\' HH:mm').format(date)
                  : 'Data indisponível';
              final orderType = orderData['orderType'] ?? 'entrega';

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ExpansionTile(
                  title: Text('Pedido de $formattedDate'),
                  subtitle: Text(
                    'Total: R\$ ${(orderData['totalAmount'] ?? 0.0).toStringAsFixed(2)}',
                  ),
                  children: [
                    // Lista de itens dentro do pedido
                    ...items.map((item) {
                      return ListTile(
                        title: Text(item['name'] ?? 'Item'),
                        subtitle: Text('Qtd: ${item['quantity']}'),
                        trailing: Text(
                          'R\$ ${(item['price'] ?? 0.0).toStringAsFixed(2)}',
                        ),
                      );
                    }),
                    // Detalhes do status, tipo e endereço
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _getStatusChip(orderData['status'] ?? 'pendente'),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Icon(
                                  orderType == 'entrega'
                                      ? Icons.home_outlined
                                      : Icons.storefront_outlined,
                                  size: 18,
                                  color: Colors.grey[700],
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  orderType == 'entrega'
                                      ? 'Entrega em:'
                                      : 'Retirada no local',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            if (orderType == 'entrega' &&
                                orderData['deliveryAddress'] != null)
                              Padding(
                                padding: const EdgeInsets.only(
                                  left: 26.0,
                                  top: 4.0,
                                ),
                                child: Text(
                                  '${orderData['deliveryAddress']['street'] ?? ''}, ${orderData['deliveryAddress']['number'] ?? ''}',
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
