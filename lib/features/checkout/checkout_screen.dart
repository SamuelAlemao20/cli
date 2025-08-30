// lib/features/checkout/checkout_screen.dart

import 'package:app_cliente/features/checkout/order_service.dart';
import 'package:provider/provider.dart'; // IMPORTAÇÃO CORRIGIDA
import 'package:app_cliente/providers/cart_provider.dart';
import 'package:flutter/material.dart';

// Enums para os tipos de pedido e pagamento
enum OrderType { entrega, retirada }

enum PaymentMethod { pix, card, cash }

class Neighborhood {
  final String name;
  final double fee;
  Neighborhood(this.name, this.fee);
}

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});
  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _streetController = TextEditingController();
  final _numberController = TextEditingController();
  final _changeController = TextEditingController();
  final _orderService = OrderService();
  bool _isLoading = false;

  // Variáveis de estado para as seleções do usuário
  OrderType _orderType = OrderType.entrega;
  Neighborhood? _selectedNeighborhood;
  PaymentMethod _paymentMethod = PaymentMethod.pix;
  bool _needsChange = false;

  final List<Neighborhood> _neighborhoods = [
    Neighborhood('Santa Efigênia', 5.0),
    Neighborhood('Centro', 6.0),
    Neighborhood('Guanabara', 7.0),
    Neighborhood('Monte Verde', 10.0),
  ];

  Future<void> _submitOrder() async {
    // Validações
    if (_orderType == OrderType.entrega) {
      if (_streetController.text.isEmpty || _numberController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Preencha a Rua e o Número.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (_selectedNeighborhood == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Selecione um Bairro.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    final cart = Provider.of<CartProvider>(context, listen: false);

    final orderDetails = OrderDetails(
      orderType: _orderType.name,
      street: _streetController.text,
      number: _numberController.text,
      neighborhood: _selectedNeighborhood?.name,
      deliveryFee: _orderType == OrderType.entrega
          ? _selectedNeighborhood!.fee
          : 0.0,
      paymentMethod: _paymentMethod.name,
      changeInfo: _needsChange
          ? 'Troco para R\$ ${_changeController.text}'
          : null,
    );

    final success = await _orderService.placeOrder(cart, orderDetails);

    if (!mounted) return;
    setState(() {
      _isLoading = false;
    });

    if (success) {
      cart.clear();
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const OrderSuccessScreen()),
        (route) => false,
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro ao finalizar o pedido.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _streetController.dispose();
    _numberController.dispose();
    _changeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<CartProvider>(
      builder: (context, cart, child) {
        final subtotal = cart.totalAmount;
        final deliveryFee = _orderType == OrderType.entrega
            ? (_selectedNeighborhood?.fee ?? 0.0)
            : 0.0;
        final finalTotal = subtotal + deliveryFee;

        return Scaffold(
          appBar: AppBar(title: const Text('Finalizar Pedido')),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Seletor de Tipo de Pedido
                _buildSectionTitle('Como você quer receber?'),
                const SizedBox(height: 16),
                SegmentedButton<OrderType>(
                  segments: const [
                    ButtonSegment(
                      value: OrderType.entrega,
                      label: Text('Entrega'),
                      icon: Icon(Icons.delivery_dining),
                    ),
                    ButtonSegment(
                      value: OrderType.retirada,
                      label: Text('Retirada'),
                      icon: Icon(Icons.storefront),
                    ),
                  ],
                  selected: {_orderType},
                  onSelectionChanged: (newSelection) {
                    setState(() {
                      _orderType = newSelection.first;
                    });
                  },
                ),
                const SizedBox(height: 24),

                // Seção de Endereço (condicional)
                if (_orderType == OrderType.entrega) ...[
                  _buildSectionTitle('Endereço de Entrega'),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _streetController,
                    decoration: const InputDecoration(
                      labelText: 'Rua / Avenida',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextFormField(
                          controller: _numberController,
                          decoration: const InputDecoration(
                            labelText: 'Nº',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 3,
                        child: DropdownButtonFormField<Neighborhood>(
                          value: _selectedNeighborhood,
                          hint: const Text('Bairro'),
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                          ),
                          items: _neighborhoods
                              .map(
                                (n) => DropdownMenuItem(
                                  value: n,
                                  child: Text(n.name),
                                ),
                              )
                              .toList(),
                          onChanged: (value) =>
                              setState(() => _selectedNeighborhood = value),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],

                // Seção de Pagamento
                _buildSectionTitle('Forma de Pagamento'),
                RadioListTile<PaymentMethod>(
                  title: const Text('PIX (na entrega)'),
                  value: PaymentMethod.pix,
                  groupValue: _paymentMethod,
                  onChanged: (value) => setState(() => _paymentMethod = value!),
                ),
                RadioListTile<PaymentMethod>(
                  title: const Text('Cartão de Crédito/Débito (na entrega)'),
                  value: PaymentMethod.card,
                  groupValue: _paymentMethod,
                  onChanged: (value) => setState(() => _paymentMethod = value!),
                ),
                RadioListTile<PaymentMethod>(
                  title: const Text('Dinheiro'),
                  value: PaymentMethod.cash,
                  groupValue: _paymentMethod,
                  onChanged: (value) => setState(() => _paymentMethod = value!),
                ),
                if (_paymentMethod == PaymentMethod.cash)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        CheckboxListTile(
                          title: const Text('Precisa de troco?'),
                          value: _needsChange,
                          onChanged: (value) =>
                              setState(() => _needsChange = value!),
                        ),
                        if (_needsChange)
                          TextFormField(
                            controller: _changeController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Troco para quanto?',
                              border: OutlineInputBorder(),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                // Sumário do Pedido
                _buildSectionTitle('Resumo do Pedido'),
                const SizedBox(height: 16),
                _buildSummaryRow('Subtotal', subtotal),
                _buildSummaryRow('Taxa de Entrega', deliveryFee),
                const Divider(),
                _buildSummaryRow('Total', finalTotal, isTotal: true),
                const SizedBox(height: 24),

                FilledButton(
                  onPressed: _isLoading ? null : _submitOrder,
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(color: Colors.white),
                        )
                      : const Text('CONFIRMAR PEDIDO'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) => Text(
    title,
    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
  );

  Widget _buildSummaryRow(String label, double value, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: isTotal ? 16 : 14,
            ),
          ),
          Text(
            'R\$ ${value.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              fontSize: isTotal ? 16 : 14,
            ),
          ),
        ],
      ),
    );
  }
}

class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: Colors.green,
              size: 100,
            ),
            const SizedBox(height: 24),
            const Text(
              'Pedido Realizado com Sucesso!',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('O restaurante já está preparando tudo.'),
            const SizedBox(height: 32),
            FilledButton(
              onPressed: () {
                Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil('/', (route) => false);
              },
              child: const Text('VOLTAR PARA O INÍCIO'),
            ),
          ],
        ),
      ),
    );
  }
}
