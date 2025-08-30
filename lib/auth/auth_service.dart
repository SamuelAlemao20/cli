// lib/auth/auth_service.dart

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'; // Para kIsWeb

class AuthService {
  // Instância principal do Firebase Auth
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // MÉTODO PARA LOGIN COM EMAIL E SENHA
  Future<UserCredential?> signInWithEmailAndPassword(
    String email,
    String password,
  ) async {
    try {
      // Tenta fazer o login com o provedor de email
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return userCredential;
    } on FirebaseAuthException catch (e) {
      // Se houver um erro (senha errada, usuário não existe), imprime no console
      print("Erro no login com Email/Senha: ${e.message}");
      return null; // Retorna nulo em caso de falha
    }
  }

  // MÉTODO PARA LOGIN COM GOOGLE
  Future<UserCredential?> signInWithGoogle() async {
    try {
      // Cria uma instância do provedor de autenticação do Google
      GoogleAuthProvider googleProvider = GoogleAuthProvider();

      // Na web, o fluxo de login é via um Pop-Up do navegador
      if (kIsWeb) {
        return await _auth.signInWithPopup(googleProvider);
      } else {
        // Em mobile (Android/iOS), o fluxo é diferente (não vamos focar agora)
        // Por enquanto, vamos usar o mesmo de web para manter a simplicidade
        return await _auth.signInWithPopup(googleProvider);
      }
    } on FirebaseAuthException catch (e) {
      print("Erro no login com Google: ${e.message}");
      return null;
    }
  }

  // Futuramente, podemos adicionar outros métodos aqui:
  // Future<void> signOut() async { ... }
  // Future<UserCredential?> createUserWithEmailAndPassword(...) { ... }
}
