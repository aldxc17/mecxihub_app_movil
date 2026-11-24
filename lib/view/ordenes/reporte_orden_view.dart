import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart'; // 🛑 NECESARIO PARA DESCARGAR IMÁGENES DE RED EN EL PDF
import 'package:share_plus/share_plus.dart';

class ReporteOrdenView extends StatefulWidget {
  final String docId;
  final Map<String, dynamic> datosOrden;

  const ReporteOrdenView({
    super.key,
    required this.docId,
    required this.datosOrden,
  });

  @override
  State<ReporteOrdenView> createState() => _ReporteOrdenViewState();
}

class _ReporteOrdenViewState extends State<ReporteOrdenView> {
  Map<String, dynamic> _infoTaller = {
    'nombre': 'La esquina',
    'direccion': 'Taller Automotriz',
    'telefono': '9192063705',
    'correo': 'admin@taller.com',
    'logo': '',
  };
  bool _isLoadingTaller = true;

  @override
  void initState() {
    super.initState();
    _cargarDatosTaller();
  }

  Future<void> _cargarDatosTaller() async {
    try {
      String? tallerId = widget.datosOrden['taller_id']?.toString();

      if (tallerId == null || tallerId.isEmpty) {
        final User? user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          final userQuery = await FirebaseFirestore.instance
              .collection('usuarios')
              .where('email', isEqualTo: user.email)
              .limit(1)
              .get();
          if (userQuery.docs.isNotEmpty) {
            tallerId = userQuery.docs.first.data()['taller_id']?.toString();
          }
        }
      }

      tallerId ??= 'taller_01';

      final tallerDoc = await FirebaseFirestore.instance
          .collection('talleres')
          .doc(tallerId)
          .get();

      if (tallerDoc.exists && tallerDoc.data() != null) {
        final data = tallerDoc.data()!;
        if (mounted) {
          setState(() {
            _infoTaller = {
              'nombre': data['nombre'] ?? data['nombre_taller'] ?? 'La esquina',
              'direccion':
                  data['direccion'] ?? data['ubicacion'] ?? 'Taller Automotriz',
              'telefono': data['telefono'] ?? '9192063705',
              'correo': data['email'] ?? data['correo'] ?? 'admin@taller.com',
              // 🛑 PRIORIDAD A logo_url COMO LO GUARDA TU TALLER
              'logo':
                  data['logo_url'] ?? data['foto_url'] ?? data['logo'] ?? '',
            };
            _isLoadingTaller = false;
          });
        }
      } else {
        if (mounted) setState(() => _isLoadingTaller = false);
      }
    } catch (e) {
      debugPrint('Error cargando taller: $e');
      if (mounted) setState(() => _isLoadingTaller = false);
    }
  }

  // 🖼️ HELPER ASÍNCRONO PARA LOGO CON BORDES REDONDEADOS (SOPORTA URL DE RED Y BASE64)
  Future<pw.Widget> _buildPdfLogo(String logoStr) async {
    if (logoStr.isEmpty) return pw.Container();
    try {
      if (logoStr.startsWith('data:image')) {
        final bytes = base64Decode(logoStr.split(',').last);
        return pw.ClipRRect(
          horizontalRadius: 6,
          verticalRadius: 6,
          child: pw.Image(
            pw.MemoryImage(bytes),
            width: 45,
            height: 45,
            fit: pw.BoxFit.cover,
          ),
        );
      } else if (logoStr.startsWith('http')) {
        // 🛑 Descarga los bytes físicos para que el archivo PDF compartido no pierda la imagen
        final netImage = await networkImage(logoStr);
        return pw.ClipRRect(
          horizontalRadius: 6,
          verticalRadius: 6,
          child: pw.Image(
            netImage,
            width: 45,
            height: 45,
            fit: pw.BoxFit.cover,
          ),
        );
      }
      return pw.Container(width: 45, height: 45, color: PdfColors.grey200);
    } catch (_) {
      return pw.Container();
    }
  }

  Widget _buildUiLogo(String logoStr) {
    if (logoStr.isEmpty) return const SizedBox.shrink();
    if (logoStr.startsWith('data:image')) {
      try {
        return ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.memory(
            base64Decode(logoStr.split(',').last),
            width: 45,
            height: 45,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {
        return const SizedBox.shrink();
      }
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.network(
        logoStr,
        width: 45,
        height: 45,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }

  // 📅 HELPER PARA FORMATEAR FECHA
  String _obtenerFechaTexto(dynamic fechaFirestore, dynamic dateStr) {
    if (fechaFirestore != null && fechaFirestore is Timestamp) {
      final DateTime dt = fechaFirestore.toDate();
      final List<String> meses = [
        'ene',
        'feb',
        'mar',
        'abr',
        'may',
        'jun',
        'jul',
        'ago',
        'sep',
        'oct',
        'nov',
        'dic',
      ];
      final String mes = meses[dt.month - 1];
      final int hora = dt.hour > 12
          ? dt.hour - 12
          : (dt.hour == 0 ? 12 : dt.hour);
      final String amPm = dt.hour >= 12 ? 'PM' : 'AM';
      final String minutos = dt.minute.toString().padLeft(2, '0');
      return '${dt.day.toString().padLeft(2, '0')} $mes ${dt.year} - $hora:$minutos $amPm';
    }
    return dateStr?.toString() ?? 'Fecha no disponible';
  }

  // 📄 GENERAR PDF CON DISEÑO ESTILO "LA ESQUINA"
  Future<pw.Document> _generarPdf() async {
    final pdf = pw.Document();

    final folio = widget.datosOrden['folio']?.toString() ?? widget.docId;
    final cliente =
        widget.datosOrden['cliente_nombre']?.toString() ?? 'Cliente sin nombre';
    final telefonoCliente =
        widget.datosOrden['cliente_telefono']?.toString() ?? 'No registrado';
    final estado = widget.datosOrden['estado']?.toString() ?? 'Pendiente';
    final fechaTexto = _obtenerFechaTexto(
      widget.datosOrden['fecha_orden'],
      widget.datosOrden['dateStr'],
    );
    final creadoPor =
        widget.datosOrden['creado_por']?.toString() ?? 'Administrador';
    final prioridad =
        widget.datosOrden['prioridad_general']?.toString() ?? 'Media';

    final vehiculo =
        widget.datosOrden['vehiculo'] as Map<String, dynamic>? ?? {};
    final marca = vehiculo['marca'] ?? '';
    final modelo = vehiculo['modelo'] ?? '';
    final anio = vehiculo['anio'] ?? '';
    final placas = vehiculo['placas'] ?? 'S/P';

    final fallas =
        widget.datosOrden['fallas_multiples'] as List<dynamic>? ?? [];
    final presupuesto =
        widget.datosOrden['presupuesto'] as Map<String, dynamic>? ?? {};
    final costoEstimado =
        (presupuesto['costo_estimado'] as num?)?.toDouble() ?? 0.0;
    final anticipo = (presupuesto['anticipo'] as num?)?.toDouble() ?? 0.0;
    final precioFinal = costoEstimado;

    final nombreTaller = _infoTaller['nombre'] ?? 'La esquina';
    final direccionTaller = _infoTaller['direccion'] ?? 'Taller Automotriz';
    final telefonoTaller = _infoTaller['telefono'] ?? '9192063705';
    final correoTaller = _infoTaller['correo'] ?? 'admin@taller.com';
    final logoTaller = _infoTaller['logo']?.toString() ?? '';

    // 🛑 CARGAMOS EL LOGO DE FORMA ASÍNCRONA PARA EL PDF COMPARTIDO
    pw.Widget logoWidget = pw.Container();
    if (logoTaller.isNotEmpty) {
      logoWidget = await _buildPdfLogo(logoTaller);
    }

    const primaryColor = PdfColor.fromInt(0xFF0A192F);
    const lightBg = PdfColor.fromInt(0xFFF4F6F9);

    final now = DateTime.now();
    final fechaActualStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.letter,
        margin: const pw.EdgeInsets.all(24),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // 🔝 ENCABEZADO: Logo + Taller Izquierda / Caja Orden Derecha
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (logoTaller.isNotEmpty) ...[
                          logoWidget,
                          pw.SizedBox(width: 10),
                        ],
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                nombreTaller,
                                style: pw.TextStyle(
                                  color: primaryColor,
                                  fontSize: 18,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.SizedBox(height: 4),
                              pw.Text(
                                'Dirección: $direccionTaller',
                                style: const pw.TextStyle(
                                  fontSize: 8.5,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.Text(
                                'Teléfono: $telefonoTaller',
                                style: const pw.TextStyle(
                                  fontSize: 8.5,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.Text(
                                'Correo: $correoTaller',
                                style: const pw.TextStyle(
                                  fontSize: 8.5,
                                  color: PdfColors.grey700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Container(
                    width: 175,
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: pw.BoxDecoration(
                      border: pw.Border.all(color: PdfColors.grey400, width: 1),
                      borderRadius: pw.BorderRadius.circular(6),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.center,
                      children: [
                        pw.Text(
                          'ORDEN DE TRABAJO',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          folio,
                          style: pw.TextStyle(
                            fontSize: 10,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          fechaTexto,
                          style: const pw.TextStyle(
                            fontSize: 8,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.Divider(color: PdfColors.grey300, height: 6),
                        pw.Text(
                          'Creado por: $creadoPor',
                          style: const pw.TextStyle(
                            fontSize: 7.5,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.Text(
                          'Prioridad: $prioridad',
                          style: pw.TextStyle(
                            fontSize: 7.5,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),
              pw.Divider(color: PdfColors.grey400, thickness: 0.8),
              pw.SizedBox(height: 10),

              // 🪪 DATOS CLIENTE Y VEHÍCULO
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'DATOS DEL CLIENTE',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          pw.Divider(color: PdfColors.grey200, height: 8),
                          pw.Row(
                            children: [
                              pw.SizedBox(
                                width: 50,
                                child: pw.Text(
                                  'Nombre:',
                                  style: const pw.TextStyle(
                                    fontSize: 8.5,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ),
                              pw.Expanded(
                                child: pw.Text(
                                  cliente,
                                  style: pw.TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 3),
                          pw.Row(
                            children: [
                              pw.SizedBox(
                                width: 50,
                                child: pw.Text(
                                  'Teléfono:',
                                  style: const pw.TextStyle(
                                    fontSize: 8.5,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ),
                              pw.Expanded(
                                child: pw.Text(
                                  telefonoCliente,
                                  style: pw.TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'DATOS DEL VEHÍCULO',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          pw.Divider(color: PdfColors.grey200, height: 8),
                          pw.Row(
                            children: [
                              pw.SizedBox(
                                width: 50,
                                child: pw.Text(
                                  'Vehículo:',
                                  style: const pw.TextStyle(
                                    fontSize: 8.5,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ),
                              pw.Expanded(
                                child: pw.Text(
                                  '$marca $modelo $anio'.trim(),
                                  style: pw.TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          pw.SizedBox(height: 3),
                          pw.Row(
                            children: [
                              pw.SizedBox(
                                width: 50,
                                child: pw.Text(
                                  'Placas:',
                                  style: const pw.TextStyle(
                                    fontSize: 8.5,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ),
                              pw.Expanded(
                                child: pw.Text(
                                  placas,
                                  style: pw.TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),

              // 🛠️ FALLAS Y SERVICIOS TÍTULO
              pw.Text(
                'FALLAS Y SERVICIOS',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              pw.SizedBox(height: 6),

              // 📊 TABLA DE SERVICIOS
              pw.Table(
                border: pw.TableBorder.all(
                  color: PdfColors.grey300,
                  width: 0.4,
                ),
                columnWidths: {
                  0: const pw.FixedColumnWidth(28),
                  1: const pw.FlexColumnWidth(2),
                  2: const pw.FlexColumnWidth(3),
                  3: const pw.FixedColumnWidth(75),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: primaryColor),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          '#',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          'CATEGORÍA',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          'DESCRIPCIÓN',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Text(
                          'PRECIO',
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (fallas.isEmpty)
                    pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text(
                            '1',
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text(
                            'General',
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text(
                            'Sin especificar',
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(6),
                          child: pw.Text(
                            '\$0.00',
                            textAlign: pw.TextAlign.right,
                            style: const pw.TextStyle(fontSize: 8.5),
                          ),
                        ),
                      ],
                    )
                  else
                    ...fallas.asMap().entries.map((entry) {
                      final idx = entry.key + 1;
                      final f = entry.value as Map<String, dynamic>;
                      final cat = f['categoria']?.toString() ?? '-';
                      final desc = f['descripcion']?.toString() ?? '-';
                      final price = (f['precio'] as num?)?.toDouble() ?? 0.0;
                      return pw.TableRow(
                        decoration: pw.BoxDecoration(
                          color: idx.isEven ? lightBg : PdfColors.white,
                        ),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(
                              '$idx',
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(
                              cat,
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(
                              desc,
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(6),
                            child: pw.Text(
                              '\$${price.toStringAsFixed(2)}',
                              textAlign: pw.TextAlign.right,
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                          ),
                        ],
                      );
                    }),
                ],
              ),
              pw.SizedBox(height: 10),

              // 💰 RESUMEN FINANCIERO
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.SizedBox(
                    width: 175,
                    child: pw.Column(
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'Costo estimado:',
                              style: const pw.TextStyle(
                                fontSize: 8.5,
                                color: PdfColors.grey700,
                              ),
                            ),
                            pw.Text(
                              '\$${costoEstimado.toStringAsFixed(2)}',
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                          ],
                        ),
                        pw.SizedBox(height: 3),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'Anticipo:',
                              style: const pw.TextStyle(
                                fontSize: 8.5,
                                color: PdfColors.grey700,
                              ),
                            ),
                            pw.Text(
                              '\$${anticipo.toStringAsFixed(2)}',
                              style: const pw.TextStyle(fontSize: 8.5),
                            ),
                          ],
                        ),
                        pw.Divider(color: PdfColors.grey300, height: 6),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 4,
                          ),
                          decoration: pw.BoxDecoration(
                            color: const PdfColor.fromInt(0xFFE8EEF5),
                            borderRadius: pw.BorderRadius.circular(3),
                          ),
                          child: pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                'PRECIO FINAL:',
                                style: pw.TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: pw.FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                              pw.Text(
                                '\$${precioFinal.toStringAsFixed(2)}',
                                style: pw.TextStyle(
                                  fontSize: 8.5,
                                  fontWeight: pw.FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),

              // 📅 FECHA DE ENTREGA & ESTADO ACTUAL
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'FECHA DE ORDEN / ENTREGA',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          pw.Divider(color: PdfColors.grey200, height: 6),
                          pw.Center(
                            child: pw.Column(
                              children: [
                                pw.Text(
                                  fechaTexto,
                                  style: pw.TextStyle(
                                    fontSize: 9,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                                pw.Text(
                                  'Generado el $fechaActualStr',
                                  style: const pw.TextStyle(
                                    fontSize: 6.5,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'ESTADO ACTUAL',
                            style: pw.TextStyle(
                              fontSize: 8,
                              fontWeight: pw.FontWeight.bold,
                              color: primaryColor,
                            ),
                          ),
                          pw.Divider(color: PdfColors.grey200, height: 6),
                          pw.Center(
                            child: pw.Padding(
                              padding: const pw.EdgeInsets.symmetric(
                                vertical: 3,
                              ),
                              child: pw.Text(
                                estado,
                                style: pw.TextStyle(
                                  fontSize: 11,
                                  fontWeight: pw.FontWeight.bold,
                                  color: primaryColor,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              // 📜 TÉRMINOS Y CONDICIONES
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: lightBg,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Text(
                  'Términos y condiciones: El taller no se hace responsable por objetos de valor dejados dentro del vehículo. El presupuesto puede variar si se encuentran fallas adicionales no contempladas en el diagnóstico inicial. El cliente autoriza la realización de los trabajos descritos en esta orden.',
                  style: const pw.TextStyle(
                    fontSize: 6.5,
                    color: PdfColors.grey700,
                  ),
                ),
              ),
              pw.Spacer(),

              // ✍️ FIRMAS
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                children: [
                  pw.Column(
                    children: [
                      pw.Container(
                        width: 150,
                        child: pw.Divider(
                          color: PdfColors.black,
                          thickness: 0.5,
                        ),
                      ),
                      pw.Text(
                        'Firma del Cliente',
                        style: const pw.TextStyle(fontSize: 7.5),
                      ),
                    ],
                  ),
                  pw.Column(
                    children: [
                      pw.Container(
                        width: 150,
                        child: pw.Divider(
                          color: PdfColors.black,
                          thickness: 0.5,
                        ),
                      ),
                      pw.Text(
                        'Firma del Taller',
                        style: const pw.TextStyle(fontSize: 7.5),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 12),

              // 📌 FOOTER
              pw.Center(
                child: pw.Text(
                  'Documento generado por MecxiHub - $fechaActualStr',
                  style: const pw.TextStyle(
                    fontSize: 6.5,
                    color: PdfColors.grey500,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf;
  }

  // 📤 COMPARTIR EL PDF DISEÑADO
  Future<void> _compartirPdf(BuildContext context) async {
    try {
      final pdf = await _generarPdf();
      final bytes = await pdf.save();
      final folio = widget.datosOrden['folio']?.toString() ?? widget.docId;

      final output = await getTemporaryDirectory();
      final file = File('${output.path}/Reporte_Orden_$folio.pdf');
      await file.writeAsBytes(bytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Reporte de Orden de Trabajo #$folio - ${_infoTaller['nombre']}',
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al generar PDF: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF0A192F);
    const Color bgOuter = Color(0xFFE2E8F0);
    const Color lightBg = Color(0xFFF4F6F9);

    final folio = widget.datosOrden['folio']?.toString() ?? widget.docId;
    final cliente =
        widget.datosOrden['cliente_nombre']?.toString() ?? 'Cliente sin nombre';
    final telefonoCliente =
        widget.datosOrden['cliente_telefono']?.toString() ?? 'No registrado';
    final estado = widget.datosOrden['estado']?.toString() ?? 'Pendiente';
    final fechaTexto = _obtenerFechaTexto(
      widget.datosOrden['fecha_orden'],
      widget.datosOrden['dateStr'],
    );
    final creadoPor =
        widget.datosOrden['creado_por']?.toString() ?? 'Administrador';
    final prioridad =
        widget.datosOrden['prioridad_general']?.toString() ?? 'Media';

    final vehiculo =
        widget.datosOrden['vehiculo'] as Map<String, dynamic>? ?? {};
    final marca = vehiculo['marca'] ?? '';
    final modelo = vehiculo['modelo'] ?? '';
    final anio = vehiculo['anio'] ?? '';
    final placas = vehiculo['placas'] ?? 'S/P';

    final fallas =
        widget.datosOrden['fallas_multiples'] as List<dynamic>? ?? [];
    final presupuesto =
        widget.datosOrden['presupuesto'] as Map<String, dynamic>? ?? {};
    final costoEstimado =
        (presupuesto['costo_estimado'] as num?)?.toDouble() ?? 0.0;
    final anticipo = (presupuesto['anticipo'] as num?)?.toDouble() ?? 0.0;
    final precioFinal = costoEstimado;

    final now = DateTime.now();
    final fechaActualStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    final nombreTaller = _infoTaller['nombre'] ?? 'La esquina';
    final direccionTaller = _infoTaller['direccion'] ?? 'Taller Automotriz';
    final telefonoTaller = _infoTaller['telefono'] ?? '9192063705';
    final correoTaller = _infoTaller['correo'] ?? 'admin@taller.com';
    final logoTaller = _infoTaller['logo']?.toString() ?? '';

    return Scaffold(
      backgroundColor: bgOuter,
      appBar: AppBar(
        backgroundColor: primaryDark,
        elevation: 0,
        title: Text(
          'Reporte #$folio',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Compartir PDF diseñado',
            onPressed: () => _compartirPdf(context),
          ),
        ],
      ),
      body: _isLoadingTaller
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16.0),
              child: Center(
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 750),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🔝 ENCABEZADO VISTA
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (logoTaller.isNotEmpty) ...[
                                  _buildUiLogo(logoTaller),
                                  const SizedBox(width: 10),
                                ],
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        nombreTaller,
                                        style: TextStyle(
                                          color: primaryDark,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Padding(
                                            padding: EdgeInsets.only(top: 2),
                                            child: Icon(
                                              Icons.location_on_outlined,
                                              size: 12,
                                              color: Colors.grey,
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              direccionTaller,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey,
                                              ),
                                              softWrap: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.phone_outlined,
                                            size: 12,
                                            color: Colors.grey,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              telefonoTaller,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 2),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.email_outlined,
                                            size: 12,
                                            color: Colors.grey,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              correoTaller,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: Colors.grey,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 145,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: Colors.grey.shade400,
                                width: 1,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                const Text(
                                  'ORDEN DE TRABAJO',
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: primaryDark,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  folio,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  fechaTexto,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 8,
                                    color: Colors.grey,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const Divider(height: 6),
                                Text(
                                  'Creado: $creadoPor',
                                  style: const TextStyle(
                                    fontSize: 7.5,
                                    color: Colors.grey,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  'Prioridad: $prioridad',
                                  style: const TextStyle(
                                    fontSize: 7.5,
                                    fontWeight: FontWeight.bold,
                                    color: primaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: Colors.grey, thickness: 0.8),
                      const SizedBox(height: 10),

                      // 🪪 DATOS CLIENTE Y VEHÍCULO
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'DATOS DEL CLIENTE',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: primaryDark,
                                    ),
                                  ),
                                  const Divider(height: 8),
                                  Row(
                                    children: [
                                      const SizedBox(
                                        width: 55,
                                        child: Text(
                                          'Nombre:',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          cliente,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const SizedBox(
                                        width: 55,
                                        child: Text(
                                          'Teléfono:',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          telefonoCliente,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'DATOS DEL VEHÍCULO',
                                    style: TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: primaryDark,
                                    ),
                                  ),
                                  const Divider(height: 8),
                                  Row(
                                    children: [
                                      const SizedBox(
                                        width: 55,
                                        child: Text(
                                          'Vehículo:',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          '$marca $modelo $anio'.trim(),
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      const SizedBox(
                                        width: 55,
                                        child: Text(
                                          'Placas:',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Text(
                                          placas,
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // 🛠️ FALLAS Y SERVICIOS TÍTULO
                      const Text(
                        'FALLAS Y SERVICIOS',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: primaryDark,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // 📊 TABLA DE SERVICIOS
                      Table(
                        border: TableBorder.all(
                          color: Colors.grey.shade300,
                          width: 0.5,
                        ),
                        columnWidths: const {
                          0: FixedColumnWidth(30),
                          1: FlexColumnWidth(2),
                          2: FlexColumnWidth(3),
                          3: FixedColumnWidth(85),
                        },
                        children: [
                          TableRow(
                            decoration: const BoxDecoration(color: primaryDark),
                            children: [
                              const Padding(
                                padding: EdgeInsets.all(6),
                                child: Text(
                                  '#',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.all(6),
                                child: Text(
                                  'CATEGORÍA',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.all(6),
                                child: Text(
                                  'DESCRIPCIÓN',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(6),
                                child: Text(
                                  'PRECIO',
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (fallas.isEmpty)
                            const TableRow(
                              children: [
                                Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Text(
                                    '1',
                                    style: TextStyle(fontSize: 9),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Text(
                                    'General',
                                    style: TextStyle(fontSize: 9),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Text(
                                    'Sin especificar',
                                    style: TextStyle(fontSize: 9),
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.all(6),
                                  child: Text(
                                    '\$0.00',
                                    textAlign: TextAlign.right,
                                    style: TextStyle(fontSize: 9),
                                  ),
                                ),
                              ],
                            )
                          else
                            ...fallas.asMap().entries.map((entry) {
                              final idx = entry.key + 1;
                              final f = entry.value as Map<String, dynamic>;
                              final cat = f['categoria']?.toString() ?? '-';
                              final desc = f['descripcion']?.toString() ?? '-';
                              final price =
                                  (f['precio'] as num?)?.toDouble() ?? 0.0;
                              return TableRow(
                                decoration: BoxDecoration(
                                  color: idx.isEven ? lightBg : Colors.white,
                                ),
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Text(
                                      '$idx',
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Text(
                                      cat,
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Text(
                                      desc,
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: Text(
                                      '\$${price.toStringAsFixed(2)}',
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  ),
                                ],
                              );
                            }),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // 💰 RESUMEN FINANCIERO
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            width: 190,
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Costo estimado:',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      '\$${costoEstimado.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Anticipo:',
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: Colors.grey,
                                      ),
                                    ),
                                    Text(
                                      '\$${anticipo.toStringAsFixed(2)}',
                                      style: const TextStyle(fontSize: 9),
                                    ),
                                  ],
                                ),
                                const Divider(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8EEF5),
                                    borderRadius: BorderRadius.circular(3),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      const Text(
                                        'PRECIO FINAL:',
                                        style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: primaryDark,
                                        ),
                                      ),
                                      Text(
                                        '\$${precioFinal.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: primaryDark,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // 📅 FECHA ENTREGA & ESTADO ACTUAL
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'FECHA DE ORDEN / ENTREGA',
                                    style: TextStyle(
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                      color: primaryDark,
                                    ),
                                  ),
                                  const Divider(height: 6),
                                  Text(
                                    fechaTexto,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Generado el $fechaActualStr',
                                    style: const TextStyle(
                                      fontSize: 7,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey.shade300),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Column(
                                children: [
                                  const Text(
                                    'ESTADO ACTUAL',
                                    style: TextStyle(
                                      fontSize: 8,
                                      fontWeight: FontWeight.bold,
                                      color: primaryDark,
                                    ),
                                  ),
                                  const Divider(height: 6),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 3,
                                    ),
                                    child: Text(
                                      estado,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: primaryDark,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // 📜 TÉRMINOS Y CONDICIONES
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: lightBg,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Términos y condiciones: El taller no se hace responsable por objetos de valor dejados dentro del vehículo. El presupuesto puede variar si se encuentran fallas adicionales no contempladas en el diagnóstico inicial. El cliente autoriza la realización de los trabajos descritos en esta orden.',
                          style: TextStyle(fontSize: 7, color: Colors.grey),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // ✍️ FIRMAS
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Column(
                            children: [
                              SizedBox(
                                width: 150,
                                child: Divider(
                                  color: Colors.black.withOpacity(0.5),
                                  thickness: 0.5,
                                ),
                              ),
                              const Text(
                                'Firma del Cliente',
                                style: TextStyle(fontSize: 8),
                              ),
                            ],
                          ),
                          Column(
                            children: [
                              SizedBox(
                                width: 150,
                                child: Divider(
                                  color: Colors.black.withOpacity(0.5),
                                  thickness: 0.5,
                                ),
                              ),
                              const Text(
                                'Firma del Taller',
                                style: TextStyle(fontSize: 8),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 📌 FOOTER
                      Center(
                        child: Text(
                          'Documento generado por MecxiHub - $fechaActualStr',
                          style: const TextStyle(
                            fontSize: 7,
                            color: Colors.grey,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
