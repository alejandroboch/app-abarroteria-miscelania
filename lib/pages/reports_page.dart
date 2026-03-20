import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/user_model.dart';
import '../services/firebase_service.dart';
import '../services/pdf_service.dart';

class ReportsPage extends StatefulWidget {
  final UserModel currentUser;

  const ReportsPage({super.key, required this.currentUser});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  DateTime? _selectedDate;
  String _selectedPeriod = 'Día';
  bool _isGenerating = false;

  final List<String> _periods = ['Día', 'Mes', 'Año'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes'),
        backgroundColor: const Color(0xFF4D2E6F), // Morado oscuro
        foregroundColor: Colors.white,
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE9DCC5), Color(0xFFA68CC9)], // Beige y Lila claro
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Título principal
              const Text(
                'Generar Reportes en PDF',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF4D2E6F), // Morado oscuro
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Selecciona el tipo de reporte que deseas generar',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[700],
                ),
              ),
              const SizedBox(height: 24),

              // Reporte de Ventas por Fecha
              _buildReportCard(
                title: 'Ventas por Fecha',
                description: 'Genera un reporte de ventas para un período específico',
                icon: Icons.calendar_today,
                color: const Color(0xFF6F4B9A), // Morado medio
                onTap: _showSalesDateDialog,
              ),

              const SizedBox(height: 16),

              // Reporte de Inventario
              _buildReportCard(
                title: 'Inventario Completo',
                description: 'Lista todos los productos con sus cantidades y precios',
                icon: Icons.inventory,
                color: const Color(0xFFD06F4B), // Naranja terroso
                onTap: _generateInventoryReport,
              ),

              const SizedBox(height: 16),

              // Reporte de Ventas por Usuario
              _buildReportCard(
                title: 'Ventas por Usuario',
                description: 'Muestra las ventas realizadas por cada usuario',
                icon: Icons.person,
                color: const Color(0xFF8B4513), // Marrón cálido
                onTap: _generateSalesByUserReport,
              ),

              const SizedBox(height: 16),

              // Reporte de Productos Más Vendidos
              _buildReportCard(
                title: 'Productos Más Vendidos',
                description: 'Ranking de productos con mayor cantidad vendida',
                icon: Icons.trending_up,
                color: const Color(0xFF2E8B57), // Verde
                onTap: _generateTopProductsReport,
              ),

              const SizedBox(height: 24),

              // Indicador de carga
              if (_isGenerating)
                const Center(
                  child: Column(
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6F4B9A)),
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Generando reporte...',
                        style: TextStyle(
                          fontSize: 16,
                          color: Color(0xFF4D2E6F),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildReportCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: _isGenerating ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withOpacity(0.1),
                color.withOpacity(0.05),
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4D2E6F),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward_ios,
                color: _isGenerating ? Colors.grey : color,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSalesDateDialog() {
    String tempSelectedPeriod = _selectedPeriod;
    DateTime? tempSelectedDate = _selectedDate;
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Seleccionar Período'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Selector de período
              DropdownButtonFormField<String>(
                value: tempSelectedPeriod,
                decoration: const InputDecoration(
                  labelText: 'Período',
                  border: OutlineInputBorder(),
                ),
                items: _periods.map((period) {
                  return DropdownMenuItem(
                    value: period,
                    child: Text(period),
                  );
                }).toList(),
                onChanged: (value) {
                  setDialogState(() {
                    tempSelectedPeriod = value!;
                  });
                },
              ),
              const SizedBox(height: 16),
              // Selector de fecha
              ListTile(
                leading: const Icon(Icons.calendar_today),
                title: Text(tempSelectedDate == null
                    ? 'Seleccionar fecha'
                    : DateFormat('dd/MM/yyyy').format(tempSelectedDate!)),
                onTap: () async {
                  final date = await showDatePicker(
                    context: context,
                    initialDate: tempSelectedDate ?? DateTime.now(),
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (date != null) {
                    setDialogState(() {
                      tempSelectedDate = date;
                    });
                  }
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: tempSelectedDate == null
                  ? null
                  : () {
                      setState(() {
                        _selectedPeriod = tempSelectedPeriod;
                        _selectedDate = tempSelectedDate;
                      });
                      Navigator.of(context).pop();
                      _generateSalesReport();
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6F4B9A),
                foregroundColor: Colors.white,
              ),
              child: const Text('Generar'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateSalesReport() async {
    if (_selectedDate == null) return;

    setState(() {
      _isGenerating = true;
    });

    try {
      await PdfService.generateSalesReport(
        date: _selectedDate!,
        period: _selectedPeriod,
        currentUser: widget.currentUser,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reporte de ventas generado exitosamente'),
            backgroundColor: Color(0xFF6F4B9A),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar reporte: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Future<void> _generateInventoryReport() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      await PdfService.generateInventoryReport();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reporte de inventario generado exitosamente'),
            backgroundColor: Color(0xFFD06F4B),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar reporte: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Future<void> _generateSalesByUserReport() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      await PdfService.generateSalesByUserReport();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reporte de ventas por usuario generado exitosamente'),
            backgroundColor: Color(0xFF8B4513),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar reporte: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }

  Future<void> _generateTopProductsReport() async {
    setState(() {
      _isGenerating = true;
    });

    try {
      await PdfService.generateTopProductsReport();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reporte de productos más vendidos generado exitosamente'),
            backgroundColor: Color(0xFF2E8B57),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al generar reporte: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
        });
      }
    }
  }
}
