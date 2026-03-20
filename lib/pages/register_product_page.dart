import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/product_model.dart';
import '../services/firebase_service.dart';
import 'barcode_scanner_page.dart';

class RegisterProductPage extends StatefulWidget {
  const RegisterProductPage({Key? key}) : super(key: key);

  @override
  State<RegisterProductPage> createState() => _RegisterProductPageState();
}

class _RegisterProductPageState extends State<RegisterProductPage> {
  final _formKey = GlobalKey<FormState>();
  final _codigoBarrasController = TextEditingController();
  final _nombreController = TextEditingController();
  final _cantidadController = TextEditingController();
  final _precioController = TextEditingController();
  DateTime? _fechaVencimiento;
  bool _isLoading = false;
  bool _tieneFechaVencimiento = false;
  bool _codigoEscaneado = false;

  @override
  void initState() {
    super.initState();
    // Agregar listener para detectar cambios en el código de barras manual
    _codigoBarrasController.addListener(_onBarcodeChanged);
  }

  @override
  void dispose() {
    _codigoBarrasController.removeListener(_onBarcodeChanged);
    _codigoBarrasController.dispose();
    _nombreController.dispose();
    _cantidadController.dispose();
    _precioController.dispose();
    super.dispose();
  }

  Future<void> _scanBarcode() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => BarcodeScannerPage(
          onBarcodeScanned: (barcode) async {
            setState(() {
              _codigoBarrasController.text = barcode;
              _codigoEscaneado = true;
            });
            
            // Verificar inmediatamente si el producto ya existe
            await _checkIfProductExists(barcode);
          },
        ),
      ),
    );
  }

  void _onBarcodeChanged() {
    // Solo verificar si no fue escaneado y el campo tiene al menos 3 caracteres
    if (!_codigoEscaneado && _codigoBarrasController.text.length >= 3) {
      // Usar un debounce para evitar múltiples llamadas
      Future.delayed(const Duration(milliseconds: 500), () {
        if (_codigoBarrasController.text.length >= 3 && !_codigoEscaneado) {
          _checkIfProductExists(_codigoBarrasController.text.trim());
        }
      });
    }
  }

  Future<void> _checkIfProductExists(String barcode) async {
    try {
      final existingProduct = await FirebaseService.getProductByBarcode(barcode);
      
      if (existingProduct != null) {
        // Producto ya existe, mostrar diálogo de cantidad inmediatamente
        await _showAddQuantityDialog(existingProduct);
      }
      // Si no existe, el usuario puede continuar llenando el formulario normalmente
    } catch (e) {
      print('Error al verificar producto existente: $e');
      // En caso de error, permitir continuar con el formulario
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _fechaVencimiento ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)), // 5 años
    );
    if (picked != null && picked != _fechaVencimiento) {
      setState(() {
        _fechaVencimiento = picked;
      });
    }
  }

  Future<void> _registerProduct() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      try {
        // Solo crear producto nuevo (los existentes se manejan automáticamente al escanear)
        await _createNewProduct();
      } catch (e) {
        print('Error al registrar producto: $e');
        _showErrorSnackBar('Error al registrar producto: ${e.toString()}');
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _createNewProduct() async {
    final barcode = _codigoBarrasController.text.trim();
    
    // Verificación adicional para evitar duplicados
    final existingProduct = await FirebaseService.getProductByBarcode(barcode);
    if (existingProduct != null) {
      _showErrorSnackBar('Este producto ya existe. Use "Escanear de nuevo" para agregar cantidad.');
      return;
    }

        // Crear el modelo de producto
        final product = ProductModel(
          codigoBarras: barcode,
          nombre: _nombreController.text.trim(),
          cantidad: int.parse(_cantidadController.text),
          precio: double.parse(_precioController.text),
          fechaVencimiento: _tieneFechaVencimiento ? _fechaVencimiento : null,
        );

    // Guardar en Firebase
    final productId = await FirebaseService.createProduct(product);
    print('Producto registrado con código: $productId');

    // Mostrar mensaje de éxito
    _showSuccessSnackBar('Producto registrado exitosamente');

    // Limpiar formulario
    _clearForm();
  }

  Future<void> _showAddQuantityDialog(ProductModel existingProduct) async {
    final quantityController = TextEditingController();
    DateTime? nuevaFechaVencimiento;
    bool tieneFechaVencimiento = existingProduct.fechaVencimiento != null;
    
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('Producto Ya Existe'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.inventory,
                      size: 40,
                      color: Colors.orange,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Producto: ${existingProduct.nombre}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Código: ${existingProduct.codigoBarras}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Stock actual: ${existingProduct.cantidad} unidades',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      'Precio: Q${existingProduct.precio.toStringAsFixed(2)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (existingProduct.fechaVencimiento != null) ...[
                      Text(
                        'Fecha vencimiento actual: ${_formatDate(existingProduct.fechaVencimiento!)}',
                        style: const TextStyle(fontSize: 12, color: Colors.red),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text(
                      '¿Cuántas unidades desea agregar?',
                      style: TextStyle(
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(
                        labelText: 'Cantidad a agregar',
                        prefixIcon: Icon(Icons.add, size: 20),
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Ingrese la cantidad';
                        }
                        final cantidad = int.tryParse(value);
                        if (cantidad == null || cantidad <= 0) {
                          return 'Cantidad inválida';
                        }
                        return null;
                      },
                    ),
                    
                    // Campo de fecha de vencimiento si el producto ya tiene fecha
                    if (tieneFechaVencimiento) ...[
                      const SizedBox(height: 16),
                      const Text(
                        'Nueva fecha de vencimiento:',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),
                      InkWell(
                        onTap: () async {
                          final DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: nuevaFechaVencimiento ?? DateTime.now().add(const Duration(days: 30)),
                            firstDate: DateTime.now(),
                            lastDate: DateTime.now().add(const Duration(days: 365 * 5)), // 5 años
                          );
                          if (picked != null) {
                            setState(() {
                              nuevaFechaVencimiento = picked;
                            });
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.grey),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 20, color: Colors.grey),
                              const SizedBox(width: 8),
                              Text(
                                nuevaFechaVencimiento != null 
                                    ? _formatDate(nuevaFechaVencimiento!)
                                    : 'Seleccionar fecha',
                                style: TextStyle(
                                  color: nuevaFechaVencimiento != null ? Colors.black : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    _clearForm();
                  },
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: _isLoading ? null : () async {
                    if (quantityController.text.isNotEmpty) {
                      final cantidadAgregar = int.tryParse(quantityController.text);
                      if (cantidadAgregar != null && cantidadAgregar > 0) {
                        Navigator.of(context).pop();
                        setState(() {
                          _isLoading = true;
                        });
                        try {
                          await _addQuantityToExistingProduct(
                            existingProduct, 
                            cantidadAgregar, 
                            nuevaFechaVencimiento
                          );
                        } finally {
                          setState(() {
                            _isLoading = false;
                          });
                        }
                      } else {
                        _showErrorSnackBar('Por favor ingrese una cantidad válida');
                      }
                    } else {
                      _showErrorSnackBar('Por favor ingrese la cantidad a agregar');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    foregroundColor: Colors.white,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : const Text('Agregar al Inventario'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _addQuantityToExistingProduct(ProductModel existingProduct, int cantidadAgregar, [DateTime? nuevaFechaVencimiento]) async {
    try {
      print('Iniciando actualización de producto: ${existingProduct.codigoBarras}');
      print('Cantidad actual: ${existingProduct.cantidad}');
      print('Cantidad a agregar: $cantidadAgregar');
      if (nuevaFechaVencimiento != null) {
        print('Nueva fecha de vencimiento: $nuevaFechaVencimiento');
      }
      
      // Validar que el producto tenga un código de barras válido
      if (existingProduct.codigoBarras.isEmpty) {
        throw Exception('El producto no tiene un código de barras válido');
      }
      
      // Actualizar la cantidad del producto existente y la fecha de vencimiento si se proporciona
      final updatedProduct = existingProduct.copyWith(
        cantidad: existingProduct.cantidad + cantidadAgregar,
        fechaVencimiento: nuevaFechaVencimiento ?? existingProduct.fechaVencimiento,
      );

      print('Nueva cantidad: ${updatedProduct.cantidad}');
      print('Nueva fecha de vencimiento: ${updatedProduct.fechaVencimiento}');
      print('Actualizando en Firebase...');

      await FirebaseService.updateProduct(existingProduct.codigoBarras, updatedProduct);
      
      print('Producto actualizado exitosamente');
      
      String mensaje = 'Se agregaron $cantidadAgregar unidades al inventario. Stock total: ${updatedProduct.cantidad}';
      if (nuevaFechaVencimiento != null) {
        mensaje += '\nFecha de vencimiento actualizada: ${_formatDate(nuevaFechaVencimiento)}';
      }
      
      _showSuccessSnackBar(mensaje);

      // Limpiar formulario
      _clearForm();
    } catch (e) {
      print('Error al actualizar producto: $e');
      print('Stack trace: ${StackTrace.current}');
      _showErrorSnackBar('Error al actualizar inventario: ${e.toString()}');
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

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _clearForm() {
    _codigoBarrasController.clear();
    _nombreController.clear();
    _cantidadController.clear();
    _precioController.clear();
    setState(() {
      _fechaVencimiento = null;
      _tieneFechaVencimiento = false;
      _codigoEscaneado = false;
    });
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registrar Producto'),
        backgroundColor: const Color(0xFF4D2E6F), // Morado oscuro
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16.0, 16.0, 16.0, 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Título
                const Text(
                  'Información del Producto',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF4D2E6F), // Morado oscuro
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 30),

                // Campo Código de Barras
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Código de Barras',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _codigoBarrasController,
                                readOnly: _codigoEscaneado,
                                decoration: InputDecoration(
                                  hintText: _codigoEscaneado ? 'Código escaneado' : 'Escanear o ingresar código',
                                  prefixIcon: Icon(
                                    _codigoEscaneado ? Icons.qr_code_scanner : Icons.qr_code,
                                    color: _codigoEscaneado ? Colors.green : Colors.grey,
                                  ),
                                  border: const OutlineInputBorder(),
                                  filled: true,
                                  fillColor: _codigoEscaneado ? Colors.green.shade50 : Colors.white,
                                  suffixIcon: _codigoEscaneado 
                                      ? const Icon(Icons.check_circle, color: Colors.green)
                                      : null,
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'Por favor ingrese el código de barras';
                                  }
                                  if (value.length < 3) {
                                    return 'El código debe tener al menos 3 caracteres';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton.icon(
                              onPressed: _scanBarcode,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _codigoEscaneado ? const Color(0xFFD06F4B) : const Color(0xFF6F4B9A), // Naranja terroso o Morado medio
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                              ),
                              icon: Icon(_codigoEscaneado ? Icons.refresh : Icons.qr_code_scanner),
                              label: Text(_codigoEscaneado ? 'Escanear de nuevo' : 'Escanear'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Campo Nombre del Producto
                TextFormField(
                  controller: _nombreController,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del Producto',
                    prefixIcon: Icon(Icons.inventory),
                    border: OutlineInputBorder(),
                    filled: true,
                    fillColor: Colors.white,
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Por favor ingrese el nombre del producto';
                    }
                    if (value.length < 2) {
                      return 'El nombre debe tener al menos 2 caracteres';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Campos Cantidad y Precio en fila
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _cantidadController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'Cantidad',
                          prefixIcon: Icon(Icons.numbers),
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingrese cantidad';
                          }
                          final cantidad = int.tryParse(value);
                          if (cantidad == null || cantidad <= 0) {
                            return 'Cantidad inválida';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: TextFormField(
                        controller: _precioController,
                        keyboardType: TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                        ],
                        decoration: InputDecoration(
                          labelText: 'Precio (Q)',
                          prefixIcon: Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            child: Text(
                              'Q',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          border: const OutlineInputBorder(),
                          filled: true,
                          fillColor: Colors.white,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingrese precio';
                          }
                          final precio = double.tryParse(value);
                          if (precio == null || precio <= 0) {
                            return 'Precio inválido';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Switch para Fecha de Vencimiento
                Card(
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              '¿Tiene fecha de vencimiento?',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Switch(
                              value: _tieneFechaVencimiento,
                              onChanged: (value) {
                                setState(() {
                                  _tieneFechaVencimiento = value;
                                  if (!value) {
                                    _fechaVencimiento = null;
                                  }
                                });
                              },
                              activeThumbColor: const Color(0xFF6F4B9A), // Morado medio
                            ),
                          ],
                        ),
                        if (_tieneFechaVencimiento) ...[
                          const SizedBox(height: 16),
                          InkWell(
                            onTap: _selectDate,
                            child: Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.calendar_today, color: Color(0xFF6F4B9A)), // Morado medio
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      _fechaVencimiento != null
                                          ? 'Vence: ${_fechaVencimiento!.day}/${_fechaVencimiento!.month}/${_fechaVencimiento!.year}'
                                          : 'Seleccionar fecha',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: _fechaVencimiento != null 
                                            ? Colors.black 
                                            : Colors.grey,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_drop_down),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // Botones
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _clearForm,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.grey,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text('Limpiar'),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _registerProduct,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4D2E6F), // Morado oscuro
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : const Text('Registrar'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 50), // Espacio adicional al final
              ],
            ),
          ),
        ),
      ),
    );
  }
}