import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sensor_model.dart';
import '../models/patient_model.dart';
import '../services/ble_service.dart';
import '../services/alert_service.dart';
import '../services/emergency_service.dart';
import '../services/tts_service.dart';
import 'dashboard_screen.dart';
import 'chatbot_screen.dart';
import 'ecg_screen.dart';
import 'alerts_screen.dart';
import 'medical_log_screen.dart';
import 'account_settings_screen.dart';
import 'medicine_reminder_screen.dart';

class HomeScreen extends StatefulWidget {
  final BleService ble;
  const HomeScreen({super.key, required this.ble});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  late PatientModel _patient;
  HealthStatus _lastStatus = HealthStatus.normal;
  bool _patientLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadPatient();
  }

  Future<void> _loadPatient() async {
    _patient = await PatientModel.load();
    setState(() => _patientLoaded = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_patientLoaded) return const Scaffold(
      backgroundColor: Color(0xFF0D0D0D),
      body: Center(child: CircularProgressIndicator(color: Colors.cyan)));

    final model = context.watch<SensorModel>();

    if (model.status != _lastStatus) {
      _lastStatus = model.status;
      if (model.status == HealthStatus.alert) {
        TtsService.speakAlert('ALERT', model.alertReason);
        AlertService.showAlert(model.status, model.alertReason);
        EmergencyService.triggerEmergency(
          patient: _patient, sensor: model);
      } else if (model.status == HealthStatus.warning) {
        TtsService.speakAlert('WARNING', model.alertReason);
        AlertService.showAlert(model.status, model.alertReason);
      }
    }

    final screens = [
      DashboardScreen(patient: _patient, ble: widget.ble),
      ChatbotScreen(patient: _patient),
      const EcgScreen(),
      const AlertsScreen(),
      const MedicineReminderScreen(),
      const MedicalLogScreen(),
      AccountSettingsScreen(patient: _patient),
    ];

    Color statusColor = switch (model.status) {
      HealthStatus.alert    => Colors.red,
      HealthStatus.warning  => Colors.orange,
      HealthStatus.leadsOff => Colors.grey,
      HealthStatus.normal   => Colors.green,
    };

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0D),
      body: IndexedStack(
        index: _tab,
        children: screens,
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 5),
            color: statusColor.withOpacity(0.1),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(width: 7, height: 7,
                  decoration: BoxDecoration(
                    color: statusColor, shape: BoxShape.circle)),
                const SizedBox(width: 7),
                Text(model.statusLabel,
                  style: TextStyle(color: statusColor,
                    fontWeight: FontWeight.bold, fontSize: 11)),
                const SizedBox(width: 7),
                Flexible(child: Text('— ${model.alertReason}',
                  style: TextStyle(
                    color: statusColor.withOpacity(0.7),
                    fontSize: 10),
                  overflow: TextOverflow.ellipsis)),
              ],
            ),
          ),
          BottomNavigationBar(
            currentIndex: _tab,
            onTap: (i) => setState(() => _tab = i),
            backgroundColor: const Color(0xFF111111),
            selectedItemColor: Colors.cyan,
            unselectedItemColor: Colors.white38,
            type: BottomNavigationBarType.fixed,
            selectedFontSize: 10,
            unselectedFontSize: 10,
            items: [
              const BottomNavigationBarItem(
                icon: Icon(Icons.dashboard_outlined),
                activeIcon: Icon(Icons.dashboard),
                label: 'Dashboard'),
              const BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_outline),
                activeIcon: Icon(Icons.chat_bubble),
                label: 'Assistant'),
              const BottomNavigationBarItem(
                icon: Icon(Icons.monitor_heart_outlined),
                activeIcon: Icon(Icons.monitor_heart),
                label: 'ECG'),
              BottomNavigationBarItem(
                icon: Stack(children: [
                  const Icon(Icons.notifications_outlined),
                  if (model.alertHistory.isNotEmpty)
                    Positioned(right: 0, top: 0,
                      child: Container(width: 7, height: 7,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          shape: BoxShape.circle))),
                ]),
                activeIcon: const Icon(Icons.notifications),
                label: 'Alerts'),
              const BottomNavigationBarItem(
                icon: Icon(Icons.medication_outlined),
                activeIcon: Icon(Icons.medication),
                label: 'Medicines'),
              const BottomNavigationBarItem(
                icon: Icon(Icons.medical_services_outlined),
                activeIcon: Icon(Icons.medical_services),
                label: 'Health Log'),
              const BottomNavigationBarItem(
                icon: Icon(Icons.person_outline),
                activeIcon: Icon(Icons.person),
                label: 'Account'),
            ],
          ),
        ],
      ),
    );
  }
}