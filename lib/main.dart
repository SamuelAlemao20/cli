// lib/main.dart

import 'package:app_cliente/auth/auth_gate.dart';
import 'package:app_cliente/firebase_options.dart';
import 'package:app_cliente/providers/cart_provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

void main() async {
  // Garante que os bindings do Flutter estejam prontos antes de qualquer outra coisa.
  WidgetsFlutterBinding.ensureInitialized();
  // Inicializa o Firebase para que o app possa se comunicar com seus serviços.
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Executa o app, envolvendo-o com o ChangeNotifierProvider.
  runApp(
    ChangeNotifierProvider(
      // Cria uma instância única do CartProvider que ficará disponível para todo o app.
      create: (context) => CartProvider(),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'App Cliente',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
      ),
      // Define a rota inicial e nomeia a rota principal como '/'
      // Isso permite que a tela de sucesso use Navigator.pushNamedAndRemoveUntil('/', ...)
      // para voltar ao início de forma robusta.
      initialRoute: '/',
      routes: {
        // A rota '/' (inicial) carrega o AuthGate, nosso "porteiro" de autenticação.
        '/': (context) => const AuthGate(),
      },
    );
  }
}
