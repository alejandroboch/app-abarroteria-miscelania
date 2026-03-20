import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/sale_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';

class SalesHistoryPage extends StatefulWidget {
  final UserModel currentUser;

  const SalesHistoryPage({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<SalesHistoryPage> createState() => _SalesHistoryPageState();
}

class _SalesHistoryPageState extends State<SalesHistoryPage> {
  List<SaleModel> _sales = [];
  List<UserModel> _users = [];
  bool _isLoading = true;
  String _searchQuery = '';
  DateTime? _selectedDate;
  int? _selectedUserId; // Filtro por usuario
  double _totalSales = 0.0;
  int _totalTransactions = 0;

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<SaleModel> sales;
      List<UserModel> users = [];
      
      if (widget.currentUser.tipoUsuario == UserType.administrador) {
        // Administrador ve todas las ventas y carga solo usuarios estándar para el filtro
        if (_selectedDate != null) {
          // Si hay una fecha seleccionada, cargar ventas de esa fecha específica
          sales = await FirebaseService.getAllSalesByDate(_selectedDate!);
        } else {
          // Si no hay fecha seleccionada, cargar todas las ventas
          sales = await FirebaseService.getAllSales();
        }
        users = await FirebaseService.getAllUsers();
        // Filtrar solo usuarios estándar ya que los administradores no realizan ventas
        users = users.where((user) => user.tipoUsuario == UserType.estandar).toList();
      } else {
        // Usuario estándar ve sus propias ventas
        if (_selectedDate != null) {
          // Si hay una fecha seleccionada, cargar ventas de esa fecha específica
          sales = await FirebaseService.getSalesByUserAndDate(widget.currentUser.id, _selectedDate!);
        } else {
          // Si no hay fecha seleccionada, cargar ventas del día actual
          sales = await FirebaseService.getTodaySalesByUser(widget.currentUser.id);
        }
      }

      setState(() {
        _sales = sales;
        _users = users;
        _totalSales = sales.fold(0.0, (sum, sale) => sum + sale.total);
        _totalTransactions = sales.length;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Error al cargar las ventas: ${e.toString()}');
    }
  }

  List<SaleModel> get _filteredSales {
    List<SaleModel> filtered = _sales;

    // Filtrar por búsqueda
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((sale) =>
          sale.nombreProducto.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          sale.codigoBarrasProducto.contains(_searchQuery)).toList();
    }

    // Filtrar por usuario (solo para administradores)
    if (_selectedUserId != null) {
      filtered = filtered.where((sale) => sale.idUsuario == _selectedUserId).toList();
    }

    // Nota: El filtro por fecha ya no es necesario aquí porque las ventas se cargan
    // directamente con la fecha correcta en _loadSales()

    // Ordenar por fecha (más recientes primero)
    filtered.sort((a, b) => b.fecha.compareTo(a.fecha));

    return filtered;
  }

  void _clearFilters() {
    setState(() {
      _searchQuery = '';
      _selectedDate = null;
      _selectedUserId = null;
    });
    // Recargar las ventas sin filtros
    _loadSales();
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      // Recargar las ventas con la nueva fecha seleccionada
      _loadSales();
    }
  }

  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
    });
    // Recargar las ventas sin filtro de fecha
    _loadSales();
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de Ventas'),
        backgroundColor: const Color(0xFF4D2E6F), // Morado oscuro
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadSales,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          // Estadísticas
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [const Color(0xFFE9DCC5).withOpacity(0.3), const Color(0xFFA68CC9).withOpacity(0.3)], // Beige y Lila claro
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatCard(
                      'Total Ventas',
                      'Q${_totalSales.toStringAsFixed(2)}',
                      Icons.attach_money, // No se usa, se reemplaza por "Q"
                      Colors.green,
                    ),
                    _buildStatCard(
                      'Transacciones',
                      _totalTransactions.toString(),
                      Icons.receipt,
                      Colors.orange,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Información del usuario
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: widget.currentUser.tipoUsuario == UserType.administrador 
                        ? const Color(0xFFA68CC9).withOpacity(0.2) // Lila claro
                        : Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: widget.currentUser.tipoUsuario == UserType.administrador 
                          ? const Color(0xFF6F4B9A) // Morado medio 
                          : Colors.green,
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        widget.currentUser.tipoUsuario == UserType.administrador 
                            ? Icons.admin_panel_settings 
                            : Icons.person,
                        color: widget.currentUser.tipoUsuario == UserType.administrador 
                            ? const Color(0xFF6F4B9A) // Morado medio 
                            : Colors.green,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        widget.currentUser.tipoUsuario == UserType.administrador 
                            ? 'Viendo todas las ventas' 
                            : 'Viendo tus ventas del día',
                        style: TextStyle(
                          color: widget.currentUser.tipoUsuario == UserType.administrador 
                              ? const Color(0xFF6F4B9A) // Morado medio 
                              : Colors.green,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Filtros
          Container(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Barra de búsqueda
                TextField(
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Buscar por producto o código de barras...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    filled: true,
                    fillColor: Colors.grey[50],
                  ),
                ),
                const SizedBox(height: 12),
                
                // Filtro de fecha
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _selectDate,
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          _selectedDate != null
                              ? '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}'
                              : 'Seleccionar fecha',
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (_selectedDate != null)
                      IconButton(
                        onPressed: _clearDateFilter,
                        icon: const Icon(Icons.clear),
                        tooltip: 'Limpiar filtro',
                      ),
                  ],
                ),
                
                // Filtro por usuario (solo para administradores)
                if (widget.currentUser.tipoUsuario == UserType.administrador) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<int?>(
                          value: _selectedUserId,
                          decoration: const InputDecoration(
                            labelText: 'Usuario',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.person),
                            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          isExpanded: true,
                          items: [
                            const DropdownMenuItem<int?>(
                              value: null,
                              child: Text('Todos'),
                            ),
                            ..._users.map((user) => DropdownMenuItem<int?>(
                              value: user.id,
                              child: Text(
                                user.nombre,
                                overflow: TextOverflow.ellipsis,
                              ),
                            )),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedUserId = value;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (_selectedUserId != null)
                        IconButton(
                          onPressed: () {
                            setState(() {
                              _selectedUserId = null;
                            });
                          },
                          icon: const Icon(Icons.clear),
                          tooltip: 'Limpiar filtro',
                        ),
                    ],
                  ),
                ],
                
                // Botón para limpiar todos los filtros
                if (_searchQuery.isNotEmpty || _selectedDate != null || _selectedUserId != null) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _clearFilters,
                      icon: const Icon(Icons.clear_all),
                      label: const Text('Limpiar todos los filtros'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Lista de ventas - Usar Expanded para ocupar el espacio restante
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredSales.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long,
                              size: 64,
                              color: Colors.grey[400],
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No hay ventas registradas',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _searchQuery.isNotEmpty || _selectedDate != null
                                  ? 'Intenta ajustar los filtros'
                                  : 'Las ventas aparecerán aquí',
                              style: TextStyle(
                                color: Colors.grey[500],
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        itemCount: _filteredSales.length,
                        itemBuilder: (context, index) {
                          final sale = _filteredSales[index];
                          return _buildSaleCard(sale);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Mostrar "Q" en lugar del icono para la tarjeta de Total Ventas
          title == 'Total Ventas' 
            ? Container(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                child: Text(
                  'Q',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              )
            : Icon(icon, color: color, size: 24),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSaleCard(SaleModel sale) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    sale.nombreProducto,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    sale.formattedTotal,
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.qr_code, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Código: ${sale.codigoBarrasProducto}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Icon(Icons.shopping_cart, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  'Cantidad: ${sale.cantidad}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  alignment: Alignment.center,
                  child: Text(
                    'Q',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  'Precio unitario: ${sale.formattedPriceUnitario}',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
                const Spacer(),
                Icon(Icons.access_time, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 4),
                Text(
                  sale.formattedDate,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
