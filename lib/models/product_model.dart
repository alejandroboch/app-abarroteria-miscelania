class ProductModel {
  final String codigoBarras; // Ahora el código de barras es el ID
  final String nombre;
  final int cantidad;
  final double precio; // En quetzales
  final DateTime? fechaVencimiento; // Puede ser null

  ProductModel({
    required this.codigoBarras,
    required this.nombre,
    required this.cantidad,
    required this.precio,
    this.fechaVencimiento,
  });

  // Constructor para crear un producto desde un Map (útil para Firebase)
  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      codigoBarras: map['codigoBarras'] ?? '',
      nombre: map['nombre'] ?? '',
      cantidad: map['cantidad'] ?? 0,
      precio: (map['precio'] ?? 0.0).toDouble(),
      fechaVencimiento: map['fechaVencimiento'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['fechaVencimiento'])
          : null,
    );
  }

  // Método para convertir el producto a Map (útil para Firebase)
  Map<String, dynamic> toMap() {
    return {
      'codigoBarras': codigoBarras,
      'nombre': nombre,
      'cantidad': cantidad,
      'precio': precio,
      'fechaVencimiento': fechaVencimiento?.millisecondsSinceEpoch,
    };
  }

  // Método para crear una copia del producto con algunos campos modificados
  ProductModel copyWith({
    String? codigoBarras,
    String? nombre,
    int? cantidad,
    double? precio,
    DateTime? fechaVencimiento,
  }) {
    return ProductModel(
      codigoBarras: codigoBarras ?? this.codigoBarras,
      nombre: nombre ?? this.nombre,
      cantidad: cantidad ?? this.cantidad,
      precio: precio ?? this.precio,
      fechaVencimiento: fechaVencimiento ?? this.fechaVencimiento,
    );
  }

  // Método para verificar si el producto está próximo a vencer
  bool get estaProximoAVencer {
    if (fechaVencimiento == null) return false;
    final diasRestantes = fechaVencimiento!.difference(DateTime.now()).inDays;
    return diasRestantes <= 30 && diasRestantes >= 0;
  }

  // Método para verificar si el producto está vencido
  bool get estaVencido {
    if (fechaVencimiento == null) return false;
    return fechaVencimiento!.isBefore(DateTime.now());
  }

  // Método para obtener el valor total del stock
  double get valorTotalStock {
    return cantidad * precio;
  }

  @override
  String toString() {
    return 'ProductModel(codigoBarras: $codigoBarras, nombre: $nombre, cantidad: $cantidad, precio: $precio, fechaVencimiento: $fechaVencimiento)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ProductModel &&
        other.codigoBarras == codigoBarras &&
        other.nombre == nombre &&
        other.cantidad == cantidad &&
        other.precio == precio &&
        other.fechaVencimiento == fechaVencimiento;
  }

  @override
  int get hashCode {
    return codigoBarras.hashCode ^
        nombre.hashCode ^
        cantidad.hashCode ^
        precio.hashCode ^
        fechaVencimiento.hashCode;
  }
}
