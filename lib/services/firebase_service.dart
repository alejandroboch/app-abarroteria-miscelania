import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/product_model.dart';
import '../models/sale_model.dart';

class FirebaseService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _usersCollection = 'users';
  static const String _productsCollection = 'products';
  static const String _salesCollection = 'sales';

  // Crear un nuevo usuario en Firestore
  static Future<int> createUser(UserModel user) async {
    try {
      // Obtener el siguiente ID autoincremental
      final nextId = await _getNextUserId();
      
      // Crear usuario con ID autoincremental
      final userWithId = user.copyWith(id: nextId);
      final userData = userWithId.toMap();
      userData['createdAt'] = FieldValue.serverTimestamp();
      userData['updatedAt'] = FieldValue.serverTimestamp();

      // Guardar en Firestore usando el ID como documento
      await _firestore
          .collection(_usersCollection)
          .doc(nextId.toString())
          .set(userData);

      return nextId; // Retorna el ID autoincremental
    } catch (e) {
      throw Exception('Error al crear usuario: $e');
    }
  }

  // Obtener el siguiente ID de usuario
  static Future<int> _getNextUserId() async {
    try {
      final counterDoc = await _firestore
          .collection('counters')
          .doc('userCounter')
          .get();

      int nextId = 1;
      if (counterDoc.exists) {
        nextId = (counterDoc.data()?['count'] ?? 0) + 1;
      }

      // Actualizar el contador
      await _firestore
          .collection('counters')
          .doc('userCounter')
          .set({'count': nextId});

      return nextId;
    } catch (e) {
      throw Exception('Error al obtener siguiente ID de usuario: $e');
    }
  }

  // Obtener todos los usuarios
  static Future<List<UserModel>> getAllUsers() async {
    try {
      final querySnapshot = await _firestore
          .collection(_usersCollection)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => UserModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener usuarios: $e');
    }
  }

  // Obtener un usuario por ID
  static Future<UserModel?> getUserById(int id) async {
    try {
      final doc = await _firestore
          .collection(_usersCollection)
          .doc(id.toString())
          .get();

      if (doc.exists) {
        return UserModel.fromMap({
          'id': id,
          ...doc.data()!,
        });
      }
      return null;
    } catch (e) {
      throw Exception('Error al obtener usuario: $e');
    }
  }

  // Actualizar un usuario
  static Future<void> updateUser(int id, UserModel user) async {
    try {
      final userData = user.toMap();
      userData['updatedAt'] = FieldValue.serverTimestamp();

      await _firestore
          .collection(_usersCollection)
          .doc(id.toString())
          .update(userData);
    } catch (e) {
      throw Exception('Error al actualizar usuario: $e');
    }
  }

  // Eliminar un usuario
  static Future<void> deleteUser(int id) async {
    try {
      await _firestore
          .collection(_usersCollection)
          .doc(id.toString())
          .delete();
    } catch (e) {
      throw Exception('Error al eliminar usuario: $e');
    }
  }

  // Verificar si un correo ya existe
  static Future<bool> emailExists(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection(_usersCollection)
          .where('correo', isEqualTo: email)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      throw Exception('Error al verificar correo: $e');
    }
  }

  // Obtener un usuario por nombre de usuario
  static Future<UserModel?> getUserByUsername(String username) async {
    try {
      final querySnapshot = await _firestore
          .collection(_usersCollection)
          .where('usuario', isEqualTo: username)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        return UserModel.fromMap({
          'id': int.tryParse(doc.id) ?? 0,
          ...doc.data(),
        });
      }
      return null;
    } catch (e) {
      throw Exception('Error al obtener usuario por nombre: $e');
    }
  }

  // Obtener un usuario por correo electrónico
  static Future<UserModel?> getUserByEmail(String email) async {
    try {
      final querySnapshot = await _firestore
          .collection(_usersCollection)
          .where('correo', isEqualTo: email)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final doc = querySnapshot.docs.first;
        return UserModel.fromMap({
          'id': int.tryParse(doc.id) ?? 0,
          ...doc.data(),
        });
      }
      return null;
    } catch (e) {
      throw Exception('Error al obtener usuario por correo: $e');
    }
  }

  // Verificar si un nombre de usuario ya existe
  static Future<bool> usernameExists(String username) async {
    try {
      final querySnapshot = await _firestore
          .collection(_usersCollection)
          .where('usuario', isEqualTo: username)
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      throw Exception('Error al verificar nombre de usuario: $e');
    }
  }

  // Obtener usuarios activos
  static Future<List<UserModel>> getActiveUsers() async {
    try {
      final querySnapshot = await _firestore
          .collection(_usersCollection)
          .where('activo', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => UserModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener usuarios activos: $e');
    }
  }

  // ========== MÉTODOS PARA PRODUCTOS ==========

  // Crear un nuevo producto en Firestore
  static Future<String> createProduct(ProductModel product) async {
    try {
      // Agregar timestamp de creación
      final productData = product.toMap();
      productData['createdAt'] = FieldValue.serverTimestamp();
      productData['updatedAt'] = FieldValue.serverTimestamp();

      // Guardar en Firestore usando el código de barras como ID
      await _firestore
          .collection(_productsCollection)
          .doc(product.codigoBarras)
          .set(productData);

      return product.codigoBarras; // Retorna el código de barras como ID
    } catch (e) {
      throw Exception('Error al crear producto: $e');
    }
  }

  // Obtener todos los productos
  static Future<List<ProductModel>> getAllProducts() async {
    try {
      // Remover orderBy para mejorar el rendimiento - ordenar en memoria si es necesario
      final querySnapshot = await _firestore
          .collection(_productsCollection)
          .get();

      final products = querySnapshot.docs
          .map((doc) => ProductModel.fromMap({
                'codigoBarras': doc.id, // El ID del documento es el código de barras
                ...doc.data(),
              }))
          .toList();
      
      // Ordenar por nombre en memoria (más rápido que orderBy en Firestore)
      products.sort((a, b) => a.nombre.compareTo(b.nombre));
      
      return products;
    } catch (e) {
      throw Exception('Error al obtener productos: $e');
    }
  }

  // Obtener un producto por código de barras (ID)
  static Future<ProductModel?> getProductByBarcode(String barcode) async {
    try {
      print('FirebaseService: Buscando producto con código: $barcode');
      
      final doc = await _firestore
          .collection(_productsCollection)
          .doc(barcode)
          .get();

      print('FirebaseService: Documento existe: ${doc.exists}');

      if (doc.exists) {
        final productData = {
          'codigoBarras': doc.id, // El ID del documento es el código de barras
          ...doc.data()!,
        };
        
        print('FirebaseService: Producto encontrado: $productData');
        return ProductModel.fromMap(productData);
      }
      
      print('FirebaseService: No se encontró producto con ese código');
      return null;
    } catch (e) {
      print('FirebaseService: Error al buscar producto: $e');
      throw Exception('Error al obtener producto por código de barras: $e');
    }
  }


  // Actualizar un producto
  static Future<void> updateProduct(String codigoBarras, ProductModel product) async {
    try {
      print('FirebaseService: Actualizando producto con código: $codigoBarras');
      
      // Validar que el código de barras no esté vacío
      if (codigoBarras.isEmpty) {
        throw Exception('El código de barras no puede estar vacío');
      }
      
      // Verificar que el documento existe
      final docRef = _firestore.collection(_productsCollection).doc(codigoBarras);
      final docSnapshot = await docRef.get();
      
      if (!docSnapshot.exists) {
        throw Exception('El producto con código $codigoBarras no existe');
      }
      
      print('FirebaseService: Producto encontrado, procediendo con actualización');
      
      // Crear un mapa solo con los campos que se pueden actualizar
      final updateData = {
        'codigoBarras': product.codigoBarras,
        'nombre': product.nombre,
        'cantidad': product.cantidad,
        'precio': product.precio,
        'fechaVencimiento': product.fechaVencimiento?.millisecondsSinceEpoch,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      print('FirebaseService: Datos a actualizar: $updateData');

      // Usar set con merge para asegurar que funcione
      await docRef.set(updateData, SetOptions(merge: true));
          
      print('FirebaseService: Producto actualizado exitosamente');
    } catch (e) {
      print('FirebaseService: Error al actualizar producto: $e');
      throw Exception('Error al actualizar producto: $e');
    }
  }

  // Eliminar un producto
  static Future<void> deleteProduct(String codigoBarras) async {
    try {
      await _firestore
          .collection(_productsCollection)
          .doc(codigoBarras)
          .delete();
    } catch (e) {
      throw Exception('Error al eliminar producto: $e');
    }
  }

  // Verificar si un código de barras ya existe
  static Future<bool> barcodeExists(String barcode) async {
    try {
      final doc = await _firestore
          .collection(_productsCollection)
          .doc(barcode)
          .get();

      return doc.exists;
    } catch (e) {
      throw Exception('Error al verificar código de barras: $e');
    }
  }

  // Obtener productos con stock bajo (menos de 10 unidades)
  static Future<List<ProductModel>> getLowStockProducts() async {
    try {
      final querySnapshot = await _firestore
          .collection(_productsCollection)
          .where('cantidad', isLessThan: 10)
          .orderBy('cantidad', descending: false)
          .get();

      return querySnapshot.docs
          .map((doc) => ProductModel.fromMap({
                'codigoBarras': doc.id,
                ...doc.data(),
              }))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener productos con stock bajo: $e');
    }
  }

  // Obtener productos próximos a vencer (30 días o menos)
  static Future<List<ProductModel>> getExpiringProducts() async {
    try {
      final thirtyDaysFromNow = DateTime.now().add(const Duration(days: 30));
      final timestamp = Timestamp.fromDate(thirtyDaysFromNow);

      final querySnapshot = await _firestore
          .collection(_productsCollection)
          .where('fechaVencimiento', isLessThanOrEqualTo: timestamp)
          .where('fechaVencimiento', isGreaterThan: Timestamp.fromDate(DateTime.now()))
          .orderBy('fechaVencimiento', descending: false)
          .get();

      return querySnapshot.docs
          .map((doc) => ProductModel.fromMap({
                'codigoBarras': doc.id,
                ...doc.data(),
              }))
          .toList();
    } catch (e) {
      throw Exception('Error al obtener productos próximos a vencer: $e');
    }
  }

  // Buscar productos por nombre
  static Future<List<ProductModel>> searchProductsByName(String name) async {
    try {
      final querySnapshot = await _firestore
          .collection(_productsCollection)
          .where('nombre', isGreaterThanOrEqualTo: name)
          .where('nombre', isLessThan: name + 'z')
          .orderBy('nombre')
          .get();

      return querySnapshot.docs
          .map((doc) => ProductModel.fromMap({
                'codigoBarras': doc.id,
                ...doc.data(),
              }))
          .toList();
    } catch (e) {
      throw Exception('Error al buscar productos: $e');
    }
  }

  // ========== MÉTODOS PARA VENTAS ==========

  // Crear una nueva venta en Firestore
  static Future<int> createSale(SaleModel sale) async {
    try {
      // Obtener el siguiente ID autoincremental
      final nextId = await _getNextSaleId();
      
      // Crear venta con ID autoincremental
      final saleWithId = sale.copyWith(id: nextId);
      final saleData = saleWithId.toMap();
      saleData['createdAt'] = FieldValue.serverTimestamp();
      saleData['updatedAt'] = FieldValue.serverTimestamp();

      // Guardar en Firestore usando el ID como documento
      await _firestore
          .collection(_salesCollection)
          .doc(nextId.toString())
          .set(saleData);

      return nextId; // Retorna el ID autoincremental
    } catch (e) {
      throw Exception('Error al crear venta: $e');
    }
  }

  // Obtener el siguiente ID de venta
  static Future<int> _getNextSaleId() async {
    try {
      final counterDoc = await _firestore
          .collection('counters')
          .doc('saleCounter')
          .get();

      int nextId = 1;
      if (counterDoc.exists) {
        nextId = (counterDoc.data()?['count'] ?? 0) + 1;
      }

      // Actualizar el contador
      await _firestore
          .collection('counters')
          .doc('saleCounter')
          .set({'count': nextId});

      return nextId;
    } catch (e) {
      throw Exception('Error al obtener siguiente ID de venta: $e');
    }
  }

  // Obtener todas las ventas
  static Future<List<SaleModel>> getAllSales() async {
    try {
      print('FirebaseService: Obteniendo todas las ventas...');
      
      final querySnapshot = await _firestore
          .collection(_salesCollection)
          .orderBy('fecha', descending: true)
          .get();

      print('FirebaseService: Total de ventas en la base de datos: ${querySnapshot.docs.length}');
      
      final sales = querySnapshot.docs
          .map((doc) => SaleModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();
          
      // Imprimir información de las primeras 3 ventas para debug
      for (int i = 0; i < sales.length && i < 3; i++) {
        final sale = sales[i];
        print('FirebaseService: Venta ${i + 1}: ID=${sale.id}, Fecha=${sale.fecha}, Total=${sale.total}');
      }
      
      return sales;
    } catch (e) {
      print('FirebaseService: Error al obtener todas las ventas: $e');
      throw Exception('Error al obtener ventas: $e');
    }
  }

  // Obtener una venta por ID
  static Future<SaleModel?> getSaleById(int id) async {
    try {
      final doc = await _firestore
          .collection(_salesCollection)
          .doc(id.toString())
          .get();

      if (doc.exists) {
        return SaleModel.fromMap({
          'id': id,
          ...doc.data()!,
        });
      }
      return null;
    } catch (e) {
      throw Exception('Error al obtener venta: $e');
    }
  }


  // Obtener ventas por rango de fechas
  static Future<List<SaleModel>> getSalesByDateRange(DateTime startDate, DateTime endDate) async {
    try {
      print('FirebaseService: Buscando ventas desde ${startDate.millisecondsSinceEpoch} hasta ${endDate.millisecondsSinceEpoch}');
      
      final querySnapshot = await _firestore
          .collection(_salesCollection)
          .where('fecha', isGreaterThanOrEqualTo: startDate.millisecondsSinceEpoch)
          .where('fecha', isLessThanOrEqualTo: endDate.millisecondsSinceEpoch)
          .get();

      print('FirebaseService: Encontradas ${querySnapshot.docs.length} ventas en el rango');
      
      final sales = querySnapshot.docs
          .map((doc) => SaleModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();
          
      // Ordenar por fecha descendente
      sales.sort((a, b) => b.fecha.compareTo(a.fecha));
      
      return sales;
    } catch (e) {
      print('FirebaseService: Error al obtener ventas por rango: $e');
      throw Exception('Error al obtener ventas por rango de fechas: $e');
    }
  }

  // Obtener ventas de hoy
  static Future<List<SaleModel>> getTodaySales() async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      return await getSalesByDateRange(startOfDay, endOfDay);
    } catch (e) {
      throw Exception('Error al obtener ventas de hoy: $e');
    }
  }

  // Obtener total de ventas de hoy
  static Future<double> getTodayTotalSales() async {
    try {
      final todaySales = await getTodaySales();
      return todaySales.fold<double>(0, (sum, sale) => sum + sale.total);
    } catch (e) {
      throw Exception('Error al obtener total de ventas de hoy: $e');
    }
  }

  // Obtener ventas por usuario (versión simplificada sin ordenamiento)
  static Future<List<SaleModel>> getSalesByUser(int userId) async {
    try {
      // Consulta simplificada sin orderBy para evitar problemas de índice
      final querySnapshot = await _firestore
          .collection(_salesCollection)
          .where('idUsuario', isEqualTo: userId)
          .get();

      // Ordenar manualmente en el código
      final sales = querySnapshot.docs
          .map((doc) => SaleModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();

      // Ordenar por fecha descendente manualmente
      sales.sort((a, b) => b.fecha.compareTo(a.fecha));
      
      return sales;
    } catch (e) {
      throw Exception('Error al obtener ventas por usuario: $e');
    }
  }

  // Obtener ventas de hoy por usuario (versión simplificada sin ordenamiento)
  static Future<List<SaleModel>> getTodaySalesByUser(int userId) async {
    try {
      final now = DateTime.now();
      final startOfDay = DateTime(now.year, now.month, now.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      // Consulta simplificada sin orderBy para evitar problemas de índice
      final querySnapshot = await _firestore
          .collection(_salesCollection)
          .where('idUsuario', isEqualTo: userId)
          .where('fecha', isGreaterThanOrEqualTo: startOfDay.millisecondsSinceEpoch)
          .where('fecha', isLessThan: endOfDay.millisecondsSinceEpoch)
          .get();

      // Ordenar manualmente en el código
      final sales = querySnapshot.docs
          .map((doc) => SaleModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();

      // Ordenar por fecha descendente manualmente
      sales.sort((a, b) => b.fecha.compareTo(a.fecha));
      
      return sales;
    } catch (e) {
      throw Exception('Error al obtener ventas de hoy por usuario: $e');
    }
  }

  // Obtener ventas por usuario y fecha específica
  static Future<List<SaleModel>> getSalesByUserAndDate(int userId, DateTime date) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      // Consulta simplificada sin orderBy para evitar problemas de índice
      final querySnapshot = await _firestore
          .collection(_salesCollection)
          .where('idUsuario', isEqualTo: userId)
          .where('fecha', isGreaterThanOrEqualTo: startOfDay.millisecondsSinceEpoch)
          .where('fecha', isLessThan: endOfDay.millisecondsSinceEpoch)
          .get();

      // Ordenar manualmente en el código
      final sales = querySnapshot.docs
          .map((doc) => SaleModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();

      // Ordenar por fecha descendente manualmente
      sales.sort((a, b) => b.fecha.compareTo(a.fecha));
      
      return sales;
    } catch (e) {
      throw Exception('Error al obtener ventas por usuario y fecha: $e');
    }
  }

  // Obtener todas las ventas con filtro por fecha específica (para administradores)
  static Future<List<SaleModel>> getAllSalesByDate(DateTime date) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      // Consulta simplificada sin orderBy para evitar problemas de índice
      final querySnapshot = await _firestore
          .collection(_salesCollection)
          .where('fecha', isGreaterThanOrEqualTo: startOfDay.millisecondsSinceEpoch)
          .where('fecha', isLessThan: endOfDay.millisecondsSinceEpoch)
          .get();

      // Ordenar manualmente en el código
      final sales = querySnapshot.docs
          .map((doc) => SaleModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();

      // Ordenar por fecha descendente manualmente
      sales.sort((a, b) => b.fecha.compareTo(a.fecha));
      
      return sales;
    } catch (e) {
      throw Exception('Error al obtener ventas por fecha: $e');
    }
  }

  // Eliminar una venta
  static Future<void> deleteSale(int id) async {
    try {
      await _firestore
          .collection(_salesCollection)
          .doc(id.toString())
          .delete();
    } catch (e) {
      throw Exception('Error al eliminar venta: $e');
    }
  }

  // Obtener ventas por fecha específica
  static Future<List<SaleModel>> getSalesByDate(DateTime date) async {
    try {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = startOfDay.add(const Duration(days: 1));

      print('FirebaseService: Buscando ventas para el día ${date.day}/${date.month}/${date.year}');
      print('FirebaseService: Rango desde ${startOfDay.millisecondsSinceEpoch} hasta ${endOfDay.millisecondsSinceEpoch}');

      final querySnapshot = await _firestore
          .collection(_salesCollection)
          .where('fecha', isGreaterThanOrEqualTo: startOfDay.millisecondsSinceEpoch)
          .where('fecha', isLessThan: endOfDay.millisecondsSinceEpoch)
          .get();

      print('FirebaseService: Encontradas ${querySnapshot.docs.length} ventas para el día');
      
      // Si no se encuentran ventas, intentar obtener todas las ventas para debug
      if (querySnapshot.docs.isEmpty) {
        print('FirebaseService: No se encontraron ventas para el día específico. Verificando todas las ventas...');
        final allSales = await getAllSales();
        print('FirebaseService: Total de ventas en la base de datos: ${allSales.length}');
        
        if (allSales.isNotEmpty) {
          print('FirebaseService: Fechas de las ventas disponibles:');
          for (int i = 0; i < allSales.length && i < 5; i++) {
            final sale = allSales[i];
            print('FirebaseService: Venta ${i + 1}: ${sale.fecha.day}/${sale.fecha.month}/${sale.fecha.year} (${sale.fecha.millisecondsSinceEpoch})');
          }
        }
      }
      
      final sales = querySnapshot.docs
          .map((doc) => SaleModel.fromMap({
                'id': int.tryParse(doc.id) ?? 0,
                ...doc.data(),
              }))
          .toList();
          
      // Ordenar por fecha descendente
      sales.sort((a, b) => b.fecha.compareTo(a.fecha));
      
      return sales;
    } catch (e) {
      print('FirebaseService: Error al obtener ventas por fecha: $e');
      throw Exception('Error al obtener ventas por fecha: $e');
    }
  }

}
