import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/sensor_model.dart';

class AlertService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios));
  }

  static Future<void> showAlert(HealthStatus status, String reason) async {
    final isAlert = status == HealthStatus.alert;
    await _plugin.show(
      isAlert ? 999 : 998,
      isAlert ? 'HEALTH ALERT' : 'Health Warning',
      reason,
      NotificationDetails(
        android: AndroidNotificationDetails(
          isAlert ? 'alert_channel' : 'warning_channel',
          isAlert ? 'Health Alerts' : 'Health Warnings',
          importance: isAlert ? Importance.max : Importance.high,
          priority: isAlert ? Priority.max : Priority.high,
          enableVibration: true,
          playSound: true,
        ),
      ),
    );
  }
}