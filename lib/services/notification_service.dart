import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';
import 'firebase_service.dart';

class NotificationService {
  static const String _notificationsCollection = 'notifications';
  
  // Crear notificación de stock bajo
  static Future<void> createLowStockNotification(ProductModel product) async {
    try {
      print('🔔 Creando notificación para: ${product.nombre}');
      final notification = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': 'low_stock',
        'title': 'Stock Bajo',
        'message': '${product.nombre} tiene solo ${product.cantidad} unidades en stock',
        'productId': product.codigoBarras,
        'productName': product.nombre,
        'currentStock': product.cantidad,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'priority': 'high',
      };

      final docRef = await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .add(notification);
      
      print('✅ Notificación creada exitosamente con ID: ${docRef.id}');
    } catch (e) {
      print('❌ Error al crear notificación: $e');
    }
  }

  // Obtener notificaciones no leídas
  static Future<List<Map<String, dynamic>>> getUnreadNotifications() async {
    try {
      print('🔍 Obteniendo notificaciones no leídas...');
      
      // Consulta simplificada sin orderBy para evitar problemas de índice
      final querySnapshot = await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .where('read', isEqualTo: false)
          .get();

      print('📋 Total de documentos encontrados: ${querySnapshot.docs.length}');
      
      // Obtener todos los productos para validar que existan
      final allProducts = await FirebaseService.getAllProducts();
      final productBarcodes = allProducts.map((p) => p.codigoBarras).toSet();
      
      final validNotifications = <Map<String, dynamic>>[];
      final notificationsToDelete = <String>[];
      
      for (final doc in querySnapshot.docs) {
        final data = doc.data();
        final productId = data['productId'] as String?;
        
        // Si es una notificación de stock bajo, validar que el producto exista
        if (data['type'] == 'low_stock' && productId != null) {
          if (!productBarcodes.contains(productId)) {
            print('⚠️ Notificación de producto inexistente encontrada: ${data['productName']} (ID: $productId)');
            notificationsToDelete.add(doc.id);
            continue;
          }
        }
        
        print('📄 Notificación válida: ${data['title']} - Leída: ${data['read']} - DocID: ${doc.id}');
        validNotifications.add({
          'id': doc.id, // Usar el ID del documento de Firestore
          'docId': doc.id, // También guardar como docId para referencia
          ...data,
        });
      }
      
      // Eliminar notificaciones de productos que no existen
      if (notificationsToDelete.isNotEmpty) {
        print('🗑️ Eliminando ${notificationsToDelete.length} notificaciones de productos inexistentes...');
        final batch = FirebaseFirestore.instance.batch();
        for (final docId in notificationsToDelete) {
          batch.delete(FirebaseFirestore.instance
              .collection(_notificationsCollection)
              .doc(docId));
        }
        await batch.commit();
        print('✅ Notificaciones inválidas eliminadas');
      }

      // Ordenar manualmente por timestamp
      validNotifications.sort((a, b) {
        final timestampA = a['timestamp'];
        final timestampB = b['timestamp'];
        
        if (timestampA == null && timestampB == null) return 0;
        if (timestampA == null) return 1;
        if (timestampB == null) return -1;
        
        // Si son Timestamp, convertir a DateTime
        if (timestampA is Timestamp && timestampB is Timestamp) {
          return timestampB.toDate().compareTo(timestampA.toDate());
        }
        
        return 0;
      });

      print('✅ Notificaciones procesadas: ${validNotifications.length}');
      return validNotifications;
    } catch (e) {
      print('❌ Error al obtener notificaciones: $e');
      return [];
    }
  }

  // Marcar notificación como leída
  static Future<void> markAsRead(String notificationId) async {
    try {
      await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .doc(notificationId)
          .update({'read': true});
    } catch (e) {
      print('Error al marcar notificación como leída: $e');
    }
  }

  // Marcar todas las notificaciones como leídas
  static Future<void> markAllAsRead() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .where('read', isEqualTo: false)
          .get();

      final batch = FirebaseFirestore.instance.batch();
      for (final doc in querySnapshot.docs) {
        batch.update(doc.reference, {'read': true});
      }
      await batch.commit();
    } catch (e) {
      print('Error al marcar todas las notificaciones como leídas: $e');
    }
  }

  // Eliminar notificación
  static Future<void> deleteNotification(String notificationId) async {
    try {
      print('🗑️ Intentando eliminar notificación con ID: $notificationId');
      await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .doc(notificationId)
          .delete();
      print('✅ Notificación eliminada exitosamente');
    } catch (e) {
      print('❌ Error al eliminar notificación: $e');
    }
  }

  // Verificar stock bajo y crear notificaciones
  static Future<void> checkLowStockAndNotify() async {
    try {
      print('🔍 Iniciando verificación de stock bajo...');
      final products = await FirebaseService.getAllProducts();
      print('📦 Total de productos cargados: ${products.length}');
      
      // Obtener códigos de barras de productos existentes
      final productBarcodes = products.map((p) => p.codigoBarras).toSet();
      
      // Mostrar todos los productos y sus cantidades
      for (final product in products) {
        print('📦 ${product.nombre}: ${product.cantidad} unidades');
      }
      
      final lowStockProducts = products.where((product) => product.cantidad < 2).toList();
      final normalStockProducts = products.where((product) => product.cantidad >= 2).toList();
      
      print('⚠️ Productos con stock bajo (< 2): ${lowStockProducts.length}');
      print('✅ Productos con stock normal (>= 2): ${normalStockProducts.length}');
      
      // Primero, eliminar notificaciones de productos que ya no existen
      print('🧹 Verificando notificaciones de productos inexistentes...');
      final allNotifications = await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .where('type', isEqualTo: 'low_stock')
          .where('read', isEqualTo: false)
          .get();
      
      final notificationsToDelete = <String>[];
      for (final doc in allNotifications.docs) {
        final data = doc.data();
        final productId = data['productId'] as String?;
        if (productId != null && !productBarcodes.contains(productId)) {
          print('🗑️ Eliminando notificación de producto inexistente: ${data['productName']} (ID: $productId)');
          notificationsToDelete.add(doc.id);
        }
      }
      
      if (notificationsToDelete.isNotEmpty) {
        final batch = FirebaseFirestore.instance.batch();
        for (final docId in notificationsToDelete) {
          batch.delete(FirebaseFirestore.instance
              .collection(_notificationsCollection)
              .doc(docId));
        }
        await batch.commit();
        print('✅ ${notificationsToDelete.length} notificaciones de productos inexistentes eliminadas');
      }
      
      // Crear o actualizar notificaciones para productos con stock bajo
      for (final product in lowStockProducts) {
        print('🔍 Verificando producto: ${product.nombre} (Stock: ${product.cantidad})');
        
        // Verificar si ya existe una notificación reciente para este producto
        final existingNotification = await FirebaseFirestore.instance
            .collection(_notificationsCollection)
            .where('productId', isEqualTo: product.codigoBarras)
            .where('type', isEqualTo: 'low_stock')
            .where('read', isEqualTo: false)
            .get();

        print('📋 Notificaciones existentes para ${product.nombre}: ${existingNotification.docs.length}');

        // Si existe una notificación, actualizarla con el stock actual
        if (existingNotification.docs.isNotEmpty) {
          print('🔄 Actualizando notificación para ${product.nombre} con stock actual: ${product.cantidad}');
          final batch = FirebaseFirestore.instance.batch();
          for (final doc in existingNotification.docs) {
            batch.update(doc.reference, {
              'message': '${product.nombre} tiene solo ${product.cantidad} unidades en stock',
              'currentStock': product.cantidad,
            });
          }
          await batch.commit();
          print('✅ Notificación actualizada para ${product.nombre}');
        } else {
          // Solo crear notificación si no existe una reciente
          print('✅ Creando notificación para ${product.nombre}');
          await createLowStockNotification(product);
        }
      }
      
      // Eliminar notificaciones para productos que ya tienen stock normal
      for (final product in normalStockProducts) {
        print('🧹 Verificando si eliminar notificación para: ${product.nombre} (Stock: ${product.cantidad})');
        final existingNotifications = await FirebaseFirestore.instance
            .collection(_notificationsCollection)
            .where('productId', isEqualTo: product.codigoBarras)
            .where('type', isEqualTo: 'low_stock')
            .where('read', isEqualTo: false)
            .get();
        
        if (existingNotifications.docs.isNotEmpty) {
          print('🗑️ Eliminando notificaciones obsoletas para ${product.nombre}');
          final batch = FirebaseFirestore.instance.batch();
          for (final doc in existingNotifications.docs) {
            batch.delete(doc.reference);
          }
          await batch.commit();
          print('✅ Notificaciones eliminadas para ${product.nombre}');
        }
      }
      
      print('✅ Verificación de stock bajo completada');
    } catch (e) {
      print('❌ Error al verificar stock bajo: $e');
    }
  }

  // Obtener contador de notificaciones no leídas
  static Future<int> getUnreadCount() async {
    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .where('read', isEqualTo: false)
          .get();

      return querySnapshot.docs.length;
    } catch (e) {
      print('Error al obtener contador de notificaciones: $e');
      return 0;
    }
  }

  // Método para obtener todas las notificaciones (para debugging)
  static Future<List<Map<String, dynamic>>> getAllNotifications() async {
    try {
      print('🔍 Obteniendo TODAS las notificaciones...');
      final querySnapshot = await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .get();

      print('📋 Total de documentos en la colección: ${querySnapshot.docs.length}');
      
      final notifications = querySnapshot.docs.map((doc) {
        final data = doc.data();
        print('📄 Notificación: ${data['title']} - Leída: ${data['read']} - ID: ${doc.id}');
        return {
          'id': doc.id,
          ...data,
        };
      }).toList();

      return notifications;
    } catch (e) {
      print('❌ Error al obtener todas las notificaciones: $e');
      return [];
    }
  }

  // Método para crear notificaciones de prueba
  static Future<void> createTestNotifications() async {
    try {
      print('🧪 Creando notificaciones de prueba...');
      
      // Crear notificación de prueba 1
      final testNotification1 = {
        'id': DateTime.now().millisecondsSinceEpoch.toString(),
        'type': 'low_stock',
        'title': 'Stock Bajo - Prueba',
        'message': 'Producto de prueba tiene solo 3 unidades en stock',
        'productId': 'TEST001',
        'productName': 'Producto de Prueba',
        'currentStock': 3,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'priority': 'high',
      };
      
      // Crear notificación de prueba 2
      final testNotification2 = {
        'id': (DateTime.now().millisecondsSinceEpoch + 1).toString(),
        'type': 'low_stock',
        'title': 'Stock Bajo - Prueba 2',
        'message': 'Otro producto de prueba tiene solo 5 unidades en stock',
        'productId': 'TEST002',
        'productName': 'Producto de Prueba 2',
        'currentStock': 5,
        'timestamp': FieldValue.serverTimestamp(),
        'read': false,
        'priority': 'high',
      };
      
      await FirebaseFirestore.instance.collection(_notificationsCollection).add(testNotification1);
      await FirebaseFirestore.instance.collection(_notificationsCollection).add(testNotification2);
      
      print('✅ Notificaciones de prueba creadas exitosamente');
    } catch (e) {
      print('❌ Error al crear notificaciones de prueba: $e');
    }
  }

  // Método para verificar productos con stock bajo
  static Future<void> checkProductsWithLowStock() async {
    try {
      print('🔍 Verificando productos con stock bajo...');
      final products = await FirebaseService.getAllProducts();
      print('📦 Total de productos: ${products.length}');
      
      final lowStockProducts = products.where((product) => product.cantidad < 2).toList();
      print('⚠️ Productos con stock bajo (< 2): ${lowStockProducts.length}');
      
      for (final product in lowStockProducts) {
        print('📦 ${product.nombre}: ${product.cantidad} unidades');
      }
      
      if (lowStockProducts.isEmpty) {
        print('ℹ️ No hay productos con stock bajo. Todos los productos tienen >= 2 unidades.');
      }
    } catch (e) {
      print('❌ Error al verificar productos: $e');
    }
  }

  // Método para limpiar todas las notificaciones (solo para testing)
  static Future<void> clearAllNotifications() async {
    try {
      print('🧹 Limpiando todas las notificaciones...');
      final querySnapshot = await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .get();

      print('📋 Encontradas ${querySnapshot.docs.length} notificaciones para eliminar');
      
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in querySnapshot.docs) {
        print('🗑️ Eliminando documento: ${doc.id}');
        batch.delete(doc.reference);
      }
      await batch.commit();
      print('✅ Todas las notificaciones eliminadas');
    } catch (e) {
      print('❌ Error al limpiar notificaciones: $e');
    }
  }

  // Método para eliminar notificaciones de prueba específicamente
  static Future<void> clearTestNotifications() async {
    try {
      print('🧹 Limpiando notificaciones de prueba...');
      final querySnapshot = await FirebaseFirestore.instance
          .collection(_notificationsCollection)
          .where('productId', whereIn: ['TEST001', 'TEST002'])
          .get();

      print('📋 Encontradas ${querySnapshot.docs.length} notificaciones de prueba para eliminar');
      
      final batch = FirebaseFirestore.instance.batch();
      for (final doc in querySnapshot.docs) {
        print('🗑️ Eliminando notificación de prueba: ${doc.id}');
        batch.delete(doc.reference);
      }
      await batch.commit();
      print('✅ Notificaciones de prueba eliminadas');
    } catch (e) {
      print('❌ Error al limpiar notificaciones de prueba: $e');
    }
  }
}
