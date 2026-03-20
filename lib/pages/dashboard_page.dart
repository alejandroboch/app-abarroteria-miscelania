import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../models/sale_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';

class DashboardPage extends StatefulWidget {
  final UserModel currentUser;

  const DashboardPage({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  List<SaleModel> _sales = [];
  List<UserModel> _users = [];
  bool _isLoading = true;
  DateTime _selectedDate = DateTime.now();
  String _selectedPeriod = '1'; // 1, 7, 30, 90 días

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      List<SaleModel> sales;
      List<UserModel> users = await FirebaseService.getAllUsers();
      
      // Aplicar filtro de fecha si es necesario
      final days = int.parse(_selectedPeriod);
      final startDate = _selectedDate.subtract(Duration(days: days - 1));
      
      // Obtener todas las ventas y filtrar por fecha
      final allSales = await FirebaseService.getAllSales();
      sales = allSales.where((sale) {
        final saleDate = DateTime(sale.fecha.year, sale.fecha.month, sale.fecha.day);
        final start = DateTime(startDate.year, startDate.month, startDate.day);
        final end = DateTime(_selectedDate.year, _selectedDate.month, _selectedDate.day);
        
        // Verificar si la venta está dentro del rango de fechas (inclusive)
        return saleDate.isAtSameMomentAs(start) || 
               saleDate.isAtSameMomentAs(end) ||
               (saleDate.isAfter(start) && saleDate.isBefore(end));
      }).toList();

      setState(() {
        _sales = sales;
        _users = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _sales = [];
        _users = [];
      });
      _showErrorSnackBar('Error al cargar datos del dashboard: ${e.toString()}');
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      // Recargar los datos con la nueva fecha
      _loadDashboardData();
    }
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


  // Obtener productos más vendidos
  Map<String, int> _getTopSellingProducts() {
    Map<String, int> productSales = {};
    
    for (var sale in _sales) {
      productSales[sale.nombreProducto] = 
          (productSales[sale.nombreProducto] ?? 0) + sale.cantidad;
    }
    
    // Ordenar por cantidad vendida
    var sortedProducts = productSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return Map.fromEntries(sortedProducts.take(5));
  }

  // Obtener ventas por día
  Map<String, double> _getSalesByDay() {
    Map<String, double> dailySales = {};
    
    for (var sale in _sales) {
      String dateKey = DateFormat('dd/MM').format(sale.fecha);
      dailySales[dateKey] = (dailySales[dateKey] ?? 0) + sale.total;
    }
    
    // Ordenar por fecha
    var sortedSales = dailySales.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    
    return Map.fromEntries(sortedSales);
  }

  // Obtener ventas por usuario
  Map<String, double> _getSalesByUser() {
    Map<String, double> userSales = {};
    
    for (var sale in _sales) {
      var user = _users.firstWhere(
        (u) => u.id == sale.idUsuario,
        orElse: () => UserModel(
          id: 0,
          nombre: 'Usuario Desconocido',
          correo: '',
          contrasena: '',
          usuario: '',
          activo: false,
          tipoUsuario: UserType.estandar,
        ),
      );
      
      userSales[user.nombre] = (userSales[user.nombre] ?? 0) + sale.total;
    }
    
    // Ordenar por total de ventas
    var sortedUsers = userSales.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    return Map.fromEntries(sortedUsers);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        backgroundColor: const Color(0xFF4D2E6F), // Morado oscuro
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _loadDashboardData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Filtros
                  _buildFiltersSection(),
                  const SizedBox(height: 20),
                  
                  // Resumen general
                  _buildSummaryCards(),
                  const SizedBox(height: 20),
                  
                  // Gráfica de productos más vendidos
                  _buildTopSellingProductsChart(),
                  const SizedBox(height: 20),
                  
                  // Gráfica de ventas por día
                  _buildSalesByDayChart(),
                  const SizedBox(height: 20),
                  
                  // Gráfica de ventas por usuario
                  _buildSalesByUserChart(),
                ],
              ),
            ),
    );
  }

  Widget _buildFiltersSection() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Filtros',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _selectDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _selectedPeriod,
                    decoration: const InputDecoration(
                      labelText: 'Período',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: '1', child: Text('1 día')),
                      DropdownMenuItem(value: '7', child: Text('7 días')),
                      DropdownMenuItem(value: '30', child: Text('30 días')),
                      DropdownMenuItem(value: '90', child: Text('90 días')),
                    ],
                    onChanged: (value) {
                      setState(() {
                        _selectedPeriod = value!;
                      });
                      // Recargar los datos con el nuevo período
                      _loadDashboardData();
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCards() {
    final totalSales = _sales.fold<double>(0, (sum, sale) => sum + sale.total);
    final totalTransactions = _sales.length;
    final totalProducts = _sales.map((s) => s.nombreProducto).toSet().length;
    final totalUsers = _users.where((u) => u.activo).length;

    return Row(
      children: [
        Expanded(
          child: _buildSummaryCard(
            'Total Ventas',
            'Q${totalSales.toStringAsFixed(2)}',
            Icons.attach_money, // No se usa, se reemplaza por "Q"
            Colors.green,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildSummaryCard(
            'Transacciones',
            totalTransactions.toString(),
            Icons.receipt,
            const Color(0xFF6F4B9A), // Morado medio
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Mostrar "Q" en lugar del icono para la tarjeta de Total Ventas
            title == 'Total Ventas'
                ? Container(
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    child: Text(
                      'Q',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                      ),
                    ),
                  )
                : Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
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
      ),
    );
  }

  Widget _buildTopSellingProductsChart() {
    final topProducts = _getTopSellingProducts();
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Productos Más Vendidos',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (topProducts.isEmpty)
              const Center(
                child: Text('No hay datos de ventas disponibles'),
              )
            else
              ...topProducts.entries.map((entry) {
                final maxValue = topProducts.values.first;
                final percentage = entry.value / maxValue;
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              entry.key,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            '${entry.value} unidades',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: percentage,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation<Color>(const Color(0xFF6F4B9A)), // Morado medio
                      ),
                    ],
                  ),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSalesByDayChart() {
    final dailySales = _getSalesByDay();
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ventas por Día',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (dailySales.isEmpty)
              const Center(
                child: Text('No hay datos de ventas disponibles'),
              )
            else
              ...dailySales.entries.map((entry) {
                final maxValue = dailySales.values.reduce((a, b) => a > b ? a : b);
                final percentage = entry.value / maxValue;
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            entry.key,
                            style: const TextStyle(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            'Q${entry.value.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: percentage,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
                      ),
                    ],
                  ),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSalesByUserChart() {
    final userSales = _getSalesByUser();
    
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Ventas por Usuario',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (userSales.isEmpty)
              const Center(
                child: Text('No hay datos de ventas disponibles'),
              )
            else
              ...userSales.entries.map((entry) {
                final maxValue = userSales.values.first;
                final percentage = entry.value / maxValue;
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              entry.key,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Text(
                            'Q${entry.value.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: percentage,
                        backgroundColor: Colors.grey[300],
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
                      ),
                    ],
                  ),
                );
              }).toList(),
          ],
        ),
      ),
    );
  }
}
