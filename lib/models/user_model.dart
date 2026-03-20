enum UserType { administrador, estandar }

class UserModel {
  final int id; // ID autoincremental
  final String nombre;
  final String correo;
  final String contrasena;
  final String usuario;
  final bool activo;
  final UserType tipoUsuario;

  UserModel({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.contrasena,
    required this.usuario,
    required this.activo,
    required this.tipoUsuario,
  });

  // Constructor para crear un usuario desde un Map (útil para Firebase)
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      id: map['id'] ?? 0,
      nombre: map['nombre'] ?? '',
      correo: map['correo'] ?? '',
      contrasena: map['contrasena'] ?? '',
      usuario: map['usuario'] ?? '',
      activo: map['activo'] ?? true,
      tipoUsuario: map['tipoUsuario'] != null 
          ? UserType.values.firstWhere(
              (e) => e.toString().split('.').last == map['tipoUsuario'],
              orElse: () => UserType.estandar,
            )
          : UserType.estandar,
    );
  }

  // Método para convertir el usuario a Map (útil para Firebase)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'correo': correo,
      'contrasena': contrasena,
      'usuario': usuario,
      'activo': activo,
      'tipoUsuario': tipoUsuario.toString().split('.').last,
    };
  }

  // Método para crear una copia del usuario con algunos campos modificados
  UserModel copyWith({
    int? id,
    String? nombre,
    String? correo,
    String? contrasena,
    String? usuario,
    bool? activo,
    UserType? tipoUsuario,
  }) {
    return UserModel(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      correo: correo ?? this.correo,
      contrasena: contrasena ?? this.contrasena,
      usuario: usuario ?? this.usuario,
      activo: activo ?? this.activo,
      tipoUsuario: tipoUsuario ?? this.tipoUsuario,
    );
  }

  @override
  String toString() {
    return 'UserModel(id: $id, nombre: $nombre, correo: $correo, usuario: $usuario, activo: $activo, tipoUsuario: $tipoUsuario)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.id == id &&
        other.nombre == nombre &&
        other.correo == correo &&
        other.contrasena == contrasena &&
        other.usuario == usuario &&
        other.activo == activo &&
        other.tipoUsuario == tipoUsuario;
  }

  @override
  int get hashCode {
    return id.hashCode ^
        nombre.hashCode ^
        correo.hashCode ^
        contrasena.hashCode ^
        usuario.hashCode ^
        activo.hashCode ^
        tipoUsuario.hashCode;
  }
}
