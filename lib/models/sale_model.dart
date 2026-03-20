import 'package:cloud_firestore/cloud_firestore.dart';

class SaleModel {
  final int id; // ID autoincremental
  final int idUsuario; // ID del usuario que realizó la venta
  final String codigoBarras; // Código de barras del producto vendido
  final String nombreProducto; // Nombre del producto
  final int cantidad; // Cantidad vendida
  final double precioUnitario; // Precio por unidad
  final double total; // Total de la venta (cantidad × precio unitario)
  final DateTime fecha; // Fecha de la venta
  final DateTime? createdAt;
  final DateTime? updatedAt;

  SaleModel({
    required this.id,
    required this.idUsuario,
    required this.codigoBarras,
    required this.nombreProducto,
    required this.cantidad,
    required this.precioUnitario,
    required this.total,
    required this.fecha,
    this.createdAt,
    this.updatedAt,
  });

  // Constructor para crear una venta desde un Map (útil para Firebase)
  factory SaleModel.fromMap(Map<String, dynamic> map) {
    return SaleModel(
      id: map['id'] ?? 0,
      idUsuario: map['idUsuario'] ?? 0,
      codigoBarras: map['codigoBarras'] ?? '',
      nombreProducto: map['nombreProducto'] ?? '',
      cantidad: map['cantidad'] ?? 0,
      precioUnitario: (map['precioUnitario'] ?? 0.0).toDouble(),
      total: (map['total'] ?? 0.0).toDouble(),
      fecha: map['fecha'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['fecha'])
          : DateTime.now(),
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : null,
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  // Método para convertir la venta a Map (útil para Firebase)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'idUsuario': idUsuario,
      'codigoBarras': codigoBarras,
      'nombreProducto': nombreProducto,
      'cantidad': cantidad,
      'precioUnitario': precioUnitario,
      'total': total,
      'fecha': fecha.millisecondsSinceEpoch,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  // Método para crear una copia de la venta con algunos campos modificados
  SaleModel copyWith({
    int? id,
    int? idUsuario,
    String? codigoBarras,
    String? nombreProducto,
    int? cantidad,
    double? precioUnitario,
    double? total,
    DateTime? fecha,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SaleModel(
      id: id ?? this.id,
      idUsuario: idUsuario ?? this.idUsuario,
      codigoBarras: codigoBarras ?? this.codigoBarras,
      nombreProducto: nombreProducto ?? this.nombreProducto,
      cantidad: cantidad ?? this.cantidad,
      precioUnitario: precioUnitario ?? this.precioUnitario,
      total: total ?? this.total,
      fecha: fecha ?? this.fecha,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  // Método para formatear la fecha
  String get fechaFormateada {
    return '${fecha.day}/${fecha.month}/${fecha.year}';
  }

  // Método para formatear la hora
  String get horaFormateada {
    return '${fecha.hour.toString().padLeft(2, '0')}:${fecha.minute.toString().padLeft(2, '0')}';
  }

  // Método para obtener el total formateado
  String get totalFormateado {
    return 'Q${total.toStringAsFixed(2)}';
  }

  // Método para obtener el precio unitario formateado
  String get precioUnitarioFormateado {
    return 'Q${precioUnitario.toStringAsFixed(2)}';
  }

  // Métodos adicionales para compatibilidad
  String get formattedTotal => totalFormateado;
  String get formattedPriceUnitario => precioUnitarioFormateado;
  String get formattedDate => '${fechaFormateada} ${horaFormateada}';
  String get codigoBarrasProducto => codigoBarras;

  @override
  String toString() {
    return 'SaleModel(id: $id, idUsuario: $idUsuario, codigoBarras: $codigoBarras, nombreProducto: $nombreProducto, cantidad: $cantidad, precioUnitario: $precioUnitario, total: $total, fecha: $fecha)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is SaleModel &&
        other.id == id &&
        other.idUsuario == idUsuario &&
        other.codigoBarras == codigoBarras &&
        other.nombreProducto == nombreProducto &&
        other.cantidad == cantidad &&
        other.precioUnitario == precioUnitario &&
        other.total == total &&
        other.fecha == fecha &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        idUsuario.hashCode ^
        codigoBarras.hashCode ^
        nombreProducto.hashCode ^
        cantidad.hashCode ^
        precioUnitario.hashCode ^
        total.hashCode ^
        fecha.hashCode ^
        createdAt.hashCode ^
        updatedAt.hashCode;
  }
}
