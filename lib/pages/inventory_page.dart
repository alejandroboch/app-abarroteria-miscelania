import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';

class InventoryPage extends StatefulWidget {
  final UserModel currentUser;

  const InventoryPage({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<InventoryPage> createState() => _InventoryPageState();
}

class _InventoryPageState extends State<InventoryPage> {
  List<ProductModel> _products = [];
  bool _isLoading = true;
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  
  // Filtro por stock bajo
  int? _stockFilter;
  final TextEditingController _stockFilterController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _stockFilterController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final products = await FirebaseService.getAllProducts();
      
      setState(() {
        _products = products;
        _isLoading = false;
      });
      
      // Verificar stock bajo en segundo plano (solo para administradores)
      // Esto no bloquea la carga del inventario
      if (widget.currentUser.tipoUsuario == UserType.administrador) {
        NotificationService.checkLowStockAndNotify().catchError((e) {
          print('Error al verificar stock bajo: $e');
        });
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Error al cargar inventario: ${e.toString()}');
    }
  }

  List<ProductModel> get _filteredProducts {
    List<ProductModel> filtered = _products;
    
    // Aplicar filtro de búsqueda
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((product) {
        return product.nombre.toLowerCase().contains(_searchQuery.toLowerCase()) ||
               product.codigoBarras.contains(_searchQuery);
      }).toList();
    }
    
    // Aplicar filtro de stock bajo
    if (_stockFilter != null) {
      filtered = filtered.where((product) => product.cantidad < _stockFilter!).toList();
    }
    
    return filtered;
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

  void _applyStockFilter() {
    final value = _stockFilterController.text.trim();
    if (value.isEmpty) {
      setState(() {
        _stockFilter = null;
      });
    } else {
      final stockValue = int.tryParse(value);
      if (stockValue != null && stockValue > 0) {
        setState(() {
          _stockFilter = stockValue;
        });
      } else {
        _showErrorSnackBar('Ingresa un número válido mayor a 0');
      }
    }
  }

  void _clearStockFilter() {
    setState(() {
      _stockFilter = null;
      _stockFilterController.clear();
    });
  }

  Future<void> _editProductPrice(ProductModel product) async {
    final TextEditingController priceController = TextEditingController(
      text: product.precio.toStringAsFixed(2),
    );

    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Editar Precio - ${product.nombre}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Código de barras: ${product.codigoBarras}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: priceController,
              decoration: InputDecoration(
                labelText: 'Nuevo precio (Q)',
                prefixIcon: Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  child: const Text(
                    'Q',
                    style: TextStyle(
                      color: Colors.grey,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                border: const OutlineInputBorder(),
                prefixText: 'Q',
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'El precio es requerido';
                }
                final price = double.tryParse(value);
                if (price == null || price <= 0) {
                  return 'Ingresa un precio válido';
                }
                return null;
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final newPrice = double.tryParse(priceController.text);
              if (newPrice != null && newPrice > 0) {
                Navigator.pop(context, true);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Ingresa un precio válido'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    if (result == true) {
      try {
        final newPrice = double.parse(priceController.text);
        final updatedProduct = product.copyWith(precio: newPrice);
        
        await FirebaseService.updateProduct(product.codigoBarras, updatedProduct);
        
        setState(() {
          final index = _products.indexWhere((p) => p.codigoBarras == product.codigoBarras);
          if (index != -1) {
            _products[index] = updatedProduct;
          }
        });
        
        _showSuccessSnackBar('Precio actualizado correctamente');
      } catch (e) {
        _showErrorSnackBar('Error al actualizar precio: ${e.toString()}');
      }
    }
  }

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Future<void> _deleteProduct(ProductModel product) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar Eliminación'),
        content: Text('¿Estás seguro de que deseas eliminar el producto "${product.nombre}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await FirebaseService.deleteProduct(product.codigoBarras);
        _showSuccessSnackBar('Producto eliminado exitosamente');
        _loadProducts(); // Recargar la lista
      } catch (e) {
        _showErrorSnackBar('Error al eliminar producto: ${e.toString()}');
      }
    }
  }

  Widget _buildProductCard(ProductModel product) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header con nombre y acciones
            Row(
              children: [
                Expanded(
                  child: Text(
                    product.nombre,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                // Solo mostrar menú de opciones para administradores
                if (widget.currentUser.tipoUsuario == UserType.administrador)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      switch (value) {
                        case 'edit_price':
                          _editProductPrice(product);
                          break;
                        case 'delete':
                          _deleteProduct(product);
                          break;
                      }
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: 'edit_price',
                        child: Row(
                          children: [
                            Icon(Icons.edit, color: const Color(0xFF6F4B9A)), // Morado medio
                            SizedBox(width: 8),
                            Text('Editar Precio', style: TextStyle(color: const Color(0xFF6F4B9A))), // Morado medio
                          ],
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 8),
                            Text('Eliminar', style: TextStyle(color: Colors.red)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Información del producto
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Código:', product.codigoBarras),
                      _buildInfoRow('Precio:', 'Q${product.precio.toStringAsFixed(2)}'),
                      _buildInfoRow('Stock:', '${product.cantidad} unidades'),
                    ],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildInfoRow('Valor Total:', 'Q${product.valorTotalStock.toStringAsFixed(2)}'),
                      if (product.fechaVencimiento != null)
                        _buildInfoRow('Vence:', _formatDate(product.fechaVencimiento!)),
                      _buildStockStatus(product),
                    ],
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 12),
            
            // Barra de estado del stock
            _buildStockBar(product),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStockStatus(ProductModel product) {
    if (product.estaVencido) {
      return const Row(
        children: [
          Icon(Icons.warning, color: Colors.red, size: 16),
          SizedBox(width: 4),
          Flexible(
            child: Text('VENCIDO', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      );
    } else if (product.estaProximoAVencer) {
      return const Row(
        children: [
          Icon(Icons.schedule, color: Colors.orange, size: 16),
          SizedBox(width: 4),
          Flexible(
            child: Text('PRÓXIMO A VENCER', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
          ),
        ],
      );
    } else if (product.cantidad < 10) {
      return const Row(
        children: [
          Icon(Icons.inventory_2, color: Colors.orange, size: 16),
          SizedBox(width: 4),
          Flexible(
            child: Text('STOCK BAJO', style: TextStyle(color: Colors.orange, fontWeight: FontWeight.bold)),
          ),
        ],
      );
    } else {
      return const Row(
        children: [
          Icon(Icons.check_circle, color: Colors.green, size: 16),
          SizedBox(width: 4),
          Flexible(
            child: Text('STOCK OK', style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          ),
        ],
      );
    }
  }

  Widget _buildStockBar(ProductModel product) {
    Color barColor;
    double stockPercentage;
    
    if (product.cantidad == 0) {
      barColor = Colors.red;
      stockPercentage = 0.0;
    } else if (product.cantidad < 10) {
      barColor = Colors.orange;
      stockPercentage = product.cantidad / 10.0;
    } else if (product.cantidad < 50) {
      barColor = Colors.yellow;
      stockPercentage = product.cantidad / 50.0;
    } else {
      barColor = Colors.green;
      stockPercentage = 1.0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nivel de Stock',
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: stockPercentage,
          backgroundColor: Colors.grey[300],
          valueColor: AlwaysStoppedAnimation<Color>(barColor),
          minHeight: 8,
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) {
          setState(() {
            _searchQuery = value;
          });
        },
        decoration: const InputDecoration(
          hintText: 'Buscar por nombre o código de barras...',
          prefixIcon: Icon(Icons.search),
          border: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
    );
  }

  Widget _buildStockFilter() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                controller: _stockFilterController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'Filtrar por stock menor a...',
                  prefixIcon: Icon(Icons.inventory_2, color: Colors.orange),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                onSubmitted: (value) => _applyStockFilter(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton.icon(
            onPressed: _applyStockFilter,
            icon: const Icon(Icons.filter_list, size: 18),
            label: const Text('Filtrar'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6F4B9A),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
          ),
          if (_stockFilter != null) ...[
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _clearStockFilter,
              icon: const Icon(Icons.clear, size: 18),
              label: const Text('Limpiar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[600],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterIndicator() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.orange[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange[300]!),
      ),
      child: Row(
        children: [
          Icon(Icons.filter_alt, color: Colors.orange[700], size: 16),
          const SizedBox(width: 8),
          Text(
            'Mostrando productos con stock menor a $_stockFilter',
            style: TextStyle(
              color: Colors.orange[700],
              fontWeight: FontWeight.w500,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCards() {
    final totalProducts = _products.length;
    final lowStockProducts = _products.where((p) => p.cantidad < 10).length;
    final expiredProducts = _products.where((p) => p.estaVencido).length;
    final totalValue = _products.fold<double>(0, (sum, p) => sum + p.valorTotalStock);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'Productos',
              totalProducts.toString(),
              Icons.inventory,
              const Color(0xFF6F4B9A), // Morado medio
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Stock Bajo',
              lowStockProducts.toString(),
              Icons.warning,
              Colors.orange,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Vencidos',
              expiredProducts.toString(),
              Icons.error,
              Colors.red,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _buildStatCard(
              'Valor Total',
              'Q${totalValue.toStringAsFixed(0)}',
              Icons.attach_money, // No se usa, se reemplaza por "Q"
              Colors.green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            // Mostrar "Q" en lugar del icono para la tarjeta de Valor Total
            title == 'Valor Total' 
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
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 10,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventario'),
        backgroundColor: const Color(0xFF4D2E6F), // Morado oscuro
        foregroundColor: Colors.white,
        actions: [
          // Botón para forzar verificación de stock bajo (solo para administradores)
          if (widget.currentUser.tipoUsuario == UserType.administrador)
            IconButton(
              icon: const Icon(Icons.notifications_active),
              onPressed: () async {
                await NotificationService.checkLowStockAndNotify();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Verificación de stock bajo completada'),
                    backgroundColor: Color(0xFF6F4B9A),
                  ),
                );
              },
              tooltip: 'Verificar Stock Bajo',
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProducts,
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFE9DCC5), // Beige
              Color(0xFFA68CC9), // Lila claro
            ],
          ),
        ),
        child: Column(
          children: [
          _buildSearchBar(),
          _buildStockFilter(),
          if (_stockFilter != null) _buildFilterIndicator(),
          _buildStatsCards(),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : _filteredProducts.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _searchQuery.isEmpty ? Icons.inventory_2 : Icons.search_off,
                              size: 64,
                              color: Colors.grey,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isEmpty
                                  ? 'No hay productos en el inventario'
                                  : 'No se encontraron productos',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey[600],
                              ),
                            ),
                            if (_searchQuery.isEmpty) ...[
                              const SizedBox(height: 8),
                              const Text(
                                'Agrega productos usando el escáner',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ],
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadProducts,
                        child: ListView.builder(
                          itemCount: _filteredProducts.length,
                          itemBuilder: (context, index) {
                            return _buildProductCard(_filteredProducts[index]);
                          },
                        ),
                      ),
          ),
        ],
        ),
      ),
    );
  }
}
