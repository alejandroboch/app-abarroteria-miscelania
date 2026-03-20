import 'dart:convert';
import 'package:crypto/crypto.dart';

class PasswordService {
  // Salt fijo para el hashing (en producción debería ser único por usuario)
  static const String _salt = 'miscelania_chiqui_salt_2024';

  /// Hashea una contraseña usando SHA-256 con salt
  static String hashPassword(String password) {
    // Combinar la contraseña con el salt
    final saltedPassword = password + _salt;
    
    // Crear el hash SHA-256
    final bytes = utf8.encode(saltedPassword);
    final digest = sha256.convert(bytes);
    
    // Retornar el hash como string hexadecimal
    return digest.toString();
  }

  /// Verifica si una contraseña coincide con su hash
  static bool verifyPassword(String password, String hashedPassword) {
    final hashedInput = hashPassword(password);
    return hashedInput == hashedPassword;
  }

  /// Genera un salt único (para uso futuro si se requiere)
  static String generateSalt() {
    final random = DateTime.now().millisecondsSinceEpoch.toString();
    final bytes = utf8.encode(random);
    final digest = sha256.convert(bytes);
    return digest.toString().substring(0, 16);
  }
}


