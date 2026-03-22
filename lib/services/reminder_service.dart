import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

class Medicine {
  final String id;
  String name;
  String dose;
  List<String> times;
  bool enabled;

  Medicine({
    required this.id,
    required this.name,
    required this.dose,
    required this.times,
    this.enabled = true,
  });

  Map<String, dynamic> toJson() => {
    'id': id, 'name': name, 'dose': dose,
    'times': times, 'enabled': enabled,
  };

  factory Medicine.fromJson(Map<String, dynamic> j) => Medicine(
    id: j['id'], name: j['name'], dose: j['dose'],
    times: List<String>.from(j['times']),
    enabled: j['enabled'] ?? true,
  );
}

class ReminderService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static List<Medicine> medicines = [];

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: ios));
    await load();
  }

  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('medicines');
    if (raw != null) {
      final List decoded = jsonDecode(raw);
      medicines = decoded
        .map((e) => Medicine.fromJson(e)).toList();
    }
  }

  static Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('medicines',
      jsonEncode(medicines.map((e) => e.toJson()).toList()));
  }

  static Future<void> addMedicine(Medicine m) async {
    medicines.add(m);
    await save();
    await showTestNotification(m);
  }

  static Future<void> removeMedicine(String id) async {
    medicines.removeWhere((m) => m.id == id);
    await save();
    for (int i = 0; i < 10; i++) {
      await _plugin.cancel(id.hashCode + i);
    }
  }

  static Future<void> showTestNotification(Medicine med) async {
    await _plugin.show(
      med.id.hashCode,
      'Medicine Reminder',
      'Time to take ${med.name} - ${med.dose}',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'medicine_channel', 'Medicine Reminders',
          importance: Importance.max,
          priority: Priority.max,
          enableVibration: true,
        ),
      ),
    );
  }
}