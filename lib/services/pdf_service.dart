import 'dart:io';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../models/product_model.dart';
import '../models/sale_model.dart';
import 'firebase_service.dart';

class PdfService {
  static Future<void> generateSalesReport({
    required DateTime date,
    required String period,
    required UserModel currentUser,
  }) async {
    try {
      print('PdfService: Generando reporte de ventas para período: $period, fecha: $date');
      
      // Obtener ventas según el período
      List<SaleModel> sales = [];
      String periodTitle = '';
      
      switch (period) {
        case 'Día':
          print('PdfService: Obteniendo ventas por día');
          sales = await FirebaseService.getSalesByDate(date);
          periodTitle = DateFormat('dd/MM/yyyy').format(date);
          break;
        case 'Mes':
          print('PdfService: Obteniendo ventas por mes');
          final startOfMonth = DateTime(date.year, date.month, 1);
          final endOfMonth = DateTime(date.year, date.month + 1, 0, 23, 59, 59, 999);
          sales = await FirebaseService.getSalesByDateRange(startOfMonth, endOfMonth);
          periodTitle = DateFormat('MMMM yyyy', 'es').format(date);
          break;
        case 'Año':
          print('PdfService: Obteniendo ventas por año');
          final startOfYear = DateTime(date.year, 1, 1);
          final endOfYear = DateTime(date.year, 12, 31, 23, 59, 59, 999);
          sales = await FirebaseService.getSalesByDateRange(startOfYear, endOfYear);
          periodTitle = date.year.toString();
          break;
      }

      print('PdfService: Se encontraron ${sales.length} ventas para el período $period');
      
      // Calcular totales
      double totalSales = sales.fold(0, (sum, sale) => sum + sale.total);
      int totalTransactions = sales.length;
      
      print('PdfService: Total de ventas: Q${totalSales.toStringAsFixed(2)}, Transacciones: $totalTransactions');

        // Crear PDF con paginación automática
        final pdf = pw.Document();
        
        // Dividir ventas en lotes de 30 por página (formato compacto)
        const int ventasPorPagina = 30;
        final int totalPaginas = (sales.length / ventasPorPagina).ceil();
        
        print('PdfService: Generando $totalPaginas páginas con ${sales.length} ventas');
        
        for (int pagina = 0; pagina < totalPaginas; pagina++) {
          final int inicio = pagina * ventasPorPagina;
          final int fin = (inicio + ventasPorPagina).clamp(0, sales.length);
          final ventasPagina = sales.sublist(inicio, fin);
          
          pdf.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4,
              build: (pw.Context context) {
                return pw.Container(
                  padding: const pw.EdgeInsets.all(20),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // Encabezado (solo en la primera página)
                      if (pagina == 0) ...[
                        pw.Text(
                          'REPORTE DE VENTAS',
                          style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 10),
                        pw.Text(
                          'Período: $periodTitle',
                          style: pw.TextStyle(fontSize: 14),
                        ),
                        pw.SizedBox(height: 20),
                        
                        // Información básica
                        pw.Text('Total de Ventas: Q${totalSales.toStringAsFixed(2)}'),
                        pw.Text('Total de Transacciones: $totalTransactions'),
                        pw.Text('Generado por: ${currentUser.nombre}'),
                        pw.Text('Fecha: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}'),
                        pw.SizedBox(height: 20),
                      ] else ...[
                        // Encabezado simplificado para páginas siguientes
                        pw.Text(
                          'REPORTE DE VENTAS - $periodTitle',
                          style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 10),
                      ],
                      
                      // Lista de ventas
                      if (ventasPagina.isNotEmpty) ...[
                        pw.Text(
                          'DETALLE DE VENTAS:',
                          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 5),
                        ...ventasPagina.map((sale) {
                          return pw.Container(
                            margin: const pw.EdgeInsets.only(bottom: 2),
                            padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: pw.BoxDecoration(
                              border: pw.Border.all(color: PdfColors.grey200, width: 0.5),
                              borderRadius: pw.BorderRadius.circular(1),
                            ),
                            child: pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Expanded(
                                  flex: 4,
                                  child: pw.Text(
                                    sale.nombreProducto,
                                    style: pw.TextStyle(fontSize: 9),
                                  ),
                                ),
                                pw.Expanded(
                                  flex: 1,
                                  child: pw.Text(
                                    'Q${sale.total.toStringAsFixed(2)}',
                                    style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                                    textAlign: pw.TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        
                        // Gran total de la página
                        pw.SizedBox(height: 10),
                        pw.Container(
                          padding: const pw.EdgeInsets.all(8),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.green100,
                            border: pw.Border.all(color: PdfColors.green300),
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                'TOTAL DE ESTA PÁGINA:',
                                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                              ),
                              pw.Text(
                                'Q${ventasPagina.fold(0.0, (sum, sale) => sum + sale.total).toStringAsFixed(2)}',
                                style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        
                        // Gran total general (solo en la última página)
                        if (pagina == totalPaginas - 1) ...[
                          pw.SizedBox(height: 10),
                          pw.Container(
                            padding: const pw.EdgeInsets.all(12),
                            decoration: pw.BoxDecoration(
                              color: PdfColors.blue100,
                              border: pw.Border.all(color: PdfColors.blue400),
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Row(
                              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(
                                  'TOTAL GENERAL:',
                                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                                ),
                                pw.Text(
                                  'Q${totalSales.toStringAsFixed(2)}',
                                  style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                                ),
                              ],
                            ),
                          ),
                        ],
                        
                        // Información de paginación
                        pw.SizedBox(height: 10),
                        pw.Container(
                          padding: const pw.EdgeInsets.all(6),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey100,
                            border: pw.Border.all(color: PdfColors.grey300),
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            'Página ${pagina + 1} de $totalPaginas - Mostrando ventas ${inicio + 1} a ${fin} de $totalTransactions',
                            style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic),
                          ),
                        ),
                      ] else ...[
                        pw.Text(
                          'No se encontraron ventas para el período seleccionado',
                          style: pw.TextStyle(fontSize: 14, fontStyle: pw.FontStyle.italic),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          );
        }

      // Guardar y mostrar PDF
      await _saveAndShowPdf(pdf, 'reporte_ventas_${period.toLowerCase()}_${DateFormat('yyyyMMdd').format(date)}.pdf');
    } catch (e) {
      throw Exception('Error al generar reporte de ventas: $e');
    }
  }

  static Future<void> generateInventoryReport() async {
    try {
      print('PdfService: Generando reporte de inventario...');
      final products = await FirebaseService.getAllProducts();
      
      print('PdfService: Se encontraron ${products.length} productos en el inventario');
      
      // Calcular totales
      double totalValue = products.fold(0, (sum, product) => sum + (product.precio * product.cantidad));
      int totalProducts = products.length;
      int lowStockProducts = products.where((p) => p.cantidad < 2).length;
      
      print('PdfService: Total de productos: $totalProducts, Valor total: Q${totalValue.toStringAsFixed(2)}, Stock bajo: $lowStockProducts');

      final pdf = pw.Document();
      
      // Dividir productos en lotes de 30 por página
      const int productosPorPagina = 30;
      final int totalPaginas = (products.length / productosPorPagina).ceil();
      
      print('PdfService: Generando $totalPaginas páginas con ${products.length} productos');
      
      for (int pagina = 0; pagina < totalPaginas; pagina++) {
        final int inicio = pagina * productosPorPagina;
        final int fin = (inicio + productosPorPagina).clamp(0, products.length);
        final productosPagina = products.sublist(inicio, fin);
        
        print('PdfService: Página ${pagina + 1} - Productos ${inicio + 1} a $fin');
        
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (pw.Context context) {
              return pw.Container(
                padding: const pw.EdgeInsets.all(20),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Encabezado
                    if (pagina == 0) ...[
                      pw.Text(
                        'REPORTE DE INVENTARIO',
                        style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Text(
                        'Total de Productos: $totalProducts',
                        style: pw.TextStyle(fontSize: 14),
                      ),
                      pw.Text(
                        'Valor Total del Inventario: Q${totalValue.toStringAsFixed(2)}',
                        style: pw.TextStyle(fontSize: 14),
                      ),
                      pw.Text(
                        'Productos con Stock Bajo: $lowStockProducts',
                        style: pw.TextStyle(fontSize: 14),
                      ),
                      pw.Text(
                        'Fecha de generación: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                        style: pw.TextStyle(fontSize: 14),
                      ),
                      pw.SizedBox(height: 20),
                    ] else ...[
                      pw.Text(
                        'REPORTE DE INVENTARIO (Continuación)',
                        style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 10),
                    ],
                    
                    // Lista de productos
                    if (productosPagina.isNotEmpty) ...[
                      pw.Text(
                        'LISTA DE PRODUCTOS:',
                        style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 5),
                      ...productosPagina.map((product) {
                        return pw.Container(
                          margin: const pw.EdgeInsets.only(bottom: 2),
                          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey200, width: 0.5),
                            borderRadius: pw.BorderRadius.circular(1),
                          ),
                          child: pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Expanded(
                                flex: 3,
                                child: pw.Text(
                                  product.nombre,
                                  style: pw.TextStyle(fontSize: 9),
                                ),
                              ),
                              pw.Expanded(
                                flex: 1,
                                child: pw.Text(
                                  'Stock: ${product.cantidad}',
                                  style: pw.TextStyle(fontSize: 9),
                                ),
                              ),
                              pw.Expanded(
                                flex: 1,
                                child: pw.Text(
                                  'Q${product.precio.toStringAsFixed(2)}',
                                  style: pw.TextStyle(fontSize: 9),
                                ),
                              ),
                              pw.Expanded(
                                flex: 1,
                                child: pw.Text(
                                  'Q${(product.precio * product.cantidad).toStringAsFixed(2)}',
                                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                                  textAlign: pw.TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      
                      // Información de paginación
                      pw.SizedBox(height: 10),
                      pw.Container(
                        padding: const pw.EdgeInsets.all(6),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.grey100,
                          border: pw.Border.all(color: PdfColors.grey300),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(
                          'Página ${pagina + 1} de $totalPaginas - Mostrando productos ${inicio + 1} a $fin de $totalProducts',
                          style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic),
                        ),
                      ),
                    ] else ...[
                      pw.Text(
                        'No hay productos en el inventario',
                        style: pw.TextStyle(fontSize: 14, fontStyle: pw.FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      }

      await _saveAndShowPdf(pdf, 'reporte_inventario_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf');
    } catch (e) {
      throw Exception('Error al generar reporte de inventario: $e');
    }
  }

  static Future<void> generateSalesByUserReport() async {
    try {
      final users = await FirebaseService.getAllUsers();
      final sales = await FirebaseService.getAllSales();
      
      // Agrupar ventas por usuario
      Map<int, List<SaleModel>> salesByUser = {};
      for (final sale in sales) {
        salesByUser.putIfAbsent(sale.idUsuario, () => []).add(sale);
      }

      final pdf = pw.Document();
      
      pdf.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (pw.Context context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _buildHeader('Reporte de Ventas por Usuario'),
                
                pw.SizedBox(height: 20),
                
                _buildInfoSection([
                  ('Total de Usuarios', users.length.toString()),
                  ('Total de Ventas', sales.length.toString()),
                  ('Fecha de generación', DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())),
                ]),
                
                pw.SizedBox(height: 20),
                
                pw.Text(
                  'Ventas por Usuario',
                  style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 10),
                
                ...users.map((user) {
                  final userSales = salesByUser[user.id] ?? [];
                  final userTotal = userSales.fold(0.0, (sum, sale) => sum + sale.total);
                  
                  return pw.Container(
                    margin: const pw.EdgeInsets.only(bottom: 15),
                    padding: const pw.EdgeInsets.all(10),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey300),
                      borderRadius: pw.BorderRadius.circular(8),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          '${user.nombre} (${user.tipoUsuario})',
                          style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                        ),
                        pw.SizedBox(height: 5),
                        pw.Text('Total de ventas: Q${userTotal.toStringAsFixed(2)}'),
                        pw.Text('Número de transacciones: ${userSales.length}'),
                      ],
                    ),
                  );
                }).toList(),
              ],
            );
          },
        ),
      );

      await _saveAndShowPdf(pdf, 'reporte_ventas_usuario_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf');
    } catch (e) {
      throw Exception('Error al generar reporte de ventas por usuario: $e');
    }
  }

  static Future<void> generateTopProductsReport() async {
    try {
      print('PdfService: Generando reporte de productos más vendidos...');
      final sales = await FirebaseService.getAllSales();
      final products = await FirebaseService.getAllProducts();
      
      print('PdfService: Se encontraron ${sales.length} ventas y ${products.length} productos');
      
      // Crear mapa de productos por código de barras
      Map<String, ProductModel> productMap = {};
      for (final product in products) {
        productMap[product.codigoBarras] = product;
      }
      
      // Contar ventas por producto
      Map<String, int> productSales = {};
      Map<String, double> productRevenue = {};
      
      for (final sale in sales) {
        final product = productMap[sale.codigoBarras];
        if (product != null) {
          productSales[product.nombre] = (productSales[product.nombre] ?? 0) + sale.cantidad;
          productRevenue[product.nombre] = (productRevenue[product.nombre] ?? 0) + sale.total;
        }
      }
      
      print('PdfService: Se encontraron ${productSales.length} productos únicos vendidos');
      
      // Ordenar productos por cantidad vendida
      final sortedProducts = productSales.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      print('PdfService: Productos ordenados por cantidad vendida');
      for (int i = 0; i < sortedProducts.length && i < 5; i++) {
        final product = sortedProducts[i];
        print('PdfService: ${i + 1}. ${product.key} - Cantidad: ${product.value}');
      }

      final pdf = pw.Document();
      
      // Dividir productos en lotes de 30 por página
      const int productosPorPagina = 30;
      final int totalPaginas = (sortedProducts.length / productosPorPagina).ceil();
      
      print('PdfService: Generando $totalPaginas páginas con ${sortedProducts.length} productos');
      
      for (int pagina = 0; pagina < totalPaginas; pagina++) {
        final int inicio = pagina * productosPorPagina;
        final int fin = (inicio + productosPorPagina).clamp(0, sortedProducts.length);
        final productosPagina = sortedProducts.sublist(inicio, fin);
        
        print('PdfService: Página ${pagina + 1} - Productos ${inicio + 1} a $fin');
        
        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (pw.Context context) {
              return pw.Container(
                padding: const pw.EdgeInsets.all(20),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    // Encabezado
                    if (pagina == 0) ...[
                      pw.Text(
                        'PRODUCTOS MÁS VENDIDOS',
                        style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 10),
                      pw.Text(
                        'Total de Productos Vendidos: ${productSales.length}',
                        style: pw.TextStyle(fontSize: 14),
                      ),
                      pw.Text(
                        'Total de Transacciones: ${sales.length}',
                        style: pw.TextStyle(fontSize: 14),
                      ),
                      pw.Text(
                        'Fecha de generación: ${DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now())}',
                        style: pw.TextStyle(fontSize: 14),
                      ),
                      pw.SizedBox(height: 20),
                    ] else ...[
                      pw.Text(
                        'PRODUCTOS MÁS VENDIDOS (Continuación)',
                        style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 10),
                    ],
                    
                    // Lista de productos
                    if (productosPagina.isNotEmpty) ...[
                      pw.Text(
                        'RANKING DE PRODUCTOS:',
                        style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.SizedBox(height: 5),
                      ...productosPagina.asMap().entries.map((entry) {
                        final index = entry.key + inicio + 1;
                        final product = entry.value;
                        final revenue = productRevenue[product.key] ?? 0;
                        
                        return pw.Container(
                          margin: const pw.EdgeInsets.only(bottom: 2),
                          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey200, width: 0.5),
                            borderRadius: pw.BorderRadius.circular(1),
                          ),
                          child: pw.Row(
                            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Expanded(
                                flex: 1,
                                child: pw.Text(
                                  '#$index',
                                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                                ),
                              ),
                              pw.Expanded(
                                flex: 3,
                                child: pw.Text(
                                  product.key,
                                  style: pw.TextStyle(fontSize: 9),
                                ),
                              ),
                              pw.Expanded(
                                flex: 1,
                                child: pw.Text(
                                  '${product.value}',
                                  style: pw.TextStyle(fontSize: 9),
                                ),
                              ),
                              pw.Expanded(
                                flex: 1,
                                child: pw.Text(
                                  'Q${revenue.toStringAsFixed(2)}',
                                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                                  textAlign: pw.TextAlign.right,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                      
                      // Información de paginación
                      pw.SizedBox(height: 10),
                      pw.Container(
                        padding: const pw.EdgeInsets.all(6),
                        decoration: pw.BoxDecoration(
                          color: PdfColors.grey100,
                          border: pw.Border.all(color: PdfColors.grey300),
                          borderRadius: pw.BorderRadius.circular(4),
                        ),
                        child: pw.Text(
                          'Página ${pagina + 1} de $totalPaginas - Mostrando productos ${inicio + 1} a $fin de ${sortedProducts.length}',
                          style: pw.TextStyle(fontSize: 9, fontStyle: pw.FontStyle.italic),
                        ),
                      ),
                    ] else ...[
                      pw.Text(
                        'No hay productos vendidos',
                        style: pw.TextStyle(fontSize: 14, fontStyle: pw.FontStyle.italic),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      }

      await _saveAndShowPdf(pdf, 'reporte_productos_vendidos_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf');
    } catch (e) {
      throw Exception('Error al generar reporte de productos más vendidos: $e');
    }
  }

  static pw.Widget _buildHeader(String title) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(20),
      decoration: pw.BoxDecoration(
        color: PdfColors.purple100,
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        children: [
          pw.Text(
            'Miscelánea Chiqui',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 5),
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildInfoSection(List<(String, String)> info) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(15),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: pw.BorderRadius.circular(8),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: info.map((item) {
          return pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 5),
            child: pw.Row(
              children: [
                pw.SizedBox(
                  width: 150,
                  child: pw.Text(
                    '${item.$1}:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                ),
                pw.Text(item.$2),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }


  static pw.Widget _buildInventoryTable(List<ProductModel> products) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FlexColumnWidth(2),
        1: const pw.FixedColumnWidth(100),
        2: const pw.FixedColumnWidth(60),
        3: const pw.FixedColumnWidth(80),
        4: const pw.FixedColumnWidth(80),
      },
      children: [
        // Encabezados
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Producto', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Código', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Stock', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Precio', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Valor', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
          ],
        ),
        // Datos
        ...products.map((product) {
          return pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(product.nombre),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(product.codigoBarras),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(product.cantidad.toString()),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text('Q${product.precio.toStringAsFixed(2)}'),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text('Q${(product.precio * product.cantidad).toStringAsFixed(2)}'),
              ),
            ],
          );
        }).toList(),
      ],
    );
  }

  static pw.Widget _buildTopProductsTable(List<MapEntry<String, int>> sortedProducts, Map<String, double> productRevenue) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300),
      columnWidths: {
        0: const pw.FixedColumnWidth(30),
        1: const pw.FlexColumnWidth(3),
        2: const pw.FixedColumnWidth(80),
        3: const pw.FixedColumnWidth(80),
      },
      children: [
        // Encabezados
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: PdfColors.grey200),
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('#', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Producto', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Cantidad', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Text('Ingresos', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
            ),
          ],
        ),
        // Datos
        ...sortedProducts.asMap().entries.map((entry) {
          final index = entry.key + 1;
          final product = entry.value;
          final revenue = productRevenue[product.key] ?? 0;
          
          return pw.TableRow(
            children: [
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(index.toString()),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(product.key),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text(product.value.toString()),
              ),
              pw.Padding(
                padding: const pw.EdgeInsets.all(8),
                child: pw.Text('Q${revenue.toStringAsFixed(2)}'),
              ),
            ],
          );
        }).toList(),
      ],
    );
  }

  static Future<void> _saveAndShowPdf(pw.Document pdf, String fileName) async {
    try {
      // Mostrar el PDF
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: fileName,
      );
    } catch (e) {
      throw Exception('Error al mostrar PDF: $e');
    }
  }
}
