import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/product_model.dart';
import '../models/sale_model.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/notification_service.dart';
import 'barcode_scanner_page.dart';

class SalesPage extends StatefulWidget {
  final UserModel currentUser;
  
  const SalesPage({Key? key, required this.currentUser}) : super(key: key);

  @override
  State<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends State<SalesPage> {
  final _cantidadController = TextEditingController();
  final _codigoManualController = TextEditingController();
  bool _isLoading = false;
  ProductModel? _selectedProduct;
  int _cantidadVenta = 1;

  @override
  void dispose() {
    _cantidadController.dispose();
    _codigoManualController.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    try {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => BarcodeScannerPage(
            onBarcodeScanned: (barcode) {
              _processBarcode(barcode);
            },
          ),
        ),
      );
    } catch (e) {
      _showErrorSnackBar('Error al escanear código: ${e.toString()}');
    }
  }

  Future<void> _processBarcode(String barcode) async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Buscar el producto por código de barras
      final product = await FirebaseService.getProductByBarcode(barcode);
      
      if (product == null) {
        _showErrorSnackBar('Producto no encontrado en el inventario');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      // Verificar si hay stock disponible
      if (product.cantidad <= 0) {
        _showErrorSnackBar('Producto sin stock disponible');
        setState(() {
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _selectedProduct = product;
        _cantidadVenta = 1;
        _cantidadController.text = '1';
        _isLoading = false;
      });

      _showSuccessSnackBar('Producto encontrado: ${product.nombre}');
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Error al buscar producto: ${e.toString()}');
    }
  }

  Future<void> _processManualCode() async {
    final codigo = _codigoManualController.text.trim();
    
    if (codigo.isEmpty) {
      _showErrorSnackBar('Por favor ingrese un código de barras');
      return;
    }

    await _processBarcode(codigo);
  }

  Future<void> _processSale() async {
    if (_selectedProduct == null) {
      _showErrorSnackBar('Primero debe escanear un producto');
      return;
    }

    if (_cantidadVenta <= 0) {
      _showErrorSnackBar('La cantidad debe ser mayor a 0');
      return;
    }

    if (_cantidadVenta > _selectedProduct!.cantidad) {
      _showErrorSnackBar('No hay suficiente stock. Disponible: ${_selectedProduct!.cantidad}');
      return;
    }

    try {
      setState(() {
        _isLoading = true;
      });

      // Crear la venta
      final sale = SaleModel(
        id: 0, // Se asignará automáticamente
        idUsuario: widget.currentUser.id, // ID del usuario que realiza la venta
        codigoBarras: _selectedProduct!.codigoBarras,
        nombreProducto: _selectedProduct!.nombre,
        cantidad: _cantidadVenta,
        precioUnitario: _selectedProduct!.precio,
        total: _selectedProduct!.precio * _cantidadVenta,
        fecha: DateTime.now(),
      );

      // Guardar la venta
      final saleId = await FirebaseService.createSale(sale);

      // Actualizar el stock del producto
      final updatedProduct = _selectedProduct!.copyWith(
        cantidad: _selectedProduct!.cantidad - _cantidadVenta,
      );
      await FirebaseService.updateProduct(_selectedProduct!.codigoBarras, updatedProduct);

      // Verificar stock bajo después de la venta (solo para administradores)
      if (widget.currentUser.tipoUsuario == UserType.administrador) {
        await NotificationService.checkLowStockAndNotify();
      }

      setState(() {
        _isLoading = false;
      });

      _showSuccessSnackBar('Venta realizada exitosamente. ID: $saleId');
      _clearForm();
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showErrorSnackBar('Error al procesar venta: ${e.toString()}');
    }
  }

  void _clearForm() {
    setState(() {
      _selectedProduct = null;
      _cantidadVenta = 1;
      _cantidadController.clear();
      _codigoManualController.clear();
    });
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

  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Widget _buildProductInfo() {
    if (_selectedProduct == null) {
      return Card(
        margin: const EdgeInsets.all(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.qr_code_scanner,
                size: 48,
                color: Colors.grey,
              ),
              const SizedBox(height: 12),
              const Text(
                'Escanea un código de barras para comenzar la venta',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'O ingresa el código manualmente:',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _codigoManualController,
                      decoration: const InputDecoration(
                        labelText: 'Código de barras',
                        hintText: 'Ingrese el código',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.edit, size: 20),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      onFieldSubmitted: (value) {
                        _processManualCode();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _processManualCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6F4B9A),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.all(12),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          )
                        : const Icon(Icons.search, size: 20),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.inventory, color: const Color(0xFF6F4B9A)), // Morado medio
                const SizedBox(width: 8),
                const Text(
                  'Producto Seleccionado',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF4D2E6F), // Morado oscuro
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.red),
                  onPressed: _clearForm,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildInfoRow('Nombre:', _selectedProduct!.nombre),
            _buildInfoRow('Código:', _selectedProduct!.codigoBarras),
            _buildInfoRow('Precio:', 'Q${_selectedProduct!.precio.toStringAsFixed(2)}'),
            _buildInfoRow('Stock:', '${_selectedProduct!.cantidad} unidades'),
            const SizedBox(height: 16),
            Row(
              children: [
                const Text(
                  'Cantidad a vender:',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: TextFormField(
                    controller: _cantidadController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                    onChanged: (value) {
                      final cantidad = int.tryParse(value) ?? 0;
                      setState(() {
                        _cantidadVenta = cantidad;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.add),
                      onPressed: () {
                        if (_cantidadVenta < _selectedProduct!.cantidad) {
                          setState(() {
                            _cantidadVenta++;
                            _cantidadController.text = _cantidadVenta.toString();
                          });
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove),
                      onPressed: () {
                        if (_cantidadVenta > 1) {
                          setState(() {
                            _cantidadVenta--;
                            _cantidadController.text = _cantidadVenta.toString();
                          });
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFA68CC9).withOpacity(0.1), // Lila claro
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF6F4B9A).withOpacity(0.3)), // Morado medio
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Total a cobrar:',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    'Q${(_selectedProduct!.precio * _cantidadVenta).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF4D2E6F), // Morado oscuro
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ventas'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _clearForm,
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Botón de escaneo
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _scanBarcode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 3,
                ),
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Icon(Icons.qr_code_scanner, size: 24),
                label: Text(
                  _isLoading ? 'Procesando...' : 'Escanear Código de Barras',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

            // Información del producto
            Expanded(
              child: SingleChildScrollView(
                child: _buildProductInfo(),
              ),
            ),

            // Botones de acción
            if (_selectedProduct != null)
              Container(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _clearForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _processSale,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 3,
                        ),
                        child: _isLoading
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text('Procesando...'),
                                ],
                              )
                            : const Text(
                                'Procesar Venta',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
