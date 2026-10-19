import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiWorkshopContextService {
  Future<String?> getContextForMessage(String message) async {
    final folio = _extractOrderFolio(message);
    final includeMonthlyStats = _asksAboutMonthlyStats(message);
    final includePendingOrders = _asksAboutPendingOrders(message);
    final includeOrderList =
        !includePendingOrders && _asksAboutOrderList(message);
    if (folio == null &&
        !includeMonthlyStats &&
        !includePendingOrders &&
        !includeOrderList) {
      return null;
    }

    final prefs = await SharedPreferences.getInstance();
    final tallerId = prefs.getString('taller_id');
    if (tallerId == null || tallerId.trim().isEmpty) {
      throw StateError(
        'No se encontró el taller activo. Cierra sesión e inicia sesión de nuevo.',
      );
    }

    final ordersSnapshot = await FirebaseFirestore.instance
        .collection('ordenes_trabajo')
        .where('taller_id', isEqualTo: tallerId)
        .get();
    final orders = ordersSnapshot.docs
        .map((doc) => {...doc.data(), '_document_id': doc.id})
        .toList(growable: false);

    final contextSections = <String>[];
    if (folio != null) {
      final matches = orders.where((order) {
        final storedFolio = order['folio']?.toString() ?? '';
        return _digitsOnly(storedFolio) == folio;
      }).toList();

      if (matches.isEmpty) {
        contextSections.add(
          'Búsqueda de orden solicitada: no se encontró el folio $folio '
          'entre las órdenes disponibles del taller activo.',
        );
      } else {
        contextSections.addAll(matches.map(_formatOrder));
      }
    }

    if (includePendingOrders) {
      contextSections.add(_formatPendingOrders(orders));
    } else if (includeOrderList) {
      contextSections.add(_formatOrderList(orders));
    }

    if (includeMonthlyStats) {
      contextSections.add(_formatMonthlyStats(orders, DateTime.now()));
    }

    return contextSections.join('\n\n');
  }

  String? _extractOrderFolio(String message) {
    final patterns = [
      RegExp(r'\bORD[-\s#:]*(\d{3,})\b', caseSensitive: false),
      RegExp(
        r'\borden(?:\s+(?:n[uú]m(?:ero)?\.?))?[\s#:-]*(\d{3,})\b',
        caseSensitive: false,
      ),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(message);
      if (match != null) return match.group(1);
    }
    return null;
  }

  bool _asksAboutMonthlyStats(String message) {
    final normalizedMessage = _normalize(message);
    return RegExp(
      r'estadist|ingresos?|ventas?|resumen del mes|ordenes del mes|este mes|como va el taller',
    ).hasMatch(normalizedMessage);
  }

  bool _asksAboutPendingOrders(String message) {
    final normalizedMessage = _normalize(message);
    return RegExp(r'\bpendient(?:e|es)\b').hasMatch(normalizedMessage) &&
        RegExp(r'\borden(?:es)?\b').hasMatch(normalizedMessage);
  }

  bool _asksAboutOrderList(String message) {
    final normalizedMessage = _normalize(message);
    final mentionsOrders = RegExp(
      r'\borden(?:es)?\b',
    ).hasMatch(normalizedMessage);
    if (!mentionsOrders) return false;

    return RegExp(
      r'\b(ordenes|mis|tengo|mostrar|muestrame|ver|lista|listar|listado|'
      r'consultar|consulta|cuales|cuantas|cuantos|activas|abiertas|'
      r'proceso|reparacion|taller)\b',
    ).hasMatch(normalizedMessage);
  }

  String _normalize(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp(r'[áàä]'), 'a')
        .replaceAll(RegExp(r'[éèë]'), 'e')
        .replaceAll(RegExp(r'[íìï]'), 'i')
        .replaceAll(RegExp(r'[óòö]'), 'o')
        .replaceAll(RegExp(r'[úùü]'), 'u')
        .replaceAll('ñ', 'n');
  }

  String _formatPendingOrders(List<Map<String, dynamic>> orders) {
    final pendingOrders =
        orders.where((order) {
          final status = _value(
            order['estado'],
            fallback: 'Pendiente',
          ).toLowerCase();
          return status == 'pendiente';
        }).toList()..sort((first, second) {
          final firstDate = _asDate(first['fecha_orden']);
          final secondDate = _asDate(second['fecha_orden']);
          if (firstDate == null) return secondDate == null ? 0 : 1;
          if (secondDate == null) return -1;
          return secondDate.compareTo(firstDate);
        });

    if (pendingOrders.isEmpty) {
      return 'Órdenes pendientes del taller activo: no hay órdenes con estado '
          '"Pendiente" en los datos consultados.';
    }

    const maxOrdersInContext = 20;
    final visibleOrders = pendingOrders.take(maxOrdersInContext);
    return [
      'Órdenes pendientes del taller activo: ${pendingOrders.length}. '
          'Se muestran primero las más recientes:',
      ...visibleOrders.map(_formatOrder),
      if (pendingOrders.length > maxOrdersInContext)
        'Se omitieron ${pendingOrders.length - maxOrdersInContext} órdenes '
            'más antiguas para mantener breve el contexto.',
    ].join('\n\n');
  }

  String _formatOrderList(List<Map<String, dynamic>> orders) {
    final sortedOrders = orders.toList()
      ..sort((first, second) {
        final firstDate = _asDate(first['fecha_orden']);
        final secondDate = _asDate(second['fecha_orden']);
        if (firstDate == null) return secondDate == null ? 0 : 1;
        if (secondDate == null) return -1;
        return secondDate.compareTo(firstDate);
      });
    if (sortedOrders.isEmpty) {
      return 'Órdenes del taller activo: no hay registros en la base de datos.';
    }

    const maxOrdersInContext = 20;
    return [
      'Órdenes del taller activo: ${sortedOrders.length}. '
          'Se muestran primero las más recientes:',
      ...sortedOrders.take(maxOrdersInContext).map(_formatOrder),
      if (sortedOrders.length > maxOrdersInContext)
        'Se omitieron ${sortedOrders.length - maxOrdersInContext} órdenes '
            'más antiguas para mantener breve el contexto.',
    ].join('\n\n');
  }

  String _formatOrder(Map<String, dynamic> order) {
    final vehicle = _asMap(order['vehiculo']);
    final budget = _asMap(order['presupuesto']);
    final faults = order['fallas_multiples'] is List
        ? (order['fallas_multiples'] as List)
        : [order['falla']];
    final faultLines = faults
        .whereType<Map>()
        .map((fault) {
          final description = _value(fault['descripcion']);
          final category = _value(fault['categoria']);
          final priority = _value(fault['prioridad']);
          return [
            if (category.isNotEmpty) 'categoría: $category',
            if (priority.isNotEmpty) 'prioridad: $priority',
            if (description.isNotEmpty) 'descripción: $description',
          ].join(', ');
        })
        .where((line) => line.isNotEmpty)
        .toList();

    final date = _dateString(order['fecha_orden']);
    return [
      'Orden del taller activo (datos consultados en la base de datos):',
      'Folio: ${_value(order['folio'])}',
      if (_value(order['_document_id']).isNotEmpty)
        'Identificador del registro: ${_value(order['_document_id'])}',
      'Estado: ${_value(order['estado'], fallback: 'No especificado')}',
      'Prioridad: ${_value(order['prioridad_general'], fallback: 'No especificada')}',
      if (date.isNotEmpty) 'Fecha de ingreso: $date',
      'Vehículo: ${[_value(vehicle['marca']), _value(vehicle['modelo']), _value(vehicle['anio'])].where((part) => part.isNotEmpty).join(' ')}',
      if (_value(vehicle['kilometraje']).isNotEmpty)
        'Kilometraje: ${_value(vehicle['kilometraje'])}',
      if (faultLines.isNotEmpty) 'Fallas/servicios: ${faultLines.join('; ')}',
      if (budget['costo_estimado'] is num)
        'Costo estimado registrado: \$${budget['costo_estimado']} MXN',
      if (budget['anticipo'] is num)
        'Anticipo registrado: \$${budget['anticipo']} MXN',
      if (order['fecha_entrega_estimada'] != null)
        'Fecha estimada de entrega: ${_dateString(order['fecha_entrega_estimada'])}',
    ].join('\n');
  }

  String _formatMonthlyStats(List<Map<String, dynamic>> orders, DateTime now) {
    var count = 0;
    var completed = 0;
    var inRepair = 0;
    var pending = 0;
    var estimatedTotal = 0.0;
    final categories = <String, int>{};

    for (final order in orders) {
      final date = _asDate(order['fecha_orden']);
      if (date == null || date.year != now.year || date.month != now.month) {
        continue;
      }

      final status = _value(order['estado']).toLowerCase();
      if (status == 'cancelado' || status == 'cancelada') continue;

      count++;
      if (status == 'listo' || status == 'listas') {
        completed++;
      } else if (status == 'en reparación' || status == 'en reparacion') {
        inRepair++;
      } else if (status == 'pendiente') {
        pending++;
      }

      final budget = _asMap(order['presupuesto']);
      final amount = budget['costo_estimado'];
      if (amount is num) estimatedTotal += amount;

      final fault = _asMap(order['falla']);
      final category = _value(fault['categoria'], fallback: 'General');
      categories[category] = (categories[category] ?? 0) + 1;
    }

    final topCategories = categories.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final month = '${now.month.toString().padLeft(2, '0')}/${now.year}';

    return [
      'Resumen de órdenes del taller activo para $month:',
      'Órdenes no canceladas: $count',
      'Listas/completadas: $completed',
      'En reparación: $inRepair',
      'Pendientes: $pending',
      'Suma de costos estimados registrados: '
          '\$${estimatedTotal.toStringAsFixed(2)} MXN '
          '(no representa necesariamente ingresos cobrados).',
      if (topCategories.isNotEmpty)
        'Categorías más frecuentes: ${topCategories.take(5).map((entry) => '${entry.key} (${entry.value})').join(', ')}.',
    ].join('\n');
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  String _value(Object? value, {String fallback = ''}) {
    final result = value?.toString().trim() ?? '';
    return result.isEmpty ? fallback : result;
  }

  String _digitsOnly(String value) => value.replaceAll(RegExp(r'\D'), '');

  DateTime? _asDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _dateString(Object? value) {
    final date = _asDate(value);
    if (date == null) return '';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
