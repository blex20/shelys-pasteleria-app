import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'pedido.dart';

class NotificationHelper {
  static final FlutterLocalNotificationsPlugin _notificaciones =
      FlutterLocalNotificationsPlugin();

  static String _formatoAtraso(int minutos) {
    if (minutos < 60) return '$minutos min';
    final horas = minutos ~/ 60;
    final mins = minutos % 60;
    if (mins == 0) return '${horas}hr';
    return '${horas}hr y $mins min';
  }

  static Future<void> init() async {
    // Configuramos la zona horaria para que las 7 PM y 8 AM sean exactas
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('America/Mexico_City'));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);

    // CORRECCIÓN: Ahora se exige la etiqueta "initializationSettings:"
    await _notificaciones.initialize(settings: initSettings);

    // Solicitar permisos en Android 13+
    _notificaciones
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    _notificaciones
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestExactAlarmsPermission();
  }

  // 1. Notificación Inmediata: NUEVO PEDIDO
  static Future<void> notificarNuevoPedido(Pedido pedido) async {
    if (pedido.isBorrador) return;

    // CORRECCIÓN: Agregadas las etiquetas id, title, body y notificationDetails
    await _notificaciones.show(
      id: DateTime.now().millisecond,
      title: '🎂 ¡Nuevo Pedido Registrado!',
      body:
          'Se agregó el pedido de ${pedido.cliente} para el ${pedido.fechaEntrega.day}/${pedido.fechaEntrega.month}.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'canal_saborearte',
          "Avisos Shely's Pastelería",
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );
  }

  // Programar alarmas futuras (7pm, 8am, 1 hora, y Bases)
  static Future<void> programarAvisos(Pedido pedido) async {
    await cancelarAvisos(
      pedido,
    ); // Borramos las anteriores por si se editó la fecha

    if (pedido.isCancelado || pedido.isBorrador) return;

    final ahora = tz.TZDateTime.now(tz.local);
    // Creamos un ID único para cada pedido basado en su fecha de registro
    final idBase =
        (pedido.fechaRegistro.millisecondsSinceEpoch.remainder(10000) * 10);

    if (!pedido.isRealizado) {
      // 2. AVISO 7:00 P.M. (Un día antes)
      var fecha7PM = tz.TZDateTime(
        tz.local,
        pedido.fechaEntrega.year,
        pedido.fechaEntrega.month,
        pedido.fechaEntrega.day,
      ).subtract(const Duration(days: 1)).add(const Duration(hours: 19));
      if (fecha7PM.isAfter(ahora)) {
        await _programarAlarma(
          idBase + 1,
          '⏳ Pedidos para Mañana',
          'Recuerda preparar el pedido de ${pedido.cliente}.',
          fecha7PM,
        );
      }

      // 3. AVISO 8:00 A.M. (Día de la entrega)
      var fecha8AM = tz.TZDateTime(
        tz.local,
        pedido.fechaEntrega.year,
        pedido.fechaEntrega.month,
        pedido.fechaEntrega.day,
        8,
      );
      if (fecha8AM.isAfter(ahora)) {
        await _programarAlarma(
          idBase + 2,
          '🎂 Entregas de HOY',
          'No olvides realizar el pedido de ${pedido.cliente}.',
          fecha8AM,
        );
      }

      // 4. AVISO URGENTE: 1 HORA ANTES
      var fecha1Hora = tz.TZDateTime.from(
        pedido.fechaEntrega.subtract(const Duration(hours: 2)),
        tz.local,
      );
      if (fecha1Hora.isAfter(ahora)) {
        await _programarAlarma(
          idBase + 3,
          '🚨 URGENTE: Entrega en 2 Horas',
          'El pedido de ${pedido.cliente} aún no se marca como realizado.',
          fecha1Hora,
        );
      }
    }

    // 5. AVISO BASE NO DEVUELTA (3 días después a las 12:00 P.M.)
    if (pedido.requiereBase && pedido.isEntregado && !pedido.baseDevuelta) {
      var fechaBase = tz.TZDateTime(
        tz.local,
        pedido.fechaEntrega.year,
        pedido.fechaEntrega.month,
        pedido.fechaEntrega.day + 3,
        12,
      );
      if (fechaBase.isAfter(ahora)) {
        await _programarAlarma(
          idBase + 4,
          '📦 Cobro de Base Pendiente',
          '${pedido.cliente} no ha devuelto la base de \$${pedido.importeBase}.',
          fechaBase,
        );
      }
    }
  }

  // Función interna para crear la alarma en Android
  static Future<void> _programarAlarma(
    int id,
    String titulo,
    String cuerpo,
    tz.TZDateTime fecha,
  ) async {
    // CORRECCIÓN: Etiquetas obligatorias en zonedSchedule
    await _notificaciones.zonedSchedule(
      id: id,
      title: titulo,
      body: cuerpo,
      scheduledDate: fecha,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'canal_saborearte',
          "Avisos Shely's Pastelería",
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  // Eliminar notificaciones
  static Future<void> cancelarAvisos(Pedido pedido) async {
    final idBase =
        (pedido.fechaRegistro.millisecondsSinceEpoch.remainder(10000) * 10);
    // CORRECCIÓN: La función cancel ahora exige la etiqueta "id:"
    await _notificaciones.cancel(id: idBase + 1);
    await _notificaciones.cancel(id: idBase + 2);
    await _notificaciones.cancel(id: idBase + 3);
    await _notificaciones.cancel(id: idBase + 4);
  }
}
